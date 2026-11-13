import AppKit

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()

final class AppDelegate: NSObject, NSApplicationDelegate {
    var store: HistoryStore!
    var monitor: ClipboardMonitor!
    var menu: StatusMenu!
    var hotKey: HotKey!

    func applicationDidFinishLaunching(_ notification: Notification) {
        store = HistoryStore(limit: 10)
        monitor = ClipboardMonitor(store: store)
        let paster = Paster(monitor: monitor)
        menu = StatusMenu(store: store, paster: paster)
        monitor.start()
        // ⌥⌘V
        hotKey = HotKey(keyCode: 9, modifiers: [.command, .option]) { [weak self] in
            self?.menu.popUpAtMouse()
        }
        Paster.requestAccessibilityIfNeeded()
    }
}
