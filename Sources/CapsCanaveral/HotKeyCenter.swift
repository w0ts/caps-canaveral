import Carbon.HIToolbox

enum HotKeyError: Error, CustomStringConvertible {
    case handler(OSStatus)
    var description: String {
        switch self {
        case let .handler(status): "could not install the hot key handler (OSStatus \(status))"
        }
    }
}

/// Global hot keys through Carbon's RegisterEventHotKey: no Accessibility or Input Monitoring permission.
@MainActor
final class HotKeyCenter {
    private static let signature: OSType = 0x4361_7043 // 'CapC'
    private var registered: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private let onPress: @MainActor () -> Void

    init(onPress: @escaping @MainActor () -> Void) throws {
        self.onPress = onPress
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                MainActor.assumeIsolated {
                    Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue().onPress()
                }
                return noErr
            },
            1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler
        )
        guard status == noErr else { throw HotKeyError.handler(status) }
    }

    /// Replaces the registered keys. Returns the keys the system refused (already taken by another app).
    func set(_ keys: [HotKey]) -> [HotKey] {
        registered.forEach { UnregisterEventHotKey($0) }
        registered = []
        var refused: [HotKey] = []
        for (index, key) in keys.enumerated() {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: UInt32(index + 1))
            let status = RegisterEventHotKey(key.keyCode, key.modifiers, id, GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                registered.append(ref)
            } else {
                Log.app.error("hot key \(key.title, privacy: .public) refused: OSStatus \(status)")
                refused.append(key)
            }
        }
        return refused
    }
}
