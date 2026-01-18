import SwiftUI
import MCNotchCore

struct ClipboardView: View {
    @ObservedObject private var clipboardManager = ClipboardManager.shared
    @State private var searchText = ""
    
    private var filteredItems: [ClipboardItem] {
        if searchText.isEmpty {
            return Array(clipboardManager.history.prefix(10))
        }
        return clipboardManager.history.filter {
            $0.content.localizedCaseInsensitiveContains(searchText)
        }.prefix(10).map { $0 }
    }
    
    var body: some View {
        VStack(spacing: 8) {
            searchBar
            
            if clipboardManager.history.isEmpty {
                emptyView
            } else {
                clipboardList
            }
        }
    }
    
    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
                .font(.system(size: 12))
            
            TextField("Search clipboard...", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundColor(.white)
            
            if !searchText.isEmpty {
                Button {
                    searchText = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.gray)
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
    
    private var emptyView: some View {
        VStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 24))
                .foregroundColor(.gray)
            
            Text("Clipboard history is empty")
                .font(.system(size: 12))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var clipboardList: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 4) {
                ForEach(filteredItems) { item in
                    ClipboardItemRow(item: item)
                        .onTapGesture {
                            clipboardManager.copyToClipboard(item)
                        }
                        .contextMenu {
                            Button("Copy") {
                                clipboardManager.copyToClipboard(item)
                            }
                            Button("Remove", role: .destructive) {
                                clipboardManager.removeItem(item)
                            }
                        }
                }
            }
        }
    }
}

struct ClipboardItemRow: View {
    let item: ClipboardItem
    
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: iconName)
                .font(.system(size: 12))
                .foregroundColor(iconColor)
                .frame(width: 20)
            
            Text(item.content)
                .font(.system(size: 11))
                .foregroundColor(.white)
                .lineLimit(2)
            
            Spacer()
            
            Text(timeAgo)
                .font(.system(size: 9))
                .foregroundColor(.gray)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 6))
    }
    
    private var iconName: String {
        switch item.type {
        case .text:
            return "doc.text"
        case .url:
            return "link"
        case .image:
            return "photo"
        }
    }
    
    private var iconColor: Color {
        switch item.type {
        case .text:
            return .white
        case .url:
            return .blue
        case .image:
            return .green
        }
    }
    
    private var timeAgo: String {
        let interval = Date().timeIntervalSince(item.timestamp)
        
        if interval < 60 {
            return "now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours)h"
        } else {
            let days = Int(interval / 86400)
            return "\(days)d"
        }
    }
}


