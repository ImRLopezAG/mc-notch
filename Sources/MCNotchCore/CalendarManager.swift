import EventKit
import Foundation
import Logging

public struct CalendarEvent: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let startDate: Date
    public let endDate: Date
    public let isAllDay: Bool
    public let calendarColor: CGColor?
    
    public var isNow: Bool {
        let now = Date()
        return startDate <= now && endDate >= now
    }
    
    public var isUpcoming: Bool {
        return startDate > Date()
    }
    
    public var formattedTime: String {
        if isAllDay {
            return "All Day"
        }
        
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: startDate)
    }
    
    public var timeUntil: String {
        let now = Date()
        let interval = startDate.timeIntervalSince(now)
        
        if interval < 0 {
            return "Now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "in \(minutes)m"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "in \(hours)h"
        } else {
            let days = Int(interval / 86400)
            return "in \(days)d"
        }
    }
}

@MainActor
public final class CalendarManager: ObservableObject {
    public static let shared = CalendarManager()
    
    private let logger = Logger(label: "com.mcnotch.calendar")
    private let eventStore = EKEventStore()
    
    @Published public var events: [CalendarEvent] = []
    @Published public var hasAccess: Bool = false
    @Published public var todayEvents: [CalendarEvent] = []
    @Published public var upcomingEvents: [CalendarEvent] = []
    
    private init() {
        logger.info("CalendarManager initialized")
    }
    
    public func requestAccess() async {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            hasAccess = granted
            
            if granted {
                logger.info("Calendar access granted")
                await fetchEvents()
            } else {
                logger.warning("Calendar access denied")
            }
        } catch {
            logger.error("Calendar access error: \(error.localizedDescription)")
            hasAccess = false
        }
    }
    
    public func fetchEvents() async {
        guard hasAccess else {
            logger.warning("No calendar access")
            return
        }
        
        let now = Date()
        let calendar = Calendar.current
        
        guard let endDate = calendar.date(byAdding: .day, value: 7, to: now) else { return }
        
        let predicate = eventStore.predicateForEvents(
            withStart: now,
            end: endDate,
            calendars: nil
        )
        
        let ekEvents = eventStore.events(matching: predicate)
        
        events = ekEvents.map { event in
            CalendarEvent(
                id: event.eventIdentifier,
                title: event.title ?? "Untitled",
                startDate: event.startDate,
                endDate: event.endDate,
                isAllDay: event.isAllDay,
                calendarColor: event.calendar.cgColor
            )
        }.sorted { $0.startDate < $1.startDate }
        
        let startOfToday = calendar.startOfDay(for: now)
        let endOfToday = calendar.date(byAdding: .day, value: 1, to: startOfToday)!
        
        todayEvents = events.filter { event in
            event.startDate >= startOfToday && event.startDate < endOfToday
        }
        
        upcomingEvents = Array(events.prefix(5))
        
        logger.info("Fetched \(events.count) events")
    }
    
    public func startAutoRefresh() {
        Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.fetchEvents()
            }
        }
    }
}
