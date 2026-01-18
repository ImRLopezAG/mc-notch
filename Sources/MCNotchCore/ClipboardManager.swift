import AppKit
import Logging

public struct ClipboardItem: Identifiable, Sendable {
    public let id: UUID
    public let content: String
    public let timestamp: Date
    public let type: ItemType
    
    public enum ItemType: Sendable {
        case text
        case url
        case image
    }
    
    public init(content: String, type: ItemType = .text) {
        self.id = UUID()
        self.content = content
        self.timestamp = Date()
        self.type = type
    }
}

@MainActor
public final class ClipboardManager: ObservableObject {
    public static let shared = ClipboardManager()
    
    private let logger = Logger(label: "com.mcnotch.clipboard")
    
    @Published public var history: [ClipboardItem] = []
    
    public let maxItems: Int = 50
    
    private var lastChangeCount: Int = 0
    private var monitorTimer: Timer?
    
    private init() {
        logger.info("ClipboardManager initialized")
    }
    
    public func startMonitoring() {
        lastChangeCount = NSPasteboard.general.changeCount
        
        monitorTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.checkForChanges()
            }
        }
        
        logger.info("Clipboard monitoring started")
    }
    
    public func stopMonitoring() {
        monitorTimer?.invalidate()
        monitorTimer = nil
        logger.info("Clipboard monitoring stopped")
    }
    
    private func checkForChanges() {
        let pasteboard = NSPasteboard.general
        let currentCount = pasteboard.changeCount
        
        guard currentCount != lastChangeCount else { return }
        lastChangeCount = currentCount
        
        if let string = pasteboard.string(forType: .string), !string.isEmpty {
            if history.first?.content != string {
                addItem(string)
            }
        }
    }
    
    private func addItem(_ content: String) {
        let type: ClipboardItem.ItemType
        if let url = URL(string: content), url.scheme != nil {
            type = .url
        } else {
            type = .text
        }
        
        let item = ClipboardItem(content: content, type: type)
        history.insert(item, at: 0)
        
        if history.count > maxItems {
            history.removeLast()
        }
        
        logger.debug("Added clipboard item: \(content.prefix(50))...")
    }
    
    public func copyToClipboard(_ item: ClipboardItem) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(item.content, forType: .string)
        
        if let index = history.firstIndex(where: { $0.id == item.id }) {
            history.remove(at: index)
            history.insert(item, at: 0)
        }
        
        lastChangeCount = pasteboard.changeCount
        logger.info("Copied item to clipboard")
    }
    
    public func removeItem(_ item: ClipboardItem) {
        history.removeAll { $0.id == item.id }
    }
    
    public func clearHistory() {
        history.removeAll()
        logger.info("Clipboard history cleared")
    }
}
