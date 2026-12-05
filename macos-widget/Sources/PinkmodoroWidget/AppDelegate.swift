import AppKit
import Combine
import UserNotifications

/// Owns the menu bar item.
/// - Left click: toggles a popover holding the web app.
/// - Right click: a small menu (open as window / reload / open in browser / quit),
///   which also works as a fallback if the popover ever misbehaves.
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var statusItem: NSStatusItem!
    private let popover = NSPopover()
    private let bridge = TimerBridge()
    private lazy var content = WebContentViewController(bridge: bridge)
    private var window: NSWindow?
    private var cancellables: Set<AnyCancellable> = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        popover.behavior = .transient
        popover.animates = false
        popover.contentSize = WebContentViewController.size

        refreshStatusItem()
        bridge.objectWillChange
            .sink { [weak self] _ in
                // objectWillChange fires before the new value is stored.
                DispatchQueue.main.async { self?.refreshStatusItem() }
            }
            .store(in: &cancellables)
    }

    private func refreshStatusItem() {
        guard let button = statusItem.button else { return }
        button.image = PinkmodoroIcon.draw(ratio: bridge.ratio, running: bridge.running)
        button.imagePosition = .imageLeading
        button.font = .systemFont(ofSize: 13)
        button.title = " " + bridge.menuBarLabel
    }

    // MARK: - Clicks

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        let event = NSApp.currentEvent
        let isRightClick = event?.type == .rightMouseUp
            || (event?.modifierFlags.contains(.control) ?? false)
        if isRightClick {
            showMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        // The web view can live in only one place: pull it out of the
        // standalone window if it is open there.
        window?.close()
        popover.contentViewController = content
        NSApp.activate(ignoringOtherApps: true)
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func showMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "창으로 열기", action: #selector(openWindow), keyEquivalent: "").target = self
        menu.addItem(withTitle: "새로고침", action: #selector(reload), keyEquivalent: "r").target = self
        menu.addItem(withTitle: "브라우저에서 열기", action: #selector(openInBrowser), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "종료", action: #selector(quit), keyEquivalent: "q").target = self

        // Attach the menu only for this click so a left click keeps toggling the popover.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - Menu actions

    @objc private func openWindow() {
        if popover.isShown { popover.performClose(nil) }
        popover.contentViewController = nil

        if window == nil {
            let w = NSWindow(
                contentRect: NSRect(origin: .zero, size: WebContentViewController.size),
                styleMask: [.titled, .closable, .miniaturizable],
                backing: .buffered,
                defer: false
            )
            w.title = "핑크모도로"
            w.isReleasedWhenClosed = false
            w.delegate = self
            window = w
        }
        window?.contentViewController = content
        window?.center()
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    func windowWillClose(_ notification: Notification) {
        window?.contentViewController = nil
    }

    @objc private func reload() { content.reload() }
    @objc private func openInBrowser() { NSWorkspace.shared.open(WebContentViewController.siteURL) }
    @objc private func quit() { NSApp.terminate(nil) }
}
