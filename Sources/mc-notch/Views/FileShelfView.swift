import SwiftUI
import MCNotchCore
import UniformTypeIdentifiers
import AppKit

struct FileShelfView: View {
    @ObservedObject private var fileShelf = FileShelf.shared
    @State private var isDropTargeted = false
    
    var body: some View {
        VStack(spacing: 8) {
            if fileShelf.items.isEmpty {
                dropZone
            } else {
                fileGrid
            }
            
            if !fileShelf.items.isEmpty {
                actionButtons
            }
        }
    }
    
    private var dropZone: some View {
        VStack(spacing: 6) {
            Image(systemName: "plus.rectangle.on.folder")
                .font(.system(size: 28))
                .foregroundColor(isDropTargeted ? .white : .gray)
            
            Text("Drop files or click to add")
                .font(.system(size: 11))
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(
                    isDropTargeted ? Color.blue : Color.gray.opacity(0.3),
                    style: StrokeStyle(lineWidth: 1.5, dash: [6])
                )
        )
        .background(isDropTargeted ? Color.blue.opacity(0.1) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .contentShape(Rectangle())
        .onTapGesture {
            openFilePicker()
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            fileShelf.handleDrop(providers)
        }
    }
    
    private func openFilePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.begin { response in
            if response == .OK {
                for url in panel.urls {
                    fileShelf.addFile(url)
                }
            }
        }
    }
    
    private var fileGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(fileShelf.items) { item in
                    FileItemView(item: item)
                        .contextMenu {
                            Button("Open") {
                                fileShelf.openFile(item)
                            }
                            Button("Reveal in Finder") {
                                fileShelf.revealInFinder(item)
                            }
                            Button("AirDrop") {
                                fileShelf.shareViaAirDrop([item])
                            }
                            Divider()
                            Button("Remove", role: .destructive) {
                                fileShelf.removeFile(item)
                            }
                        }
                }
                
                addMoreButton
            }
            .padding(.horizontal, 4)
        }
        .onDrop(of: [.fileURL], isTargeted: $isDropTargeted) { providers in
            fileShelf.handleDrop(providers)
        }
    }
    
    private var addMoreButton: some View {
        VStack {
            Image(systemName: "plus")
                .font(.system(size: 20))
                .foregroundColor(.gray)
        }
        .frame(width: 50, height: 50)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.gray.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4]))
        )
    }
    
    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                fileShelf.shareViaAirDrop(fileShelf.items)
            } label: {
                Label("AirDrop All", systemImage: "airplayaudio")
                    .font(.system(size: 11))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.white.opacity(0.1))
            .clipShape(Capsule())
            
            Button {
                fileShelf.clearShelf()
            } label: {
                Label("Clear", systemImage: "trash")
                    .font(.system(size: 11))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color.red.opacity(0.2))
            .clipShape(Capsule())
        }
        .foregroundColor(.white)
    }
}

struct FileItemView: View {
    let item: ShelfItem
    
    var body: some View {
        VStack(spacing: 4) {
            Image(nsImage: item.icon)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 40, height: 40)
            
            Text(item.name)
                .font(.system(size: 9))
                .foregroundColor(.white)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .frame(width: 50)
        }
        .padding(6)
        .background(Color.white.opacity(0.1))
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .draggable(item.url)
    }
}


