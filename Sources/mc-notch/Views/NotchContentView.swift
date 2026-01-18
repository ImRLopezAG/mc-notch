import SwiftUI
import MCNotchCore
import UniformTypeIdentifiers

// Single animated bar with BPM-based timing
struct WaveBar: View {
    let color: Color
    let barIndex: Int
    let bpm: Int
    
    @State private var height: CGFloat = 4
    
    // Convert BPM to animation duration
    // Higher BPM = faster animation (shorter duration)
    private var baseDuration: Double {
        // BPM 60 = 0.3s, BPM 120 = 0.15s, BPM 180 = 0.1s
        let duration = 18.0 / Double(max(bpm, 60))
        return min(0.4, max(0.08, duration))
    }
    
    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(color)
            .frame(width: 3, height: height)
            .onAppear {
                animate()
            }
    }
    
    private func animate() {
        // Add some randomness to the base duration
        let randomFactor = Double.random(in: 0.7...1.3)
        let duration = baseDuration * randomFactor
        
        withAnimation(.easeInOut(duration: duration)) {
            height = CGFloat.random(in: 3...16)
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            animate()
        }
    }
}

// Animated waveform with BPM-synced animation
struct AudioWaveform: View {
    let barCount = 4
    let color: Color
    let bpm: Int
    
    init(color: Color = .green, bpm: Int = 120) {
        self.color = color
        self.bpm = bpm
    }
    
    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(0..<barCount, id: \.self) { index in
                WaveBar(color: color, barIndex: index, bpm: bpm)
            }
        }
        .frame(height: 16)
    }
}

// Marquee text for long song titles
struct MarqueeText: View {
    let text: String
    let font: Font
    let color: Color
    
    @State private var animate = false
    @State private var textWidth: CGFloat = 0
    @State private var containerWidth: CGFloat = 0
    
    private let spacing: CGFloat = 30
    
    init(_ text: String, font: Font = .system(size: 11, weight: .medium), color: Color = .white) {
        self.text = text
        self.font = font
        self.color = color
    }
    
    private var needsScroll: Bool {
        textWidth > containerWidth && containerWidth > 0
    }
    
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                // Measure text width
                Text(text)
                    .font(font)
                    .lineLimit(1)
                    .fixedSize()
                    .background(GeometryReader { textGeo in
                        Color.clear
                            .preference(key: TextWidthKey.self, value: textGeo.size.width)
                    })
                    .hidden()
                
                // Scrolling content
                if needsScroll {
                    HStack(spacing: spacing) {
                        Text(text)
                            .font(font)
                            .foregroundColor(color)
                            .lineLimit(1)
                            .fixedSize()
                        
                        Text(text)
                            .font(font)
                            .foregroundColor(color)
                            .lineLimit(1)
                            .fixedSize()
                    }
                    .offset(x: animate ? -(textWidth + spacing) : 0)
                    .animation(
                        animate ? .linear(duration: Double(textWidth + spacing) / 30).repeatForever(autoreverses: false) : .none,
                        value: animate
                    )
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            animate = true
                        }
                    }
                } else {
                    Text(text)
                        .font(font)
                        .foregroundColor(color)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
            .onAppear {
                containerWidth = geo.size.width
            }
            .onPreferenceChange(TextWidthKey.self) { width in
                textWidth = width
            }
        }
        .onChange(of: text) { _ in
            animate = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if needsScroll {
                    animate = true
                }
            }
        }
    }
}

struct TextWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct NotchContentView: View {
    @State private var isExpanded = false
    @State private var selectedTab: NotchTab = .music
    @State private var isDragTargeted = false
    @ObservedObject private var mediaController = MediaController.shared
    @ObservedObject private var fileShelf = FileShelf.shared
    
    enum NotchTab: String, CaseIterable {
        case music = "music.note"
        case files = "folder"
        case tools = "wrench.and.screwdriver"
        case calendar = "calendar"
        case clipboard = "doc.on.clipboard"
    }
    
    // Notch dimensions - matches MacBook Pro notch
    private let collapsedWidth: CGFloat = 180
    private let collapsedHeight: CGFloat = 32
    private let expandedWidth: CGFloat = 360
    private let expandedHeight: CGFloat = 160
    
