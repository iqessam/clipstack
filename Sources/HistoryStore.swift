import AppKit

struct ClipItem: Codable, Equatable {
    enum Kind: String, Codable { case text, image }
    let id: UUID
    let kind: Kind
    let text: String?
    let imageFile: String?
    let imageHash: Int?
    let date: Date
}

final class HistoryStore {
    let limit: Int
    private(set) var items: [ClipItem] = []
    var onChange: (() -> Void)?

    let dir: URL
    private var indexURL: URL { dir.appendingPathComponent("history.json") }

    init(limit: Int) {
        self.limit = limit
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        dir = base.appendingPathComponent("ClipStack", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        load()
    }

    func addText(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        if let i = items.firstIndex(where: { $0.kind == .text && $0.text == text }) {
            let existing = items.remove(at: i)
            items.insert(existing, at: 0)
        } else {
            items.insert(ClipItem(id: UUID(), kind: .text, text: text, imageFile: nil, imageHash: nil, date: Date()), at: 0)
        }
        trimAndSave()
    }

    func addImage(pngData: Data) {
        let hash = pngData.hashValue
        if let i = items.firstIndex(where: { $0.kind == .image && $0.imageHash == hash }) {
            let existing = items.remove(at: i)
            items.insert(existing, at: 0)
        } else {
            let id = UUID()
            let name = "\(id.uuidString).png"
            do { try pngData.write(to: dir.appendingPathComponent(name)) } catch { return }
            items.insert(ClipItem(id: id, kind: .image, text: nil, imageFile: name, imageHash: hash, date: Date()), at: 0)
        }
        trimAndSave()
    }

    func imageURL(for item: ClipItem) -> URL? {
        item.imageFile.map { dir.appendingPathComponent($0) }
    }

    func clear() {
        items.forEach(deleteFile)
        items.removeAll()
        save()
        onChange?()
    }

    private func trimAndSave() {
        while items.count > limit { deleteFile(items.removeLast()) }
        save()
        onChange?()
    }

    private func deleteFile(_ item: ClipItem) {
        if let url = imageURL(for: item) { try? FileManager.default.removeItem(at: url) }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) { try? data.write(to: indexURL, options: .atomic) }
    }

    private func load() {
        guard let data = try? Data(contentsOf: indexURL),
              let decoded = try? JSONDecoder().decode([ClipItem].self, from: data) else { return }
        items = decoded.filter { $0.kind == .text || FileManager.default.fileExists(atPath: imageURL(for: $0)!.path) }
    }
}
