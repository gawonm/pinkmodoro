import AppKit
import WebKit

/// The web app plus a small button row, built with plain AppKit and fixed frames
/// (no SwiftUI hosting), shown either in the popover or in a standalone window.
final class WebContentViewController: NSViewController {
    // Point this at your own deployment if you fork the repo. The widget keeps the
    // GitHub Pages address because the existing records live in that origin's storage.
    static let siteURL = URL(string: "https://gawonm.github.io/pinkmodoro/")!
    static let webSize = NSSize(width: 380, height: 620)
    static let barHeight: CGFloat = 40
    static var size: NSSize { NSSize(width: webSize.width, height: webSize.height + barHeight) }

    private let bridge: TimerBridge
    private var webView: WKWebView!
    private var titleObservation: NSKeyValueObservation?

    init(bridge: TimerBridge) {
        self.bridge = bridge
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    override func loadView() {
        let size = Self.size
        let root = NSView(frame: NSRect(origin: .zero, size: size))

        let contentController = WKUserContentController()
        contentController.add(WeakScriptMessageHandler(delegate: bridge), name: "pinkmodoroNative")
        let config = WKWebViewConfiguration()
        config.userContentController = contentController

        webView = WKWebView(
            frame: NSRect(x: 0, y: Self.barHeight, width: Self.webSize.width, height: Self.webSize.height),
            configuration: config
        )
        webView.autoresizingMask = [.width, .height]
        root.addSubview(webView)

        let divider = NSBox(frame: NSRect(x: 0, y: Self.barHeight - 1, width: size.width, height: 1))
        divider.boxType = .separator
        divider.autoresizingMask = [.width]
        root.addSubview(divider)

        let openButton = NSButton(title: "브라우저에서 열기", target: self, action: #selector(openInBrowser))
        openButton.bezelStyle = .rounded
        openButton.sizeToFit()
        openButton.frame.origin = NSPoint(x: 8, y: (Self.barHeight - openButton.frame.height) / 2)
        root.addSubview(openButton)

        let quitButton = NSButton(title: "종료", target: self, action: #selector(quit))
        quitButton.bezelStyle = .rounded
        quitButton.sizeToFit()
        quitButton.frame.origin = NSPoint(
            x: size.width - quitButton.frame.width - 8,
            y: (Self.barHeight - quitButton.frame.height) / 2
        )
        quitButton.autoresizingMask = [.minXMargin]
        root.addSubview(quitButton)

        view = root
        preferredContentSize = size

        titleObservation = webView.observe(\.title, options: [.new]) { [weak self] _, change in
            guard let title = change.newValue ?? nil, !title.isEmpty else { return }
            DispatchQueue.main.async { self?.bridge.menuBarLabel = title }
        }
        webView.load(URLRequest(url: Self.siteURL))
    }

    func reload() {
        _ = view // make sure the web view exists
        webView.reload()
    }

    @objc private func openInBrowser() { NSWorkspace.shared.open(Self.siteURL) }
    @objc private func quit() { NSApp.terminate(nil) }
}