    var body: some View {
        ZStack(alignment: .top) {
            // Invisible expanded hit area for drag detection
            Color.clear
                .frame(width: expandedWidth, height: expandedHeight)
                .contentShape(Rectangle())
                .onDrop(of: [.fileURL, .url, .data], isTargeted: $isDragTargeted) { providers in
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                        isExpanded = true
                        selectedTab = .files
                    }
                    return fileShelf.handleDrop(providers)
                }
            
            // Actual notch content
            VStack {
                if isExpanded {
                    expandedView
                } else {
                    collapsedView
                }
            }
            .frame(
                width: isExpanded ? expandedWidth : collapsedWidth,
                height: isExpanded ? expandedHeight : collapsedHeight
            )
            .background(isDragTargeted ? Color.blue.opacity(0.3) : Color.black)
            .clipShape(RoundedRectangle(cornerRadius: isExpanded ? 18 : 20))
            .overlay(
                RoundedRectangle(cornerRadius: isExpanded ? 18 : 20)
                    .strokeBorder(isDragTargeted ? Color.blue : Color.clear, lineWidth: 2)
            )
        }
        .frame(width: expandedWidth, height: expandedHeight, alignment: .top)
        .onHover { hovering in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isExpanded = hovering
            }
        }
        .onTapGesture {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                isExpanded.toggle()
            }
        }
        .onChange(of: isDragTargeted) { targeted in
            if targeted {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isExpanded = true
                    selectedTab = .files
                }
            }
        }
        .onAppear {
            // Allow external expand trigger
            AppDelegate.expandNotch = {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                    isExpanded = true
                }
            }
        }
    }
    
    private var collapsedView: some View {
        HStack(spacing: 8) {
            // Album art
            ZStack {
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.white.opacity(0.15))
                
                if let artwork = mediaController.nowPlaying.artwork {
                    Image(nsImage: artwork)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                } else {
                    Image(systemName: "music.note")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            .frame(width: 20, height: 20)
            .clipShape(RoundedRectangle(cornerRadius: 4))
            
            // Song info with marquee for long text
            if !mediaController.nowPlaying.title.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    MarqueeText(
                        mediaController.nowPlaying.title,
                        font: .system(size: 11, weight: .medium),
                        color: .white
                    )
                    .frame(height: 14)
                    
                    if !mediaController.nowPlaying.artist.isEmpty {
                        Text(mediaController.nowPlaying.artist)
                            .font(.system(size: 9))
                            .foregroundColor(.white.opacity(0.5))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: 85, alignment: .leading)
                .clipped()
            } else {
                Text("mc-notch")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))
            }
            
            Spacer(minLength: 2)
            
            // Animated waveform when playing (BPM-synced)
            if mediaController.isPlaying {
                AudioWaveform(color: .green, bpm: mediaController.nowPlaying.bpm)
                    .frame(width: 18)
            }
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var expandedView: some View {
        VStack(spacing: 0) {
            tabBar
                .padding(.top, 6)
            
            Divider()
                .background(Color.white.opacity(0.15))
                .padding(.horizontal, 12)
            
            tabContent
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            
            Spacer(minLength: 0)
        }
    }
    
    private var tabBar: some View {
        HStack(spacing: 12) {
            ForEach(NotchTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        selectedTab = tab
                    }
                } label: {
                    Image(systemName: tab.rawValue)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(selectedTab == tab ? .white : .gray)
                        .frame(width: 28, height: 28)
                        .background(
                            selectedTab == tab ?
                            Color.white.opacity(0.2) : Color.clear
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
    }
    
    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .music:
            MusicView()
        case .files:
            FileShelfView()
        case .tools:
            ToolsView()
        case .calendar:
            CalendarView()
        case .clipboard:
            ClipboardView()
        }
    }
}

struct NotchShape: Shape {
    var cornerRadius: CGFloat
    
    var animatableData: CGFloat {
        get { cornerRadius }
        set { cornerRadius = newValue }
    }
    
    func path(in rect: CGRect) -> Path {
        Path(roundedRect: rect, cornerRadius: cornerRadius)
    }
}


