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
/// Reports both the press and the release of each key (the release is what fast mode acts on).
@MainActor
final class HotKeyCenter {
    nonisolated private static let signature: OSType = 0x4361_7043 // 'CapC'
    private var registered: [(ref: EventHotKeyRef, key: HotKey)] = []
    private var keysByID: [UInt32: HotKey] = [:]
    private var handler: EventHandlerRef?
    private let onPress: @MainActor (HotKey) -> Void
    private let onRelease: @MainActor (HotKey) -> Void

    init(
        onPress: @escaping @MainActor (HotKey) -> Void,
        onRelease: @escaping @MainActor (HotKey) -> Void
    ) throws {
        self.onPress = onPress
        self.onRelease = onRelease
        var specs = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed)),
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyReleased)),
        ]
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let event, let userData else { return OSStatus(eventNotHandledErr) }
                var id = EventHotKeyID()
                let read = GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                    nil, MemoryLayout<EventHotKeyID>.size, nil, &id
                )
                guard read == noErr else { return read }
                // The process may hold other hot keys (Caps Canaveral inside Brol): leave theirs to their handler.
                guard id.signature == HotKeyCenter.signature else { return OSStatus(eventNotHandledErr) }
                let released = GetEventKind(event) == UInt32(kEventHotKeyReleased)
                let keyID = id.id
                MainActor.assumeIsolated {
                    Unmanaged<HotKeyCenter>.fromOpaque(userData).takeUnretainedValue()
                        .dispatch(keyID: keyID, released: released)
                }
                return noErr
            },
            specs.count, &specs, Unmanaged.passUnretained(self).toOpaque(), &handler
        )
        guard status == noErr else { throw HotKeyError.handler(status) }
    }

    /// Replaces the registered keys. Returns the keys the system refused (already taken by another app).
    func set(_ keys: [HotKey]) -> [HotKey] {
        registered.forEach { UnregisterEventHotKey($0.ref) }
        registered = []
        keysByID = [:]
        var refused: [HotKey] = []
        for (index, key) in keys.enumerated() {
            var ref: EventHotKeyRef?
            let id = UInt32(index + 1)
            let status = RegisterEventHotKey(
                key.keyCode, key.modifiers, EventHotKeyID(signature: Self.signature, id: id),
                GetApplicationEventTarget(), 0, &ref
            )
            if status == noErr, let ref {
                registered.append((ref, key))
                keysByID[id] = key
            } else {
                Log.app.error("hot key \(key.title, privacy: .public) refused: OSStatus \(status)")
                refused.append(key)
            }
        }
        return refused
    }

    private func dispatch(keyID: UInt32, released: Bool) {
        guard let key = keysByID[keyID] else { return }
        if released {
            onRelease(key)
        } else {
            onPress(key)
        }
    }
}
