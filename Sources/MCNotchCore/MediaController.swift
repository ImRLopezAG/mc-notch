import AppKit
import Logging

public struct NowPlayingInfo: Sendable {
    public let title: String
    public let artist: String
    public let album: String
    public let artwork: NSImage?
    public let isPlaying: Bool
    public let duration: TimeInterval
    public let elapsedTime: TimeInterval
    public let playbackRate: Double
    public let bpm: Int  // Beats per minute
    
    public init(
        title: String = "",
        artist: String = "",
        album: String = "",
        artwork: NSImage? = nil,
        isPlaying: Bool = false,
        duration: TimeInterval = 0,
        elapsedTime: TimeInterval = 0,
        playbackRate: Double = 0,
        bpm: Int = 120  // Default moderate tempo
    ) {
        self.title = title
        self.artist = artist
        self.album = album
        self.artwork = artwork
        self.isPlaying = isPlaying
        self.duration = duration
        self.elapsedTime = elapsedTime
        self.playbackRate = playbackRate
        self.bpm = bpm
    }
}

@MainActor
public final class MediaController: ObservableObject {
    public static let shared = MediaController()
    
    private let logger = Logger(label: "com.mcnotch.mediacontroller")
    
    @Published public var nowPlaying: NowPlayingInfo = NowPlayingInfo()
    @Published public var isPlaying: Bool = false
    
    private var updateTimer: Timer?
    
    private init() {
        startMonitoring()
    }
    
