import AppKit
import ServiceManagement

final class StatusMenu: NSObject, NSMenuDelegate {
    private let store: HistoryStore
    private let paster: Paster
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()

    init(store: HistoryStore, paster: Paster) {
        self.store = store
        self.paster = paster
        super.init()
        statusItem.button?.image = NSImage(systemSymbolName: "list.clipboard", accessibilityDescription: "ClipStack")
            ?? NSImage(systemSymbolName: "doc.on.clipboard", accessibilityDescription: "ClipStack")
        menu.delegate = self
        statusItem.menu = menu
        rebuild()
        store.onChange = { [weak self] in self?.rebuild() }
    }

    func popUpAtMouse() {
        paster.previousApp = NSWorkspace.shared.frontmostApplication
        NSApp.activate(ignoringOtherApps: true)
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    func menuWillOpen(_ menu: NSMenu) {
        // Opened from the menu bar: remember who was in front (if it isn't us).
        if paster.previousApp == nil, let front = NSWorkspace.shared.frontmostApplication,
           front.bundleIdentifier != Bundle.main.bundleIdentifier {
            paster.previousApp = front
        }
    }

    private func rebuild() {
        menu.removeAllItems()
        let header = NSMenuItem(title: "Clipboard History  (⌥⌘V)", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)

        if store.items.isEmpty {
            let empty = NSMenuItem(title: "Nothing copied yet", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        }

        for (i, item) in store.items.enumerated() {
            let key = i < 9 ? "\(i + 1)" : (i == 9 ? "0" : "")
            let mi = NSMenuItem(title: "", action: #selector(select(_:)), keyEquivalent: key)
            mi.keyEquivalentModifierMask = []
            mi.target = self
            mi.representedObject = item.id
            switch item.kind {
            case .text:
                mi.title = Self.preview(item.text ?? "")
                mi.toolTip = String((item.text ?? "").prefix(1000))
            case .image:
                mi.title = "Image"
                if let url = store.imageURL(for: item), let img = NSImage(contentsOf: url) {
                    mi.image = Self.thumbnail(img)
                    mi.title = "Image  \(Int(img.size.width))×\(Int(img.size.height))"
                }
            }
            menu.addItem(mi)
        }

        menu.addItem(.separator())
        let clear = NSMenuItem(title: "Clear History", action: #selector(clearHistory), keyEquivalent: "")
        clear.target = self
        clear.isEnabled = !store.items.isEmpty
        menu.addItem(clear)

        let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        let quit = NSMenuItem(title: "Quit ClipStack", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    @objc private func select(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID,
              let item = store.items.first(where: { $0.id == id }) else { return }
        paster.paste(item, store: store)
    }

    @objc private func clearHistory() { store.clear() }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() }
            else { try SMAppService.mainApp.register() }
        } catch {
            NSLog("ClipStack login item error: \(error)")
        }
        rebuild()
    }

    private static func preview(_ s: String) -> String {
        let oneLine = s.trimmingCharacters(in: .whitespacesAndNewlines)
            .components(separatedBy: .newlines).joined(separator: " ⏎ ")
        return oneLine.count > 50 ? String(oneLine.prefix(50)) + "…" : oneLine
    }

    private static func thumbnail(_ img: NSImage) -> NSImage {
        let maxSide: CGFloat = 32
        let scale = min(maxSide / max(img.size.width, 1), maxSide / max(img.size.height, 1), 1)
        let size = NSSize(width: img.size.width * scale, height: img.size.height * scale)
        return NSImage(size: size, flipped: false) { rect in
            img.draw(in: rect)
            return true
        }
    }
}
