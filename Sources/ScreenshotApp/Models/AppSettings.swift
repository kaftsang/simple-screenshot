import AppKit
import Carbon

struct HotKey: Equatable {
    var keyCode: UInt32
    var carbonModifiers: UInt32
    var displayName: String

    static let defaultShortcut = HotKey(
        keyCode: UInt32(kVK_ANSI_2),
        carbonModifiers: UInt32(cmdKey | shiftKey),
        displayName: "⌘⇧2"
    )
}

@MainActor
final class AppSettings: ObservableObject {
    private enum Key {
        static let hotKeyCode = "hotKeyCode"
        static let hotKeyModifiers = "hotKeyModifiers"
        static let hotKeyDisplayName = "hotKeyDisplayName"
        static let saveDirectory = "saveDirectory"
        static let strokeWidth = "strokeWidth"
        static let textSize = "textSize"
        static let colorRed = "colorRed"
        static let colorGreen = "colorGreen"
        static let colorBlue = "colorBlue"
        static let colorAlpha = "colorAlpha"
        static let launchAtLogin = "launchAtLogin"
    }

    @Published private(set) var hotKey: HotKey
    @Published private(set) var saveDirectory: URL
    @Published var strokeWidth: CGFloat {
        didSet { defaults.set(Double(strokeWidth), forKey: Key.strokeWidth) }
    }
    @Published var textSize: CGFloat {
        didSet { defaults.set(Double(textSize), forKey: Key.textSize) }
    }
    @Published var annotationColor: NSColor {
        didSet { persistColor(annotationColor) }
    }
    @Published private(set) var launchAtLogin: Bool

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let storedCode = defaults.object(forKey: Key.hotKeyCode) == nil ? nil : UInt32(defaults.integer(forKey: Key.hotKeyCode))
        let storedModifiers = defaults.object(forKey: Key.hotKeyModifiers) == nil ? nil : UInt32(defaults.integer(forKey: Key.hotKeyModifiers))
        let code = storedCode ?? HotKey.defaultShortcut.keyCode
        let modifiers = storedModifiers ?? HotKey.defaultShortcut.carbonModifiers
        let display = defaults.string(forKey: Key.hotKeyDisplayName) ?? HotKey.defaultShortcut.displayName
        hotKey = HotKey(keyCode: code, carbonModifiers: modifiers, displayName: display)

        if let path = defaults.string(forKey: Key.saveDirectory) {
            saveDirectory = URL(fileURLWithPath: path)
        } else {
            saveDirectory = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSHomeDirectory())
        }

        let storedStrokeWidth = CGFloat(defaults.double(forKey: Key.strokeWidth))
        strokeWidth = storedStrokeWidth > 0 ? storedStrokeWidth : 3

        let storedTextSize = CGFloat(defaults.double(forKey: Key.textSize))
        textSize = storedTextSize > 0 ? storedTextSize : 18

        let red = defaults.object(forKey: Key.colorRed) as? Double ?? 1
        let green = defaults.object(forKey: Key.colorGreen) as? Double ?? 0.2
        let blue = defaults.object(forKey: Key.colorBlue) as? Double ?? 0.1
        let alpha = defaults.object(forKey: Key.colorAlpha) as? Double ?? 1
        annotationColor = NSColor(calibratedRed: red, green: green, blue: blue, alpha: alpha)
        launchAtLogin = LoginItemManager.isEnabled
    }

    func updateHotKey(_ hotKey: HotKey) {
        self.hotKey = hotKey
        defaults.set(hotKey.keyCode, forKey: Key.hotKeyCode)
        defaults.set(hotKey.carbonModifiers, forKey: Key.hotKeyModifiers)
        defaults.set(hotKey.displayName, forKey: Key.hotKeyDisplayName)
    }

    func updateSaveDirectory(_ url: URL) {
        saveDirectory = url
        defaults.set(url.path, forKey: Key.saveDirectory)
    }

    func updateLaunchAtLogin(_ enabled: Bool) throws {
        try LoginItemManager.setEnabled(enabled)
        launchAtLogin = LoginItemManager.isEnabled
        defaults.set(launchAtLogin, forKey: Key.launchAtLogin)
    }

    private func persistColor(_ color: NSColor) {
        let converted = color.usingColorSpace(.deviceRGB) ?? color
        defaults.set(Double(converted.redComponent), forKey: Key.colorRed)
        defaults.set(Double(converted.greenComponent), forKey: Key.colorGreen)
        defaults.set(Double(converted.blueComponent), forKey: Key.colorBlue)
        defaults.set(Double(converted.alphaComponent), forKey: Key.colorAlpha)
    }
}

