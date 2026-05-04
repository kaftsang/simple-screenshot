import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings = AppSettings()
    private let permissionManager = PermissionManager()
    private let hotKeyManager = HotKeyManager()

    private var statusItem: NSStatusItem?
    private var settingsWindowController: SettingsWindowController?
    private var onboardingWindowController: OnboardingWindowController?
    private var captureController: CaptureSessionController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        setupStatusItem()
        registerHotKey()

        if !permissionManager.hasRequiredPermissions {
            showPermissions()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotKeyManager.stop()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = SVGIcon.appStatus.image(size: NSSize(width: 18, height: 18), isTemplate: true)
        item.button?.imagePosition = .imageOnly
        item.button?.toolTip = "Screenshot"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "开始截图", action: #selector(startCaptureFromMenu), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "权限引导", action: #selector(showPermissionsFromMenu), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "设置", action: #selector(showSettingsFromMenu), keyEquivalent: ","))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q"))
        item.menu = menu

        statusItem = item
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "退出 Screenshot", action: #selector(quit), keyEquivalent: "q"))
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let fileItem = NSMenuItem()
        let fileMenu = NSMenu(title: "文件")
        fileMenu.addItem(NSMenuItem(title: "关闭窗口", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        fileItem.submenu = fileMenu
        mainMenu.addItem(fileItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "编辑")
        editMenu.addItem(NSMenuItem(title: "撤销", action: Selector(("undo:")), keyEquivalent: "z"))
        editMenu.addItem(NSMenuItem(title: "重做", action: Selector(("redo:")), keyEquivalent: "Z"))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "剪切", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "复制", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "粘贴", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "删除", action: #selector(NSText.delete(_:)), keyEquivalent: ""))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "全选", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        NSApp.mainMenu = mainMenu
    }

    private func registerHotKey() {
        hotKeyManager.stop()
        hotKeyManager.start(hotKey: settings.hotKey) { [weak self] in
            self?.startCapture()
        }
    }

    private func startCapture() {
        guard permissionManager.hasScreenCapturePermission else {
            showPermissions()
            return
        }

        if captureController == nil {
            captureController = CaptureSessionController(settings: settings)
        }
        captureController?.start()
    }

    private func showPermissions() {
        if onboardingWindowController == nil {
            onboardingWindowController = OnboardingWindowController(permissionManager: permissionManager)
        }
        onboardingWindowController?.showWindow(nil)
        onboardingWindowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func showSettings() {
        if settingsWindowController == nil {
            settingsWindowController = SettingsWindowController(settings: settings) { [weak self] in
                self?.registerHotKey()
            }
        }
        settingsWindowController?.showWindow(nil)
        settingsWindowController?.window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func startCaptureFromMenu() {
        startCapture()
    }

    @objc private func showPermissionsFromMenu() {
        showPermissions()
    }

    @objc private func showSettingsFromMenu() {
        showSettings()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
