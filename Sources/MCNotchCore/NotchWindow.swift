import AppKit
import SwiftUI

public class NotchWindow: NSPanel {
    public var isExpanded: Bool = false
    
    private var trackingArea: NSTrackingArea?
    private var expandedSize: NSSize = NSSize(width: 420, height: 180)
    private var collapsedSize: NSSize = NSSize(width: 200, height: 32)
    
    public init() {
        super.init(
            contentRect: NotchManager.shared.notchFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        setupWindow()
    }
    
    private func setupWindow() {
        self.level = .statusBar + 1
        self.backgroundColor = .clear
        self.isOpaque = false
        self.hasShadow = false
        self.ignoresMouseEvents = false
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        self.isMovableByWindowBackground = false
        self.hidesOnDeactivate = false
        self.animationBehavior = .none
        
        setupTrackingArea()
    }
    
    private func setupTrackingArea() {
        if let contentView = self.contentView {
            if let existing = trackingArea {
                contentView.removeTrackingArea(existing)
            }
            
            trackingArea = NSTrackingArea(
                rect: contentView.bounds,
                options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                owner: self,
                userInfo: nil
            )
            
            if let trackingArea = trackingArea {
                contentView.addTrackingArea(trackingArea)
            }
        }
    }
    
    public override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        if !isExpanded {
            expand()
        }
    }
    
    public override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        if isExpanded {
            collapse()
        }
    }
    
    public func expand(animated: Bool = true) {
        guard !isExpanded else { return }
        isExpanded = true
        
        let newFrame = NotchManager.shared.getExpandedNotchRect()
        
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                self.animator().setFrame(newFrame, display: true)
            }
        } else {
            setFrame(newFrame, display: true)
        }
        
        setupTrackingArea()
        NotificationCenter.default.post(name: .notchDidExpand, object: nil)
    }
    
    public func collapse(animated: Bool = true) {
        guard isExpanded else { return }
        isExpanded = false
        
        let newFrame = NotchManager.shared.notchFrame
        
        if animated {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.25
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                self.animator().setFrame(newFrame, display: true)
            }
        } else {
            setFrame(newFrame, display: true)
        }
        
        setupTrackingArea()
        NotificationCenter.default.post(name: .notchDidCollapse, object: nil)
    }
    
    public func setExpandedSize(_ size: NSSize) {
        self.expandedSize = size
    }
}

public extension Notification.Name {
    static let notchDidExpand = Notification.Name("notchDidExpand")
    static let notchDidCollapse = Notification.Name("notchDidCollapse")
}
