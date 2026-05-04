import AppKit
import SwiftUI

@MainActor
final class OnboardingWindowController: NSWindowController {
    init(permissionManager: PermissionManager) {
        let view = OnboardingView(permissionManager: permissionManager)
        let controller = NSHostingController(rootView: view)
        let window = AppWindow(contentViewController: controller)
        window.title = "截图权限"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 560, height: 390))
        window.center()
        super.init(window: window)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

struct OnboardingView: View {
    @ObservedObject var permissionManager: PermissionManager

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top, spacing: 14) {
                Image(systemName: "viewfinder")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(.tint)
                    .frame(width: 36, height: 36)
                    .background(.tint.opacity(0.12), in: .rect(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 5) {
                    Text("开始使用截图")
                        .font(.title2.weight(.semibold))
                    Text("完成授权后即可通过快捷键进入截图、标注和贴图流程。")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }

            PermissionRow(
                symbolName: "rectangle.dashed",
                title: "屏幕录制权限",
                description: "用于冻结当前屏幕并生成截图内容。",
                granted: permissionManager.hasScreenCapturePermission,
                actionTitle: "授权"
            ) {
                permissionManager.requestScreenCapturePermission()
            }

            PermissionRow(
                symbolName: "cursorarrow.motionlines",
                title: "辅助功能权限",
                description: "用于响应全局快捷键并识别鼠标所在窗口。",
                granted: permissionManager.hasAccessibilityPermission,
                actionTitle: "授权"
            ) {
                permissionManager.requestAccessibilityPermission()
            }

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Button {
                    permissionManager.refresh()
                } label: {
                    Label("刷新状态", systemImage: "arrow.clockwise")
                }

                Spacer()
                Button {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy")!)
                } label: {
                    Label("隐私设置", systemImage: "gearshape")
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(30)
        .frame(width: 560, height: 390)
        .id(permissionManager.refreshToken)
    }
}

private struct PermissionRow: View {
    var symbolName: String
    var title: String
    var description: String
    var granted: Bool
    var actionTitle: String
    var action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: symbolName)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(granted ? .green : .orange)
                .frame(width: 32, height: 32)
                .background((granted ? Color.green : Color.orange).opacity(0.12), in: .rect(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline.weight(.semibold))
                Text(description)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if granted {
                Label("已授权", systemImage: "checkmark")
                    .font(.callout.weight(.medium))
                    .foregroundStyle(.green)
            } else {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(14)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.72), in: .rect(cornerRadius: 8))
        .overlay {
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color(nsColor: .separatorColor).opacity(0.45), lineWidth: 1)
        }
    }
}