enum ShortcutFormatter {
    static func hotKey(from event: NSEvent) -> HotKey? {
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard !modifiers.isEmpty else { return nil }

        var carbonModifiers: UInt32 = 0
        if modifiers.contains(.command) { carbonModifiers |= UInt32(cmdKey) }
        if modifiers.contains(.shift) { carbonModifiers |= UInt32(shiftKey) }
        if modifiers.contains(.option) { carbonModifiers |= UInt32(optionKey) }
        if modifiers.contains(.control) { carbonModifiers |= UInt32(controlKey) }

        let keyCode = UInt32(event.keyCode)
        return HotKey(
            keyCode: keyCode,
            carbonModifiers: carbonModifiers,
            displayName: displayName(modifiers: modifiers, keyCode: keyCode)
        )
    }

    static func displayName(modifiers: NSEvent.ModifierFlags, keyCode: UInt32) -> String {
        var result = ""
        if modifiers.contains(.control) { result += "⌃" }
        if modifiers.contains(.option) { result += "⌥" }
        if modifiers.contains(.shift) { result += "⇧" }
        if modifiers.contains(.command) { result += "⌘" }
        result += keyName(for: keyCode)
        return result
    }

    static func keyName(for keyCode: UInt32) -> String {
        let names: [UInt32: String] = [
            UInt32(kVK_ANSI_A): "A", UInt32(kVK_ANSI_B): "B", UInt32(kVK_ANSI_C): "C",
            UInt32(kVK_ANSI_D): "D", UInt32(kVK_ANSI_E): "E", UInt32(kVK_ANSI_F): "F",
            UInt32(kVK_ANSI_G): "G", UInt32(kVK_ANSI_H): "H", UInt32(kVK_ANSI_I): "I",
            UInt32(kVK_ANSI_J): "J", UInt32(kVK_ANSI_K): "K", UInt32(kVK_ANSI_L): "L",
            UInt32(kVK_ANSI_M): "M", UInt32(kVK_ANSI_N): "N", UInt32(kVK_ANSI_O): "O",
            UInt32(kVK_ANSI_P): "P", UInt32(kVK_ANSI_Q): "Q", UInt32(kVK_ANSI_R): "R",
            UInt32(kVK_ANSI_S): "S", UInt32(kVK_ANSI_T): "T", UInt32(kVK_ANSI_U): "U",
            UInt32(kVK_ANSI_V): "V", UInt32(kVK_ANSI_W): "W", UInt32(kVK_ANSI_X): "X",
            UInt32(kVK_ANSI_Y): "Y", UInt32(kVK_ANSI_Z): "Z",
            UInt32(kVK_ANSI_0): "0", UInt32(kVK_ANSI_1): "1", UInt32(kVK_ANSI_2): "2",
            UInt32(kVK_ANSI_3): "3", UInt32(kVK_ANSI_4): "4", UInt32(kVK_ANSI_5): "5",
            UInt32(kVK_ANSI_6): "6", UInt32(kVK_ANSI_7): "7", UInt32(kVK_ANSI_8): "8",
            UInt32(kVK_ANSI_9): "9",
            UInt32(kVK_Space): "Space", UInt32(kVK_Return): "Return", UInt32(kVK_Escape): "Esc"
        ]
        return names[keyCode] ?? "Key \(keyCode)"
    }
}
