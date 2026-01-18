import AppKit
import Foundation
import Logging

public struct NotchTimer: Identifiable, Sendable {
    public let id: UUID
    public let name: String
    public let duration: TimeInterval
    public var remaining: TimeInterval
    public var isRunning: Bool
    public let createdAt: Date
    
    public var progress: Double {
        guard duration > 0 else { return 0 }
        return 1.0 - (remaining / duration)
    }
    
    public var formattedRemaining: String {
        let hours = Int(remaining) / 3600
        let minutes = (Int(remaining) % 3600) / 60
        let seconds = Int(remaining) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    public init(name: String, duration: TimeInterval) {
        self.id = UUID()
        self.name = name
        self.duration = duration
        self.remaining = duration
        self.isRunning = false
        self.createdAt = Date()
    }
}

@MainActor
public final class TimerManager: ObservableObject {
    public static let shared = TimerManager()
    
    private let logger = Logger(label: "com.mcnotch.timer")
    
    @Published public var timers: [NotchTimer] = []
    @Published public var activeTimer: NotchTimer?
    
    private var updateTimer: Timer?
    
    private init() {
        logger.info("TimerManager initialized")
        startUpdateLoop()
    }
    
    private func startUpdateLoop() {
        updateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateTimers()
            }
        }
    }
    
    private func updateTimers() {
        for index in timers.indices {
            if timers[index].isRunning && timers[index].remaining > 0 {
                timers[index].remaining -= 1
                
                if timers[index].remaining <= 0 {
                    timers[index].remaining = 0
                    timers[index].isRunning = false
                    timerCompleted(timers[index])
                }
            }
        }
        
        if let activeId = activeTimer?.id,
           let updated = timers.first(where: { $0.id == activeId }) {
            activeTimer = updated
        }
    }
    
    private func timerCompleted(_ timer: NotchTimer) {
        logger.info("Timer completed: \(timer.name)")
        
        // Play system alert sound
        if let sound = NSSound(named: .init("Glass")) {
            sound.play()
        } else if let sound = NSSound(named: .init("Ping")) {
            sound.play()
        } else {
            NSSound.beep()
        }
        
        // Show system notification using deprecated but working API for non-bundled apps
        showNotification(title: "Timer Complete", message: "\(timer.name) has finished!")
    }
    
    private func showNotification(title: String, message: String) {
        // Use osascript to show a native notification (works without bundle ID)
        let script = """
        display notification "\(message)" with title "\(title)" sound name "Glass"
        """
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        
        do {
            try process.run()
        } catch {
            logger.error("Failed to show notification: \(error.localizedDescription)")
        }
    }
    
    public func createTimer(name: String, minutes: Int, seconds: Int = 0) {
        let duration = TimeInterval(minutes * 60 + seconds)
        let timer = NotchTimer(name: name, duration: duration)
        timers.append(timer)
        
        if activeTimer == nil {
            activeTimer = timer
        }
        
        logger.info("Created timer: \(name) for \(minutes)m \(seconds)s")
    }
    
    public func createPomodoro() {
        createTimer(name: "Pomodoro", minutes: 25)
    }
    
    public func createShortBreak() {
        createTimer(name: "Short Break", minutes: 5)
    }
    
    public func createLongBreak() {
        createTimer(name: "Long Break", minutes: 15)
    }
    
    public func startTimer(_ timer: NotchTimer) {
        guard let index = timers.firstIndex(where: { $0.id == timer.id }) else { return }
        timers[index].isRunning = true
        activeTimer = timers[index]
        logger.info("Started timer: \(timer.name)")
    }
    
    public func pauseTimer(_ timer: NotchTimer) {
        guard let index = timers.firstIndex(where: { $0.id == timer.id }) else { return }
        timers[index].isRunning = false
        activeTimer = timers[index]
        logger.info("Paused timer: \(timer.name)")
    }
    
    public func resetTimer(_ timer: NotchTimer) {
        guard let index = timers.firstIndex(where: { $0.id == timer.id }) else { return }
        timers[index].remaining = timers[index].duration
        timers[index].isRunning = false
        activeTimer = timers[index]
        logger.info("Reset timer: \(timer.name)")
    }
    
    public func deleteTimer(_ timer: NotchTimer) {
        timers.removeAll { $0.id == timer.id }
        
        if activeTimer?.id == timer.id {
            activeTimer = timers.first
        }
        
        logger.info("Deleted timer: \(timer.name)")
    }
    
    public func setActiveTimer(_ timer: NotchTimer) {
        activeTimer = timer
    }
}
