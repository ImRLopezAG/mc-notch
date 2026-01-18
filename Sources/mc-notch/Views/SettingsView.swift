import SwiftUI
import MCNotchCore

struct SettingsView: View {
    @AppStorage("launchAtLogin") private var launchAtLogin = false
    @AppStorage("showInMenuBar") private var showInMenuBar = true
    @AppStorage("enableAnimations") private var enableAnimations = true
    @AppStorage("expandOnHover") private var expandOnHover = true
    @AppStorage("enableClipboardHistory") private var enableClipboardHistory = true
    @AppStorage("enableMusicControls") private var enableMusicControls = true
    @AppStorage("enableFileShelf") private var enableFileShelf = true
    @AppStorage("enableCalendar") private var enableCalendar = true
    
    var body: some View {
        TabView {
            generalSettings
                .tabItem {
                    Label("General", systemImage: "gear")
                }
            
            featuresSettings
                .tabItem {
                    Label("Features", systemImage: "square.grid.2x2")
                }
            
            appearanceSettings
                .tabItem {
                    Label("Appearance", systemImage: "paintbrush")
                }
            
            aboutView
                .tabItem {
                    Label("About", systemImage: "info.circle")
                }
        }
        .frame(width: 450, height: 300)
    }
    
    private var generalSettings: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                Toggle("Show in Menu Bar", isOn: $showInMenuBar)
                Toggle("Expand on Hover", isOn: $expandOnHover)
            }
            
            Section {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0")
                        .foregroundColor(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var featuresSettings: some View {
        Form {
            Section("Modules") {
                Toggle("Music Controls", isOn: $enableMusicControls)
                Toggle("File Shelf", isOn: $enableFileShelf)
                Toggle("Clipboard History", isOn: $enableClipboardHistory)
                Toggle("Calendar", isOn: $enableCalendar)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var appearanceSettings: some View {
        Form {
            Section {
                Toggle("Enable Animations", isOn: $enableAnimations)
            }
            
            Section("Notch Size") {
                Text("Customization coming soon...")
                    .foregroundColor(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
    }
    
    private var aboutView: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.topthird.inset.filled")
                .font(.system(size: 64))
                .foregroundColor(.accentColor)
            
            Text("MC Notch")
                .font(.title)
                .fontWeight(.bold)
            
            Text("Turn your Mac's notch into a dynamic hub")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Text("Version 1.0.0")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            HStack(spacing: 16) {
                Link("GitHub", destination: URL(string: "https://github.com")!)
                Link("Website", destination: URL(string: "https://example.com")!)
            }
            .font(.caption)
        }
        .padding()
    }
}


