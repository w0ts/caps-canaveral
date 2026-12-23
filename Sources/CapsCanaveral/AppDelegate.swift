import AppKit
import AppUpdater
import CapsCanaveralCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = PickStore()
    var memory = PickMemory()
    var apps: [AppEntry] = []
    let launcher = LauncherController()
    let remapper = CapsLockRemapper()
    let updater = Updater(
        UpdateSource(name: "Caps Canaveral", repo: "w0ts/caps-canaveral", zipPrefix: "Caps-Canaveral-")
    )
    var hotKeys: HotKeyCenter?
    var refusedKeys: [HotKey] = []
    var remapProblem: String?
    var statusItem: NSStatusItem?
    private var deviceWatcher: DeviceWatcher?
    private var signalSources: [DispatchSourceSignal] = []
    private var isScanning = false
    /// System Settings panes; they do not change while the app runs, so they are listed once at launch.
    private var settingsPanes: [AppEntry] = []
    /// Fast mode: whether the latest Caps Lock press is the one that opened the launcher.
    private var capsLockPressOpenedLauncher = false
    /// False when an unreadable picks file could not be moved aside: saving would overwrite it.
    private var memoryWritable = true
    private var saveFailureShown = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        exitIfAlreadyRunning()
        // A windowless menu bar app looks idle to AppKit; it must never be quit behind the User's back.
        ProcessInfo.processInfo.disableAutomaticTermination("Caps Lock is remapped while running")
        ProcessInfo.processInfo.disableSuddenTermination()
        MainMenu.install()

        let loadProblem = loadMemory()
        settingsPanes = SettingsIndex.scan()
        apps = AppIndex.scan() + settingsPanes
        memory = memory.pruning(keeping: Set(memory.knownPaths.filter { FileManager.default.fileExists(atPath: $0) }))

        launcher.apps = { [unowned self] in apps }
        launcher.memory = { [unowned self] in memory }
        launcher.onOpen = { [unowned self] app, typed in open(app, typed: typed) }

        setUpStatusItem()
        setUpHotKeys()
        applyRemap()
        startWatchdog()
        watchKeyboardsAndWake()
        handleTerminationSignals()
        updater.start()

        if let loadProblem {
            DispatchQueue.main.async { AppDelegate.showAlert(loadProblem.title, loadProblem.message) }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        do {
            try remapper.restore()
        } catch {
            Log.app.error("restoring Caps Lock failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// A second copy would fail to get the hot key and, on quit, clear the first copy's mapping.
    private func exitIfAlreadyRunning() {
        let me = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .filter { $0.processIdentifier != me }
        guard !others.isEmpty else { return }
        Log.app.info("another copy is running (pid \(others[0].processIdentifier)); exiting")
        exit(0)
    }

    // MARK: - Launcher

    func toggleLauncher() {
        if !launcher.isVisible { rescanInBackground() }
        launcher.toggle()
    }

    private func open(_ app: AppEntry, typed: String) {
        memory = memory.recording(query: typed, path: app.path, at: Date())
        saveMemory()
        if let address = app.openURL {
            openAddress(address, name: app.name)
            return
        }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        let path = app.path
        NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path), configuration: configuration) { _, error in
            guard let error else { return }
            let message = error.localizedDescription
            DispatchQueue.main.async {
                Log.app.error("opening \(path, privacy: .public) failed: \(message, privacy: .public)")
                AppDelegate.showAlert("Could not open \(app.name)", message)
            }
        }
    }

    /// A System Settings pane (or anything else opened by address, not as an app bundle).
    private func openAddress(_ address: String, name: String) {
        guard let url = URL(string: address), NSWorkspace.shared.open(url) else {
            Log.app.error("opening \(address, privacy: .public) failed")
            AppDelegate.showAlert("Could not open \(name)", "macOS refused the address \(address).")
            return
        }
    }

    /// Picks up apps installed or removed since the last look; the list in use stays until the scan ends.
    private func rescanInBackground() {
        guard !isScanning else { return }
        isScanning = true
        Task.detached(priority: .userInitiated) {
            let scannedApps = AppIndex.scan()
            await MainActor.run { [weak self] in
                guard let self else { return }
                isScanning = false
                let scanned = scannedApps + settingsPanes
                guard scanned != apps else { return }
                apps = scanned
                launcher.refreshIfVisible()
            }
        }
    }

    // MARK: - Keys

    func setUpHotKeys() {
        if hotKeys == nil {
            do {
                hotKeys = try HotKeyCenter(
                    onPress: { [weak self] key in self?.hotKeyPressed(key) },
                    onRelease: { [weak self] key in self?.hotKeyReleased(key) }
                )
            } catch {
                Log.app.error("\(String(describing: error), privacy: .public)")
                AppDelegate.showAlert("Caps Canaveral cannot listen to keys", String(describing: error))
                return
            }
        }
        refusedKeys = hotKeys?.set(Preferences.trigger.hotKeys) ?? []
    }

    private func hotKeyPressed(_ key: HotKey) {
        Log.app.debug("hot key down: \(key.title, privacy: .public)")
        // A held hot key does not repeat (measured 2026-12-10: one "down" for a 1.6 s hold), so every press
        // toggles; nothing here depends on having seen the previous release.
        if key == .capsLock { capsLockPressOpenedLauncher = !launcher.isVisible }
        toggleLauncher()
    }

    /// Fast mode: Caps Lock held while typing, then let go, opens the selection. A short tap (nothing typed
    /// yet) leaves the launcher open for Return, and Esc during the hold has already closed it.
    private func hotKeyReleased(_ key: HotKey) {
        Log.app.debug("hot key up: \(key.title, privacy: .public)")
        guard key == .capsLock else { return }
        guard Preferences.fastMode, capsLockPressOpenedLauncher, launcher.isVisible else { return }
        capsLockPressOpenedLauncher = false
        launcher.openSelectionIfTyped()
    }

    func applyRemap() {
        remapper.apply { [weak self] problem in
            self?.remapProblem = problem
            if let problem { Log.app.error("Caps Lock remap failed: \(problem, privacy: .public)") }
        }
    }

    private func startWatchdog() {
        do {
            try remapper.startWatchdog(pid: ProcessInfo.processInfo.processIdentifier)
        } catch {
            Log.app.error("watchdog not started: \(String(describing: error), privacy: .public)")
        }
    }

    private func watchKeyboardsAndWake() {
        let watcher = DeviceWatcher { [weak self] in self?.applyRemap() }
        watcher.start()
        deviceWatcher = watcher
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.applyRemap() }
        }
    }

    /// `kill` (and `build.sh` reinstalling) quits through applicationWillTerminate, so Caps Lock comes back.
    private func handleTerminationSignals() {
        for number in [SIGTERM, SIGINT, SIGHUP] {
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler {
                MainActor.assumeIsolated { NSApp.terminate(nil) }
            }
            source.resume()
            signalSources.append(source)
        }
    }

    // MARK: - Memory

    /// Loads the picks; returns an alert to show once the app is set up, if the file was unreadable.
    private func loadMemory() -> (title: String, message: String)? {
        do {
            memory = try store.load()
            return nil
        } catch {
            Log.app.error("learned picks unreadable: \(String(describing: error), privacy: .public)")
            let aside = store.fileURL.deletingPathExtension()
                .appendingPathExtension("unreadable-\(Int(Date().timeIntervalSince1970)).json")
            do {
                try FileManager.default.moveItem(at: store.fileURL, to: aside)
                return ("Learned picks could not be read",
                        "Caps Canaveral starts with an empty memory. The old file was kept as "
                            + "\(aside.lastPathComponent).\n\n\(error.localizedDescription)")
            } catch let moveError {
                memoryWritable = false
                return ("Learned picks could not be read",
                        "The file was left untouched and nothing will be learned until Caps Canaveral is "
                            + "restarted with a readable file.\n\n\(error.localizedDescription)\n"
                            + "\(moveError.localizedDescription)")
            }
        }
    }

    func saveMemory() {
        guard memoryWritable else { return }
        do {
            try store.save(memory)
        } catch {
            Log.app.error("saving learned picks failed: \(String(describing: error), privacy: .public)")
            guard !saveFailureShown else { return }
            saveFailureShown = true
            AppDelegate.showAlert("Learned picks could not be saved", error.localizedDescription)
        }
    }

    static func showAlert(_ title: String, _ message: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        NSApp.activate()
        alert.runModal()
    }
}