    public func startMonitoring() {
        logger.info("Starting media monitoring")
        
        updateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateNowPlaying()
            }
        }
        
        updateNowPlaying()
    }
    
    public func stopMonitoring() {
        updateTimer?.invalidate()
        updateTimer = nil
    }
    
    private func updateNowPlaying() {
        if let info = getMusicInfo() {
            nowPlaying = info
            isPlaying = info.isPlaying
        }
    }
    
    private func getMusicInfo() -> NowPlayingInfo? {
        // First try system Now Playing (catches browsers, video players, etc.)
        if let systemNowPlaying = getSystemNowPlaying() {
            return systemNowPlaying
        }
        
        // Fall back to direct app queries
        let script = """
        tell application "System Events"
            set musicRunning to (name of processes) contains "Music"
            set spotifyRunning to (name of processes) contains "Spotify"
        end tell
        
        if musicRunning then
            tell application "Music"
                if player state is playing or player state is paused then
                    set trackName to name of current track
                    set trackArtist to artist of current track
                    set trackAlbum to album of current track
                    set trackDuration to duration of current track
                    set trackPosition to player position
                    set trackBPM to 0
                    try
                        set trackBPM to bpm of current track
                    end try
                    if player state is playing then
                        return "Music|" & trackName & "|" & trackArtist & "|" & trackAlbum & "|playing|" & trackDuration & "|" & trackPosition & "||" & trackBPM
                    else
                        return "Music|" & trackName & "|" & trackArtist & "|" & trackAlbum & "|paused|" & trackDuration & "|" & trackPosition & "||" & trackBPM
                    end if
                end if
            end tell
        else if spotifyRunning then
            tell application "Spotify"
                if player state is playing or player state is paused then
                    set trackName to name of current track
                    set trackArtist to artist of current track
                    set trackAlbum to album of current track
                    set trackDuration to duration of current track / 1000
                    set trackPosition to player position
                    set artworkURL to artwork url of current track
                    if player state is playing then
                        return "Spotify|" & trackName & "|" & trackArtist & "|" & trackAlbum & "|playing|" & trackDuration & "|" & trackPosition & "|" & artworkURL & "|0"
                    else
                        return "Spotify|" & trackName & "|" & trackArtist & "|" & trackAlbum & "|paused|" & trackDuration & "|" & trackPosition & "|" & artworkURL & "|0"
                    end if
                end if
            end tell
        end if
        
        return ""
        """
        
        guard let appleScript = NSAppleScript(source: script) else { return nil }
        
        var error: NSDictionary?
        let result = appleScript.executeAndReturnError(&error)
        
        if let error = error {
            logger.debug("AppleScript error: \(error)")
            return nil
        }
        
        guard let resultString = result.stringValue, !resultString.isEmpty else {
            return nil
        }
        
        let parts = resultString.components(separatedBy: "|")
        guard parts.count >= 7 else { return nil }
        
        let source = parts[0]
        let isPlaying = parts[4] == "playing"
        let duration = Double(parts[5]) ?? 0
        let elapsed = Double(parts[6]) ?? 0
        
        // Try to get artwork
        var artwork: NSImage? = nil
        var bpm = 120 // Default BPM
        
        if source == "Spotify" && parts.count >= 8 {
            let artworkURL = parts[7]
            if let url = URL(string: artworkURL),
               let imageData = try? Data(contentsOf: url) {
                artwork = NSImage(data: imageData)
            }
            if parts.count >= 9, let parsedBPM = Int(parts[8]), parsedBPM > 0 {
                bpm = parsedBPM
            }
        } else if source == "Music" {
            artwork = getAppleMusicArtwork()
            // BPM is at index 8 for Music (index 7 is empty for artwork URL placeholder)
            if parts.count >= 9, let parsedBPM = Int(parts[8]), parsedBPM > 0 {
                bpm = parsedBPM
            }
        }
        
        return NowPlayingInfo(
            title: parts[1],
            artist: parts[2],
            album: parts[3],
            artwork: artwork,
            isPlaying: isPlaying,
            duration: duration,
            elapsedTime: elapsed,
            playbackRate: isPlaying ? 1.0 : 0.0,
            bpm: bpm
        )
    }
    
    private func getSystemNowPlaying() -> NowPlayingInfo? {
        // Use osascript process to access MediaRemote (works on macOS 15.4+)
        let script = """
use framework "Foundation"

set MediaRemote to current application's NSBundle's bundleWithPath:"/System/Library/PrivateFrameworks/MediaRemote.framework/"
MediaRemote's load()

set MRNowPlayingRequest to current application's NSClassFromString("MRNowPlayingRequest")

try
    set infoDict to MRNowPlayingRequest's localNowPlayingItem()'s nowPlayingInfo()
    
    if infoDict is missing value then
        return ""
    end if
    
    set title to ""
    set artist to ""
    set album to ""
    set duration to "0"
    set elapsed to "0"
    set playRate to "1"
    
    try
        set titleVal to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoTitle"
        if titleVal is not missing value then
            set title to titleVal as text
        end if
    end try
    try
        set artistVal to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoArtist"
        if artistVal is not missing value then
            set artist to artistVal as text
        end if
    end try
    try
        set albumVal to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoAlbum"
        if albumVal is not missing value then
            set album to albumVal as text
        end if
    end try
    try
        set durationVal to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoDuration"
        if durationVal is not missing value then
            set duration to durationVal as text
        end if
    end try
    try
        set elapsedVal to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoElapsedTime"
        if elapsedVal is not missing value then
            set elapsed to elapsedVal as text
        end if
    end try
    try
        set playRateVal to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoPlaybackRate"
        if playRateVal is not missing value then
            set playRate to playRateVal as text
        end if
    end try
    
    if title is "" then
        return ""
    end if
    
    return "SystemNP|" & title & "|" & artist & "|" & album & "|" & duration & "|" & elapsed & "|" & playRate
on error
    return ""
end try
"""
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let resultString = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            
            if resultString.isEmpty || !resultString.hasPrefix("SystemNP|") { 
                return nil 
            }
            
            let parts = resultString.components(separatedBy: "|")
            guard parts.count >= 7 else { return nil }
            
            let title = parts[1]
            if title.isEmpty { return nil }
            
            let playbackRate = Double(parts[6]) ?? 1
            
            // Get artwork separately
            let artwork = getSystemArtwork()
            
            return NowPlayingInfo(
                title: title,
                artist: parts[2],
                album: parts[3],
                artwork: artwork,
                isPlaying: playbackRate > 0,
                duration: Double(parts[4]) ?? 0,
                elapsedTime: Double(parts[5]) ?? 0,
                playbackRate: playbackRate,
                bpm: 100
            )
        } catch {
            return nil
        }
    }
    
    private func getSystemArtwork() -> NSImage? {
        // Get artwork data from MediaRemote
        let script = """
use framework "Foundation"
use framework "AppKit"

set MediaRemote to current application's NSBundle's bundleWithPath:"/System/Library/PrivateFrameworks/MediaRemote.framework/"
MediaRemote's load()

set MRNowPlayingRequest to current application's NSClassFromString("MRNowPlayingRequest")

try
    set infoDict to MRNowPlayingRequest's localNowPlayingItem()'s nowPlayingInfo()
    if infoDict is missing value then
        return ""
    end if
    
    set artworkData to infoDict's valueForKey:"kMRMediaRemoteNowPlayingInfoArtworkData"
    if artworkData is missing value then
        return ""
    end if
    
    -- Save artwork to temp file
    set tempPath to "/tmp/mc-notch-artwork.png"
    artworkData's writeToFile:tempPath atomically:true
    return tempPath
on error
    return ""
end try
"""
        
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-e", script]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            let path = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            
            if !path.isEmpty && path.hasPrefix("/tmp/") {
                return NSImage(contentsOfFile: path)
            }
        } catch {
            // Ignore errors
        }
        return nil
    }
    
    private func getAppleMusicArtwork() -> NSImage? {
        let script = """
        tell application "Music"
            try
                set artworkData to raw data of artwork 1 of current track
                return artworkData
            end try
        end tell
        return ""
        """
        
        guard let appleScript = NSAppleScript(source: script) else { return nil }
        var error: NSDictionary?
        let result = appleScript.executeAndReturnError(&error)
        
        if error != nil { return nil }
        
        let data = result.data
        if !data.isEmpty {
            return NSImage(data: data)
        }
        
        return nil
    }
    
    public func playPause() {
        let script = """
        tell application "System Events"
            set musicRunning to (name of processes) contains "Music"
            set spotifyRunning to (name of processes) contains "Spotify"
        end tell
        
        if spotifyRunning then
            tell application "Spotify" to playpause
        else if musicRunning then
            tell application "Music" to playpause
        end if
        """
        
        runAppleScript(script)
    }
    
    public func nextTrack() {
        let script = """
        tell application "System Events"
            set musicRunning to (name of processes) contains "Music"
            set spotifyRunning to (name of processes) contains "Spotify"
        end tell
        
        if spotifyRunning then
            tell application "Spotify" to next track
        else if musicRunning then
            tell application "Music" to next track
        end if
        """
        
        runAppleScript(script)
    }
    
    public func previousTrack() {
        let script = """
        tell application "System Events"
            set musicRunning to (name of processes) contains "Music"
            set spotifyRunning to (name of processes) contains "Spotify"
        end tell
        
        if spotifyRunning then
            tell application "Spotify" to previous track
        else if musicRunning then
            tell application "Music" to previous track
        end if
        """
        
        runAppleScript(script)
    }
    
    private func runAppleScript(_ script: String) {
        guard let appleScript = NSAppleScript(source: script) else { return }
        var error: NSDictionary?
        appleScript.executeAndReturnError(&error)
        
        if let error = error {
            logger.error("AppleScript error: \(error)")
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            self.updateNowPlaying()
        }
    }
}
