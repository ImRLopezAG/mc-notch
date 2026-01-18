import SwiftUI
import MCNotchCore

struct MusicView: View {
    @ObservedObject private var mediaController = MediaController.shared
    
    var body: some View {
        HStack(spacing: 16) {
            albumArtwork
            
            VStack(alignment: .leading, spacing: 4) {
                Text(mediaController.nowPlaying.title.isEmpty ? "Not Playing" : mediaController.nowPlaying.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text(mediaController.nowPlaying.artist.isEmpty ? "—" : mediaController.nowPlaying.artist)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                
                if mediaController.nowPlaying.duration > 0 {
                    progressBar
                }
            }
            
            Spacer()
            
            controls
        }
    }
    
    private var albumArtwork: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.1))
            
            if let artwork = mediaController.nowPlaying.artwork {
                Image(nsImage: artwork)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 24))
                    .foregroundColor(.gray)
            }
        }
        .frame(width: 60, height: 60)
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }
    
    private var progressBar: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white.opacity(0.2))
                    .frame(height: 4)
                
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.white)
                    .frame(width: progressWidth(in: geometry.size.width), height: 4)
            }
        }
        .frame(height: 4)
    }
    
    private func progressWidth(in totalWidth: CGFloat) -> CGFloat {
        guard mediaController.nowPlaying.duration > 0 else { return 0 }
        let progress = mediaController.nowPlaying.elapsedTime / mediaController.nowPlaying.duration
        return totalWidth * CGFloat(min(1, max(0, progress)))
    }
    
    private var controls: some View {
        HStack(spacing: 12) {
            Button {
                mediaController.previousTrack()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.white)
            }
            .buttonStyle(.plain)
            
            Button {
                mediaController.playPause()
            } label: {
                Image(systemName: mediaController.isPlaying ? "pause.fill" : "play.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(Color.white.opacity(0.2))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            
            Button {
                mediaController.nextTrack()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.white)
            }
            .buttonStyle(.plain)
        }
    }
}


