import AppKit

@MainActor
final class OCRResultWindows {
    static let shared = OCRResultWindows()
    private var controllers: [OCRResultWindowController] = []

    func add(_ controller: OCRResultWindowController) {
        controllers.append(controller)
        controller.window?.delegate = controller
    }

    fileprivate func remove(_ controller: OCRResultWindowController) {
        controllers.removeAll { $0 === controller }
    }
}

@MainActor
final class OCRResultWindowController: NSWindowController {
    private let textView: NSTextView
    private let copyButton = NSButton(title: "复制全部", target: nil, action: nil)

    init(text: String) {
        textView = NSTextView()
        textView.string = text
        textView.isEditable = true
        textView.isSelectable = true
        textView.allowsUndo = true
        textView.font = .systemFont(ofSize: 14, weight: .regular)
        textView.textColor = .labelColor
        textView.drawsBackground = false
        textView.textContainerInset = NSSize(width: 12, height: 12)
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.isAutomaticTextReplacementEnabled = false

        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.documentView = textView
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.containerSize = NSSize(width: scrollView.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true

        copyButton.bezelStyle = .rounded
        copyButton.target = nil
        copyButton.image = SVGIcon.copy.image(size: NSSize(width: 14, height: 14), isTemplate: true)
        copyButton.imagePosition = .imageLeading

        let subtitleLabel = NSTextField(labelWithString: "可直接编辑识别文本，或复制全部内容。")
        subtitleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        subtitleLabel.textColor = .secondaryLabelColor
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        let headerView = NSView()
        headerView.translatesAutoresizingMaskIntoConstraints = false
        headerView.addSubview(subtitleLabel)

        let textContainerView = NSView()
        textContainerView.translatesAutoresizingMaskIntoConstraints = false
        textContainerView.wantsLayer = true
        textContainerView.layer?.backgroundColor = NSColor.controlBackgroundColor.withAlphaComponent(0.62).cgColor
        textContainerView.layer?.borderColor = NSColor.separatorColor.withAlphaComponent(0.52).cgColor
        textContainerView.layer?.borderWidth = 1
        textContainerView.layer?.cornerRadius = 8
        textContainerView.addSubview(scrollView)

        let footerView = NSView()
        footerView.translatesAutoresizingMaskIntoConstraints = false
        copyButton.translatesAutoresizingMaskIntoConstraints = false
        footerView.addSubview(copyButton)

        let rootView = NSView()
        rootView.translatesAutoresizingMaskIntoConstraints = false
        rootView.wantsLayer = true
        rootView.layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        rootView.addSubview(headerView)
        rootView.addSubview(textContainerView)
        rootView.addSubview(footerView)

        NSLayoutConstraint.activate([
            headerView.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 18),
            headerView.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -18),
            headerView.topAnchor.constraint(equalTo: rootView.topAnchor, constant: 16),
            headerView.heightAnchor.constraint(equalToConstant: 20),

            subtitleLabel.leadingAnchor.constraint(equalTo: headerView.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(lessThanOrEqualTo: headerView.trailingAnchor),
            subtitleLabel.centerYAnchor.constraint(equalTo: headerView.centerYAnchor),

            textContainerView.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 18),
            textContainerView.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -18),
            textContainerView.topAnchor.constraint(equalTo: headerView.bottomAnchor, constant: 12),
            textContainerView.bottomAnchor.constraint(equalTo: footerView.topAnchor, constant: -12),

            scrollView.leadingAnchor.constraint(equalTo: textContainerView.leadingAnchor, constant: 1),
            scrollView.trailingAnchor.constraint(equalTo: textContainerView.trailingAnchor, constant: -1),
            scrollView.topAnchor.constraint(equalTo: textContainerView.topAnchor, constant: 1),
            scrollView.bottomAnchor.constraint(equalTo: textContainerView.bottomAnchor, constant: -1),

            footerView.leadingAnchor.constraint(equalTo: rootView.leadingAnchor, constant: 18),
            footerView.trailingAnchor.constraint(equalTo: rootView.trailingAnchor, constant: -18),
            footerView.bottomAnchor.constraint(equalTo: rootView.bottomAnchor, constant: -16),
            footerView.heightAnchor.constraint(equalToConstant: 32),

            copyButton.trailingAnchor.constraint(equalTo: footerView.trailingAnchor),
            copyButton.centerYAnchor.constraint(equalTo: footerView.centerYAnchor)
        ])

        let window = AppWindow(contentRect: CGRect(x: 0, y: 0, width: 600, height: 420), styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "OCR 结果"
        window.contentView = rootView
        window.isReleasedWhenClosed = false
        window.level = .floating
        window.minSize = NSSize(width: 440, height: 300)
        window.center()

        super.init(window: window)
        copyButton.target = self
        copyButton.action = #selector(copyAllText)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func showWindow(_ sender: Any?) {
        super.showWindow(sender)
        window?.makeKeyAndOrderFront(sender)
        window?.makeFirstResponder(textView)
    }

    func updateText(_ text: String) {
        textView.string = text
        textView.selectAll(nil)
    }

    @objc private func copyAllText() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        if pasteboard.setString(textView.string, forType: .string) {
            window?.close()
        }
    }
}

extension OCRResultWindowController: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        OCRResultWindows.shared.remove(self)
    }
}
