import AppKit
import Logging
import UniformTypeIdentifiers

public struct ShelfItem: Identifiable, Sendable {
    public let id: UUID
    public let url: URL
    public let name: String
    public let icon: NSImage
    public let addedAt: Date
    
    public init(url: URL) {
        self.id = UUID()
        self.url = url
        self.name = url.lastPathComponent
        self.icon = NSWorkspace.shared.icon(forFile: url.path)
        self.addedAt = Date()
    }
}

@MainActor
public final class FileShelf: ObservableObject {
    public static let shared = FileShelf()
    
    private let logger = Logger(label: "com.mcnotch.fileshelf")
    
    @Published public var items: [ShelfItem] = []
    
    public let maxItems: Int = 10
    
    private init() {
        logger.info("FileShelf initialized")
    }
    
    public func addFile(_ url: URL) {
        guard items.count < maxItems else {
            logger.warning("Shelf is full, removing oldest item")
            items.removeFirst()
            return
        }
        
        if items.contains(where: { $0.url == url }) {
            logger.info("File already in shelf: \(url.lastPathComponent)")
            return
        }
        
        let item = ShelfItem(url: url)
        items.append(item)
        logger.info("Added file to shelf: \(url.lastPathComponent)")
    }
    
    public func removeFile(_ item: ShelfItem) {
        items.removeAll { $0.id == item.id }
        logger.info("Removed file from shelf: \(item.name)")
    }
    
    public func clearShelf() {
        items.removeAll()
        logger.info("Shelf cleared")
    }
    
    public func openFile(_ item: ShelfItem) {
        NSWorkspace.shared.open(item.url)
    }
    
    public func revealInFinder(_ item: ShelfItem) {
        NSWorkspace.shared.activateFileViewerSelecting([item.url])
    }
    
    public func shareViaAirDrop(_ items: [ShelfItem]) {
        let urls = items.map { $0.url }
        
        guard let service = NSSharingService(named: .sendViaAirDrop) else {
            logger.error("AirDrop service not available")
            return
        }
        
        if service.canPerform(withItems: urls) {
            service.perform(withItems: urls)
        } else {
            logger.warning("Cannot perform AirDrop with selected items")
        }
    }
    
    public func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        var handled = false
        
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] item, error in
                    if let error = error {
                        Task { @MainActor in
                            self?.logger.error("Drop error: \(error.localizedDescription)")
                        }
                        return
                    }
                    
                    if let data = item as? Data,
                       let url = URL(dataRepresentation: data, relativeTo: nil) {
                        Task { @MainActor in
                            self?.addFile(url)
                        }
                    } else if let url = item as? URL {
                        Task { @MainActor in
                            self?.addFile(url)
                        }
                    }
                }
                handled = true
            }
        }
        
        return handled
    }
}
