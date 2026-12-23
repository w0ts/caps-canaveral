import Foundation
import IOKit
import IOKit.hid

/// Calls back (debounced) when a HID device appears, so the Caps Lock mapping can be re-applied to a keyboard
/// plugged in or reconnected after launch. IOKit matching notifications need no permission.
@MainActor
final class DeviceWatcher {
    private var port: IONotificationPortRef?
    private var iterator: io_iterator_t = 0
    private var pending: DispatchWorkItem?
    private let onDeviceAppeared: @MainActor () -> Void

    init(onDeviceAppeared: @escaping @MainActor () -> Void) {
        self.onDeviceAppeared = onDeviceAppeared
    }

    func start() {
        guard let port = IONotificationPortCreate(kIOMainPortDefault) else {
            Log.app.error("device watcher: IONotificationPortCreate failed")
            return
        }
        self.port = port
        IONotificationPortSetDispatchQueue(port, .main)
        let status = IOServiceAddMatchingNotification(
            port, kIOFirstMatchNotification, IOServiceMatching(kIOHIDDeviceKey),
            { refcon, iterator in
                DeviceWatcher.drain(iterator)
                guard let refcon else { return }
                MainActor.assumeIsolated {
                    Unmanaged<DeviceWatcher>.fromOpaque(refcon).takeUnretainedValue().deviceAppeared()
                }
            },
            Unmanaged.passUnretained(self).toOpaque(), &iterator
        )
        guard status == KERN_SUCCESS else {
            Log.app.error("device watcher: IOServiceAddMatchingNotification failed: \(status)")
            IONotificationPortDestroy(port)
            self.port = nil
            return
        }
        Self.drain(iterator) // arms the notification; devices present at launch are already covered
    }

    /// Ends the notifications; the watcher may be released afterwards.
    func stop() {
        pending?.cancel()
        pending = nil
        if iterator != 0 {
            IOObjectRelease(iterator)
            iterator = 0
        }
        guard let port else { return }
        IONotificationPortDestroy(port)
        self.port = nil
    }

    private func deviceAppeared() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated { self?.onDeviceAppeared() }
        }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: work)
    }

    private nonisolated static func drain(_ iterator: io_iterator_t) {
        while case let service = IOIteratorNext(iterator), service != 0 {
            IOObjectRelease(service)
        }
    }
}
