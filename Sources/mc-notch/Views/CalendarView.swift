import SwiftUI
import MCNotchCore

struct CalendarView: View {
    @ObservedObject private var calendarManager = CalendarManager.shared
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !calendarManager.hasAccess {
                noAccessView
            } else if calendarManager.upcomingEvents.isEmpty {
                emptyView
            } else {
                eventsList
            }
        }
    }
    
    private var noAccessView: some View {
        VStack(spacing: 8) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 24))
                .foregroundColor(.orange)
            
            Text("Calendar access required")
                .font(.system(size: 12))
                .foregroundColor(.gray)
            
            Button("Grant Access") {
                Task {
                    await calendarManager.requestAccess()
                }
            }
            .buttonStyle(.plain)
            .font(.system(size: 11))
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(Color.white.opacity(0.2))
            .clipShape(Capsule())
            .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "calendar")
                .font(.system(size: 24))
                .foregroundColor(.gray)
            
            Text("No upcoming events")
                .font(.system(size: 12))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
    }
    
    private var eventsList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(calendarManager.upcomingEvents.prefix(4)) { event in
                    EventRow(event: event)
                }
            }
        }
    }
}

struct EventRow: View {
    let event: CalendarEvent
    
    var body: some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(event.calendarColor.map { Color(cgColor: $0) } ?? Color.blue)
                .frame(width: 4)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                HStack(spacing: 4) {
                    Text(event.formattedTime)
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                    
                    if event.isNow {
                        Text("NOW")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.green)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.green.opacity(0.2))
                            .clipShape(Capsule())
                    } else {
                        Text(event.timeUntil)
                            .font(.system(size: 10))
                            .foregroundColor(.gray.opacity(0.7))
                    }
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}


