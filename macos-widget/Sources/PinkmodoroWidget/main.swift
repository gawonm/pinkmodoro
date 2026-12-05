import AppKit

// Plain AppKit entry point. The widget used to be a SwiftUI `App`, which
// needs at least one Scene; the placeholder `Settings` scene popped up as a
// blank window and the workaround for that broke the menu bar icon's clicks.
// A menu-bar-only app has no windows to describe, so skip SwiftUI's
// lifecycle entirely and run NSApplication directly.
let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // no Dock icon (Info.plist also sets LSUIElement)
app.run()
