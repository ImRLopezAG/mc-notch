import AppKit
import SwiftUI
import MCNotchCore
import UniformTypeIdentifiers

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var notchWindow: NSWindow?
    private var statusItem: NSStatusItem?
    private var settingsWindow: NSWindow?
    
    static var expandNotch: (() -> Void)?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        
        setupStatusItem()
        setupNotchWindow()
        startServices()
    }
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "rectangle.topthird.inset.filled", accessibilityDescription: "MC Notch")
        }
        
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Settings...", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit MC Notch", action: #selector(quitApp), keyEquivalent: "q"))
        
        statusItem?.menu = menu
    }
    
    private func setupNotchWindow() {
        guard let screen = NSScreen.main else { return }
        
        // Window size to accommodate expanded state
        let windowWidth: CGFloat = 380
        let windowHeight: CGFloat = 180
        
        // Position centered at very top of screen (where notch is)
        let x = screen.frame.midX - (windowWidth / 2)
        let y = screen.frame.maxY - windowHeight
        
        let window = NSPanel(
            contentRect: NSRect(x: x, y: y, width: windowWidth, height: windowHeight),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        
        window.level = .screenSaver  // Very high level to be above menu bar
        window.backgroundColor = .clear
        window.isOpaque = false
        window.hasShadow = false
        window.ignoresMouseEvents = false
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        window.isMovableByWindowBackground = false
        window.hidesOnDeactivate = false
        window.acceptsMouseMovedEvents = true
        
        let contentView = NotchContentView()
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        let hostingView = NSHostingView(rootView: contentView)
        hostingView.wantsLayer = true
        window.contentView = hostingView
        window.orderFrontRegardless()
        
        notchWindow = window
    }
    
    private func startServices() {
        ClipboardManager.shared.startMonitoring()
        SystemMonitor.shared.startMonitoring()
        Task {
            await CalendarManager.shared.requestAccess()
        }
    }
    
    @objc private func openSettings() {
        if settingsWindow == nil {
            let settingsView = SettingsView()
            let hostingController = NSHostingController(rootView: settingsView)
            
            let window = NSWindow(contentViewController: hostingController)
            window.title = "MC Notch Settings"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.setContentSize(NSSize(width: 450, height: 350))
            window.center()
            
            settingsWindow = window
        }
        
        settingsWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
    
    nonisolated func applicationWillTerminate(_ notification: Notification) {
        Task { @MainActor in
            ClipboardManager.shared.stopMonitoring()
            SystemMonitor.shared.stopMonitoring()
            MediaController.shared.stopMonitoring()
        }
    }
}
