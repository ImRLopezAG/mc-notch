import AppKit
import Logging

public final class NotchManager: NSObject, @unchecked Sendable {
    public static let shared = NotchManager()
    
    private let logger = Logger(label: "com.mcnotch.notchmanager")
    
    public struct NotchSize: Sendable {
        public let width: CGFloat
        public let height: CGFloat
        
        public static let `default` = NotchSize(width: 200, height: 32)
        public static let expanded = NotchSize(width: 420, height: 180)
    }
    
    public var notchFrame: NSRect {
        guard let screen = NSScreen.main else {
            return .zero
        }
        
        let notchWidth: CGFloat = 200
        let notchHeight: CGFloat = 32
        let screenFrame = screen.frame
        let visibleFrame = screen.visibleFrame
        
        let menuBarHeight = screenFrame.height - visibleFrame.height - visibleFrame.origin.y
        
        let x = screenFrame.midX - (notchWidth / 2)
        let y = screenFrame.maxY - menuBarHeight
        
        return NSRect(x: x, y: y, width: notchWidth, height: notchHeight)
    }
    
    public func hasNotch() -> Bool {
        guard let screen = NSScreen.main else { return false }
        
        if let auxiliaryTopLeftArea = screen.auxiliaryTopLeftArea,
           let auxiliaryTopRightArea = screen.auxiliaryTopRightArea {
            let notchWidth = screen.frame.width - auxiliaryTopLeftArea.width - auxiliaryTopRightArea.width
            return notchWidth > 0
        }
        
        return false
    }
    
    public func getNotchRect() -> NSRect? {
        guard let screen = NSScreen.main else { return nil }
        
        if let leftArea = screen.auxiliaryTopLeftArea,
           let rightArea = screen.auxiliaryTopRightArea {
            let notchWidth = screen.frame.width - leftArea.width - rightArea.width
            let notchHeight: CGFloat = 38
            let x = leftArea.width
            let y = screen.frame.height - notchHeight
            
            return NSRect(x: x, y: y, width: notchWidth, height: notchHeight)
        }
        
        return nil
    }
    
    public func getExpandedNotchRect(size: NotchSize = .expanded) -> NSRect {
        guard let screen = NSScreen.main else { return .zero }
        
        let x = screen.frame.midX - (size.width / 2)
        let y = screen.frame.maxY - size.height
        
        return NSRect(x: x, y: y, width: size.width, height: size.height)
    }
    
    private override init() {
        super.init()
        logger.info("NotchManager initialized")
    }
}
