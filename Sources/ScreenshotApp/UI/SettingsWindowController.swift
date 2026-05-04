import AppKit
import Carbon
import SwiftUI

@MainActor
final class SettingsWindowController: NSWindowController {
    init(settings: AppSettings, onHotKeyChanged: @escaping () -> Void) {
        let view = SettingsView(settings: settings, onHotKeyChanged: onHotKeyChanged)
        let controller = NSHostingController(rootView: view)
        let window = AppWindow(contentViewController: controller)
        window.title = "截图设置"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 600, height: 430))
        window.center()
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    var onHotKeyChanged: () -> Void
    @State private var errorText: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(.tint)
                    .frame(width: 36, height: 36)
                    .background(.tint.opacity(0.12), in: .rect(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 5) {
                    Text("设置")
                        .font(.title2.weight(.semibold))
                    Text("只保留影响截图速度和保存结果的必要选项。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                SettingsRow(
                    symbolName: "keyboard",
                    title: "截图快捷键",
                    subtitle: "点击右侧按钮后按下新的组合键。"
                ) {
                    ShortcutRecorderButton(settings: settings, onHotKeyChanged: onHotKeyChanged)
                        .frame(width: 148, height: 34)
                }

                SettingsDivider()

                SettingsRow(
                    symbolName: "folder",
                    title: "默认保存位置",
                    subtitle: settings.saveDirectory.path
                ) {
                    Button {
                        chooseDirectory()
                    } label: {
                        Label("选择", systemImage: "folder.badge.gearshape")
                    }
                }

                SettingsDivider()

                SettingsRow(
                    symbolName: "power",
                    title: "开机自启动",
                    subtitle: "登录后自动保持快捷键可用。"
                ) {
                    Toggle("", isOn: Binding(
                        get: { settings.launchAtLogin },
                        set: { enabled in
                            do {
                                try settings.updateLaunchAtLogin(enabled)
                                errorText = nil
                            } catch {
                                errorText = "自启动设置失败：\(error.localizedDescription)"
                            }
                        }
                    ))
                    .labelsHidden()
                }

                if let errorText {
                    SettingsDivider()

                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text(errorText)
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                }

                SettingsDivider()

                SettingsRow(
                    symbolName: "paintpalette",
                    title: "标注默认值",
                    subtitle: "颜色、线宽和字号会在标注时自动记忆。"
                ) {
                    AnnotationDefaultsPreview(settings: settings)
                }
            }
            .background(Color(nsColor: .controlBackgroundColor).opacity(0.68), in: .rect(cornerRadius: 8))
            .overlay {
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color(nsColor: .separatorColor).opacity(0.45), lineWidth: 1)
            }

            Spacer()
        }
        .padding(30)
        .frame(width: 600, height: 430)
    }

    private func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        panel.directoryURL = settings.saveDirectory
        if panel.runModal() == .OK, let url = panel.url {
            settings.updateSaveDirectory(url)
        }
    }
}

private struct SettingsRow<Accessory: View>: View {
    var symbolName: String
    var title: String
    var subtitle: String
    @ViewBuilder var accessory: () -> Accessory

    var body: some View {
        HStack(spacing: 13) {
            Image(systemName: symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 28, height: 28)
                .background(Color(nsColor: .windowBackgroundColor).opacity(0.75), in: .rect(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline.weight(.semibold))
                Text(subtitle)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 18)

            accessory()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
    }
}

private struct SettingsDivider: View {
    var body: some View {
        Divider()
            .padding(.leading, 55)
    }
}

private struct AnnotationDefaultsPreview: View {
    @ObservedObject var settings: AppSettings

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Color(nsColor: settings.annotationColor))
                .frame(width: 18, height: 18)
                .overlay {
                    Circle()
                        .stroke(Color(nsColor: .separatorColor), lineWidth: 1)
                }

            Capsule()
                .fill(Color(nsColor: settings.annotationColor))
                .frame(width: 34, height: max(2, min(8, settings.strokeWidth)))

            Text("\(Int(settings.textSize))")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(width: 28, height: 22)
                .background(Color(nsColor: .windowBackgroundColor).opacity(0.75), in: .rect(cornerRadius: 7))
        }
        .accessibilityLabel("当前标注默认值，线宽 \(Int(settings.strokeWidth))，字号 \(Int(settings.textSize))")
    }
}

struct ShortcutRecorderButton: NSViewRepresentable {
    @ObservedObject var settings: AppSettings
    var onHotKeyChanged: () -> Void

    func makeNSView(context: Context) -> ShortcutRecorderNSButton {
        let button = ShortcutRecorderNSButton()
        button.title = settings.hotKey.displayName
        button.onShortcut = { hotKey in
            settings.updateHotKey(hotKey)
            onHotKeyChanged()
        }
        return button
    }

    func updateNSView(_ nsView: ShortcutRecorderNSButton, context: Context) {
        nsView.title = nsView.isRecording ? "按下快捷键" : settings.hotKey.displayName
    }
}

final class ShortcutRecorderNSButton: NSButton {
    var onShortcut: ((HotKey) -> Void)?
    var isRecording = false

    init() {
        super.init(frame: .zero)
        bezelStyle = .rounded
        target = self
        action = #selector(beginRecording)
        focusRingType = .none
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var acceptsFirstResponder: Bool { true }

    @objc private func beginRecording() {
        isRecording = true
        title = "按下快捷键"
        window?.makeFirstResponder(self)
    }

    override func keyDown(with event: NSEvent) {
        guard isRecording else {
            super.keyDown(with: event)
            return
        }
        if event.keyCode == UInt16(kVK_Escape) {
            isRecording = false
            return
        }
        guard let hotKey = ShortcutFormatter.hotKey(from: event) else {
            NSSound.beep()
            return
        }
        isRecording = false
        onShortcut?(hotKey)
    }

    override func resignFirstResponder() -> Bool {
        isRecording = false
        return super.resignFirstResponder()
    }
}
