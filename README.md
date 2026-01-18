# MC Notch

Turn your Mac's notch into a powerful dynamic hub.

## Features

### Music & Animations
- Album art and playback controls
- Supports Apple Music and Spotify
- Beat-synced animations (coming soon)

### Smart File Management
- Drag files into your notch for temporary storage
- Share files via AirDrop with drag-and-drop

### Quick Tools & Productivity
- **Pomodoro Timer**: Focus sessions with breaks
- **Countdown & Stopwatch**: Track tasks and events
- **Counter**: Track habits and workouts
- **Clipboard Manager**: Access recent clipboard history
- **Calendar Integration**: View daily schedule and events

## Requirements

- macOS 14.0 (Sonoma) or later
- MacBook with notch (works on non-notch Macs too)

## Building from Source

```bash
# Clone the repository
git clone https://github.com/yourusername/mc-notch.git
cd mc-notch

# Build with Swift Package Manager
swift build -c release

# Run
swift run mc-notch
```

## Development

```bash
# Build for development
swift build

# Run tests
swift test

# Open in Xcode
open Package.swift
```

## Architecture

```
mc-notch/
├── Sources/
│   ├── MCNotchCore/        # Core logic (reusable)
│   │   ├── NotchManager    # Window positioning
│   │   ├── NotchWindow     # Custom NSPanel
│   │   ├── MediaController # Music playback
│   │   ├── FileShelf       # File storage
│   │   ├── ClipboardManager
│   │   ├── TimerManager
│   │   ├── CalendarManager
│   │   └── SystemMonitor
│   └── mc-notch/           # App UI
│       ├── Views/
│       ├── AppDelegate
│       └── Resources/
└── Tests/
```

## License

MIT License
