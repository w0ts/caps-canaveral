import AppKit
import CapsCanaveralCore
import ServiceManagement

/// The menu bar icon and its menu: trigger choice, warnings, login item, memory reset, quit.
extension AppDelegate: NSMenuDelegate {
    func setUpStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = RocketIcon.image()
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        let trigger = Preferences.trigger

        if let update = updater.updateItem(target: self, action: #selector(installUpdate)) {
            menu.addItem(update)
            menu.addItem(.separator())
        }
        menu.addItem(action("Open Launcher", #selector(openLauncher)))
        menu.addItem(.separator())

        menu.addItem(header("Open with"))
        for option in Trigger.allCases {
            let item = action(option.title, #selector(chooseTrigger(_:)))
            item.representedObject = option.rawValue
            item.state = option == trigger ? .on : .off
            menu.addItem(item)
        }
        for warning in warnings(for: trigger) {
            menu.addItem(warning)
        }
        let fast = action("Fast Mode: Hold Caps Lock, Type, Let Go", #selector(toggleFastMode))
        fast.state = Preferences.fastMode ? .on : .off
        menu.addItem(fast)
        menu.addItem(.separator())

        let login = action("Open at Login", #selector(toggleLoginItem))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)
        menu.addItem(updater.settingItem(target: self, action: #selector(toggleUpdateCheck)))
        menu.addItem(action("Forget Learned Picks (\(memory.picks.count))…", #selector(forgetPicks)))
        menu.addItem(.separator())
        menu.addItem(action("Quit Caps Canaveral", #selector(quit), key: "q"))
    }

    private func warnings(for trigger: Trigger) -> [NSMenuItem] {
        var items: [NSMenuItem] = []
        if trigger.usesCommandSpace, SpotlightShortcut.ownsCommandSpace {
            items.append(action("⚠︎ Spotlight still uses ⌘ Space: turn it off…", #selector(openKeyboardSettings)))
        }
        for key in refusedKeys {
            items.append(disabled("⚠︎ \(key.title) is taken by another app"))
        }
        if let remapProblem {
            items.append(disabled("⚠︎ Caps Lock not remapped: \(remapProblem)"))
        }
        return items
    }

    // MARK: - Actions

    @objc private func openLauncher() {
        toggleLauncher()
    }

    @objc private func chooseTrigger(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let trigger = Trigger(rawValue: raw) else { return }
        Preferences.trigger = trigger
        setUpHotKeys()
    }

    @objc private func installUpdate() {
        updater.install { reason in
            AppDelegate.showAlert("Caps Canaveral could not update itself", reason + "\n\nThe release page opens instead.")
        }
    }

    @objc private func toggleUpdateCheck() {
        updater.toggleSetting()
    }

    @objc private func toggleFastMode() {
        Preferences.fastMode.toggle()
    }

    @objc private func openKeyboardSettings() {
        NSWorkspace.shared.open(SpotlightShortcut.settingsURL)
    }

    @objc private func toggleLoginItem() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            Log.app.error("login item change failed: \(String(describing: error), privacy: .public)")
            AppDelegate.showAlert("Could not change Open at Login", error.localizedDescription)
        }
    }

    @objc private func forgetPicks() {
        let alert = NSAlert()
        alert.messageText = "Forget all learned picks?"
        alert.informativeText = "Caps Canaveral will rank apps by name only until it learns again."
        alert.addButton(withTitle: "Forget")
        alert.addButton(withTitle: "Cancel")
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        memory = memory.forgettingAll()
        saveMemory()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // MARK: - Item helpers

    private func action(_ title: String, _ selector: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: key)
        item.target = self
        return item
    }

    private func header(_ title: String) -> NSMenuItem {
        NSMenuItem.sectionHeader(title: title)
    }

    private func disabled(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }
}
