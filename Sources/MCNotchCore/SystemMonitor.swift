import Foundation
import Logging
import Network

public struct NetworkSpeed: Sendable {
    public let download: Double
    public let upload: Double
    
    public var formattedDownload: String {
        formatSpeed(download)
    }
    
    public var formattedUpload: String {
        formatSpeed(upload)
    }
    
    private func formatSpeed(_ bytesPerSecond: Double) -> String {
        if bytesPerSecond < 1024 {
            return String(format: "%.0f B/s", bytesPerSecond)
        } else if bytesPerSecond < 1024 * 1024 {
            return String(format: "%.1f KB/s", bytesPerSecond / 1024)
        } else {
            return String(format: "%.1f MB/s", bytesPerSecond / (1024 * 1024))
        }
    }
}

@MainActor
public final class SystemMonitor: ObservableObject {
    public static let shared = SystemMonitor()
    
    private let logger = Logger(label: "com.mcnotch.system")
    
    @Published public var networkSpeed: NetworkSpeed = NetworkSpeed(download: 0, upload: 0)
    @Published public var wifiSignalStrength: Int = 0
    @Published public var isConnected: Bool = false
    @Published public var currentDate: Date = Date()
    
    private var networkMonitor: NWPathMonitor?
    private var updateTimer: Timer?
    private var lastBytesReceived: UInt64 = 0
    private var lastBytesSent: UInt64 = 0
    private var lastUpdateTime: Date = Date()
    
    private init() {
        logger.info("SystemMonitor initialized")
    }
    
    public func startMonitoring() {
        startNetworkMonitor()
        startUpdateTimer()
        logger.info("System monitoring started")
    }
    
    public func stopMonitoring() {
        networkMonitor?.cancel()
        networkMonitor = nil
        updateTimer?.invalidate()
        updateTimer = nil
        logger.info("System monitoring stopped")
    }
    
    private func startNetworkMonitor() {
        networkMonitor = NWPathMonitor()
        networkMonitor?.pathUpdateHandler = { [weak self] path in
            Task { @MainActor in
                self?.isConnected = path.status == .satisfied
            }
        }
        networkMonitor?.start(queue: DispatchQueue.global(qos: .background))
    }
    
    private func startUpdateTimer() {
        updateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateMetrics()
            }
        }
    }
    
    private func updateMetrics() {
        currentDate = Date()
        updateNetworkSpeed()
        updateWifiSignal()
    }
    
    private func updateNetworkSpeed() {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let firstAddr = ifaddr else { return }
        defer { freeifaddrs(ifaddr) }
        
        var bytesReceived: UInt64 = 0
        var bytesSent: UInt64 = 0
        
        var ptr = firstAddr
        while true {
            let interface = ptr.pointee
            let name = String(cString: interface.ifa_name)
            
            if name == "en0" || name == "en1" {
                if let data = interface.ifa_data {
                    let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                    bytesReceived += UInt64(networkData.ifi_ibytes)
                    bytesSent += UInt64(networkData.ifi_obytes)
                }
            }
            
            if let next = interface.ifa_next {
                ptr = next
            } else {
                break
            }
        }
        
        let now = Date()
        let interval = now.timeIntervalSince(lastUpdateTime)
        
        if interval > 0 && lastBytesReceived > 0 {
            let downloadSpeed = Double(bytesReceived - lastBytesReceived) / interval
            let uploadSpeed = Double(bytesSent - lastBytesSent) / interval
            
            networkSpeed = NetworkSpeed(
                download: max(0, downloadSpeed),
                upload: max(0, uploadSpeed)
            )
        }
        
        lastBytesReceived = bytesReceived
        lastBytesSent = bytesSent
        lastUpdateTime = now
    }
    
    private func updateWifiSignal() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/System/Library/PrivateFrameworks/Apple80211.framework/Versions/Current/Resources/airport")
        process.arguments = ["-I"]
        
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        
        do {
            try process.run()
            process.waitUntilExit()
            
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            if let output = String(data: data, encoding: .utf8) {
                if let range = output.range(of: "agrCtlRSSI: ") {
                    let start = range.upperBound
                    let end = output[start...].firstIndex(of: "\n") ?? output.endIndex
                    if let rssi = Int(output[start..<end].trimmingCharacters(in: .whitespaces)) {
                        wifiSignalStrength = min(100, max(0, 2 * (rssi + 100)))
                    }
                }
            }
        } catch {
            logger.debug("Could not get WiFi signal: \(error.localizedDescription)")
        }
    }
    
    public var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, MMM d"
        return formatter.string(from: currentDate)
    }
    
    public var formattedTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: currentDate)
    }
}
