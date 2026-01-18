import SwiftUI
import MCNotchCore

struct ToolsView: View {
    @State private var selectedTool: Tool = .timer
    
    enum Tool: String, CaseIterable {
        case timer = "Timer"
        case pomodoro = "Pomodoro"
        case stopwatch = "Stopwatch"
        case counter = "Counter"
    }
    
    var body: some View {
        VStack(spacing: 12) {
            toolSelector
            
            switch selectedTool {
            case .timer:
                TimerToolView()
            case .pomodoro:
                PomodoroView()
            case .stopwatch:
                StopwatchView()
            case .counter:
                CounterView()
            }
        }
    }
    
    private var toolSelector: some View {
        HStack(spacing: 8) {
            ForEach(Tool.allCases, id: \.self) { tool in
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        selectedTool = tool
                    }
                } label: {
                    Text(tool.rawValue)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(selectedTool == tool ? .white : .gray)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            selectedTool == tool ?
                            Color.white.opacity(0.2) : Color.clear
                        )
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TimerToolView: View {
    @ObservedObject private var timerManager = TimerManager.shared
    @State private var minutes: Int = 5
    
    var body: some View {
        VStack(spacing: 8) {
            if let timer = timerManager.activeTimer {
                VStack(spacing: 4) {
                    Text(timer.formattedRemaining)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    
                    ProgressView(value: timer.progress)
                        .progressViewStyle(.linear)
                        .tint(.white)
                    
                    HStack(spacing: 16) {
                        Button {
                            if timer.isRunning {
                                timerManager.pauseTimer(timer)
                            } else {
                                timerManager.startTimer(timer)
                            }
                        } label: {
                            Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: 16))
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            timerManager.resetTimer(timer)
                        } label: {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 14))
                        }
                        .buttonStyle(.plain)
                    }
                    .foregroundColor(.white)
                }
            } else {
                HStack {
                    Stepper("\(minutes) min", value: $minutes, in: 1...120)
                        .labelsHidden()
                    
                    Text("\(minutes) min")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                    
                    Button("Start") {
                        timerManager.createTimer(name: "Timer", minutes: minutes)
                        if let timer = timerManager.timers.last {
                            timerManager.startTimer(timer)
                        }
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.2))
                    .clipShape(Capsule())
                }
                .foregroundColor(.white)
            }
        }
    }
}

struct PomodoroView: View {
    @ObservedObject private var timerManager = TimerManager.shared
    
    var body: some View {
        VStack(spacing: 8) {
            if let timer = timerManager.activeTimer {
                VStack(spacing: 4) {
                    Text(timer.name)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                    
                    Text(timer.formattedRemaining)
                        .font(.system(size: 28, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    
                    HStack(spacing: 16) {
                        Button {
                            if timer.isRunning {
                                timerManager.pauseTimer(timer)
                            } else {
                                timerManager.startTimer(timer)
                            }
                        } label: {
                            Image(systemName: timer.isRunning ? "pause.fill" : "play.fill")
                        }
                        .buttonStyle(.plain)
                    }
                    .foregroundColor(.white)
                }
            } else {
                HStack(spacing: 12) {
                    Button("Work (25m)") {
                        timerManager.createPomodoro()
                        if let timer = timerManager.timers.last {
                            timerManager.startTimer(timer)
                        }
                    }
                    
                    Button("Short (5m)") {
                        timerManager.createShortBreak()
                        if let timer = timerManager.timers.last {
                            timerManager.startTimer(timer)
                        }
                    }
                    
                    Button("Long (15m)") {
                        timerManager.createLongBreak()
                        if let timer = timerManager.timers.last {
                            timerManager.startTimer(timer)
                        }
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundColor(.white)
            }
        }
    }
}

struct StopwatchView: View {
    @State private var elapsed: TimeInterval = 0
    @State private var isRunning = false
    @State private var timer: Timer?
    
    var body: some View {
        VStack(spacing: 8) {
            Text(formattedTime)
                .font(.system(size: 28, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
            
            HStack(spacing: 16) {
                Button {
                    if isRunning {
                        stopTimer()
                    } else {
                        startTimer()
                    }
                } label: {
                    Image(systemName: isRunning ? "pause.fill" : "play.fill")
                        .font(.system(size: 16))
                }
                .buttonStyle(.plain)
                
                Button {
                    resetTimer()
                } label: {
                    Image(systemName: "arrow.counterclockwise")
                        .font(.system(size: 14))
                }
                .buttonStyle(.plain)
            }
            .foregroundColor(.white)
        }
    }
    
    private var formattedTime: String {
        let minutes = Int(elapsed) / 60
        let seconds = Int(elapsed) % 60
        let hundredths = Int((elapsed.truncatingRemainder(dividingBy: 1)) * 100)
        return String(format: "%02d:%02d.%02d", minutes, seconds, hundredths)
    }
    
    private func startTimer() {
        isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: 0.01, repeats: true) { [self] _ in
            Task { @MainActor in
                elapsed += 0.01
            }
        }
    }
    
    private func stopTimer() {
        isRunning = false
        timer?.invalidate()
        timer = nil
    }
    
    private func resetTimer() {
        stopTimer()
        elapsed = 0
    }
}

struct CounterView: View {
    @State private var count: Int = 0
    
    var body: some View {
        HStack(spacing: 20) {
            Button {
                count = max(0, count - 1)
            } label: {
                Image(systemName: "minus.circle.fill")
                    .font(.system(size: 24))
            }
            .buttonStyle(.plain)
            
            Text("\(count)")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(.white)
                .frame(minWidth: 60)
            
            Button {
                count += 1
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 24))
            }
            .buttonStyle(.plain)
        }
        .foregroundColor(.white)
    }
}


