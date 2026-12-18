import AppKit
import Carbon.HIToolbox

/// Control-Option-M from any app. A Carbon hot key needs no Accessibility permission.
final class GlobalShortcut {
    /// Shown in Settings and tooltips.
    static let display = "⌃⌥M"

    private let action: () -> Void
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?

    init(action: @escaping () -> Void) {
        self.action = action
    }

    deinit {
        setEnabled(false)
    }

    /// Returns false when another app already uses the shortcut.
    @discardableResult
    func setEnabled(_ enabled: Bool) -> Bool {
        if !enabled {
            if let hotKey { UnregisterEventHotKey(hotKey) }
            if let handler { RemoveEventHandler(handler) }
            hotKey = nil
            handler = nil
            return true
        }
        guard hotKey == nil else { return true }
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let context = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context else { return noErr }
            let shortcut = Unmanaged<GlobalShortcut>.fromOpaque(context).takeUnretainedValue()
            DispatchQueue.main.async { shortcut.action() }
            return noErr
        }, 1, &type, context, &handler)
        let id = EventHotKeyID(signature: OSType(0x6D697465), id: 1) // "mite"
        let status = RegisterEventHotKey(UInt32(kVK_ANSI_M), UInt32(controlKey | optionKey), id, GetApplicationEventTarget(), 0, &hotKey)
        if status != noErr {
            if let handler { RemoveEventHandler(handler) }
            handler = nil
            hotKey = nil
            return false
        }
        return true
    }
}
