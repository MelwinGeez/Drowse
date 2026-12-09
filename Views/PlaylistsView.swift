//  PlaylistsView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct PlaylistsView: View {
    @ObservedObject var store: DrowseStore

    @State private var showingCreatePlaylist = false

    private var hasAnyPlaylists: Bool {
        store.hasWatchLaterPlaylist
            || !store.playlists.isEmpty
            || !store.likedVideos.isEmpty
    }

    // MARK: - Liked videos detail

    private struct LikedVideosDetailView: View {
        @ObservedObject var store: DrowseStore

        var body: some View {
            List {
                ForEach(store.likedVideos) { video in
                    HStack(spacing: 12) {
                        Button {
                            store.openVideo(video)
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(video.title)
                                    .foregroundStyle(CozyTheme.textPrimary)
                                    .lineLimit(2)

                                Text(video.channel)
                                    .font(.caption)
                                    .foregroundStyle(CozyTheme.textSecondary)
                            }
                        }
                        .buttonStyle(.plain)

                        Spacer()

                        Button {
                            store.toggleLike(video)
                        } label: {
                            Image(systemName: "hand.thumbsup.fill")
                                .foregroundStyle(CozyTheme.warmAccent)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Remove from Liked videos")
                    }
                    .listRowBackground(CozyTheme.surface)
                }
            }
            .scrollContentBackground(.hidden)
            .background(CozyTheme.background)
            .navigationTitle("Liked videos")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 23) {
                    header

                    if !hasAnyPlaylists {
                        emptyPlaylists
                    } else {
                        playlistList
                        createPlaylistButton
                    }
                }
                .padding(18)
                .padding(.bottom, 110)
            }
            .background {
                ZStack {
                    CozyTheme.backgroundGradient
                    CozyTheme.ambientGlow
                }
                .ignoresSafeArea()
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingCreatePlaylist) {
                CreatePlaylistSheet { name in
                    store.createPlaylist(name: name)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Playlists")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Your favourite moments, all in one place.")
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
        }
    }

    private var playlistList: some View {
        VStack(spacing: 12) {
            if !store.likedVideos.isEmpty {
                NavigationLink {
                    LikedVideosDetailView(store: store)
                } label: {
                    playlistRow(
                        title: "Liked videos",
                        subtitle: "\(store.likedVideos.count) videos",
                        symbol: "hand.thumbsup.fill"
                    )
                }
                .buttonStyle(.plain)
            }
            if store.hasWatchLaterPlaylist {
                NavigationLink {
                    WatchLaterDetailView(store: store)
                } label: {
                    playlistRow(
                        title: "Watch Later",
                        subtitle: "\(store.savedVideoIDs.count) videos",
                        symbol: "clock.fill"
                    )
                }
                .buttonStyle(.plain)
            }

            ForEach(store.playlists) { playlist in
                NavigationLink {
                    CustomPlaylistDetailView(
                        playlist: playlist,
                        store: store
                    )
                } label: {
                    playlistRow(
                        title: playlist.name,
                        subtitle: "\(playlist.videoIDs.count) videos",
                        symbol: "rectangle.stack.fill"
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    Button(role: .destructive) {
                        store.deletePlaylist(playlist)
                    } label: {
                        Label("Delete playlist", systemImage: "trash")
                    }
                }
            }
        }
    }

    private func playlistRow(
        title: String,
        subtitle: String,
        symbol: String
    ) -> some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 13)
                .fill(CozyTheme.elevatedSurface)
                .frame(width: 58, height: 58)
                .overlay {
                    Image(systemName: symbol)
                        .font(.system(size: 22))
                        .foregroundStyle(CozyTheme.warmAccent)
                }

            VStack(alignment: .leading, spacing: 5) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(CozyTheme.textSecondary)
        }
        .padding(13)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var emptyPlaylists: some View {
        VStack(spacing: 17) {
            Spacer(minLength: 45)

            BreathingPlusButton {
                showingCreatePlaylist = true
            }

            Text("Give your videos a place to live.")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(CozyTheme.textPrimary)
                .multilineTextAlignment(.center)

            Text("Create your first playlist and keep your favourite moments close.")
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 22)

            Spacer(minLength: 45)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 390)
    }

    private var createPlaylistButton: some View {
        Button {
            showingCreatePlaylist = true
        } label: {
            Label("Create playlist", systemImage: "plus.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(CozyTheme.warmAccent)
                .frame(maxWidth: .infinity)
                .padding(15)
                .background(CozyTheme.surface)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Breathing plus button

private struct BreathingPlusButton: View {
    let action: () -> Void

    @State private var isBreathing = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(CozyTheme.warmAccent.opacity(0.22))
                    .frame(width: 132, height: 132)
                    .blur(radius: 20)
                    .scaleEffect(isBreathing ? 1.28 : 0.82)
                    .opacity(isBreathing ? 1.0 : 0.48)

                Circle()
                    .fill(CozyTheme.warmAccent.opacity(0.18))
                    .frame(width: 91, height: 91)

                Circle()
                    .strokeBorder(
                        CozyTheme.warmAccent.opacity(0.65),
                        lineWidth: 1.5
                    )
                    .background {
                        Circle()
                            .fill(CozyTheme.surface.opacity(0.9))
                    }
                    .frame(width: 76, height: 76)

                Image(systemName: "plus")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(CozyTheme.warmAccent)
            }
            .frame(width: 140, height: 140)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Create your first playlist")
        .onAppear {
            withAnimation(
                .easeInOut(duration: 1.7)
                    .repeatForever(autoreverses: true)
            ) {
                isBreathing = true
            }
        }
    }
}

// MARK: - Create playlist sheet

private struct CreatePlaylistSheet: View {
    let onCreate: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var playlistName = ""

    private var canCreate: Bool {
        !playlistName.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 19) {
                Text("A little place of your own.")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                TextField("Playlist name", text: $playlistName)
                    .padding(14)
                    .background(CozyTheme.elevatedSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .foregroundStyle(CozyTheme.textPrimary)

                Button {
                    onCreate(playlistName)
                    dismiss()
                } label: {
                    Text("Create playlist")
                        .font(.headline)
                        .foregroundStyle(CozyTheme.background)
                        .frame(maxWidth: .infinity)
                        .padding(14)
                        .background(CozyTheme.warmAccent)
                        .clipShape(Capsule())
                }
                .disabled(!canCreate)
                .opacity(canCreate ? 1 : 0.5)

                Spacer()
            }
            .padding(22)
            .background(CozyTheme.background)
            .navigationTitle("New playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(CozyTheme.warmAccent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Watch Later detail

private struct WatchLaterDetailView: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        List {
            ForEach(store.savedVideos) { video in
                playlistVideoRow(video) {
                    store.toggleWatchLater(video)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(CozyTheme.background)
        .navigationTitle("Watch Later")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func playlistVideoRow(
        _ video: SleepVideo,
        remove: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            Button {
                store.openVideo(video)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(video.title)
                        .foregroundStyle(CozyTheme.textPrimary)
                        .lineLimit(2)

                    Text(video.channel)
                        .font(.caption)
                        .foregroundStyle(CozyTheme.textSecondary)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Button(action: remove) {
                Image(systemName: "clock.badge.xmark")
                    .foregroundStyle(CozyTheme.warmAccent)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove from Watch Later")
        }
        .listRowBackground(CozyTheme.surface)
    }
}

// MARK: - Custom playlist detail

private struct CustomPlaylistDetailView: View {
    let playlist: DrowsePlaylist
    @ObservedObject var store: DrowseStore

    private var currentPlaylist: DrowsePlaylist {
        store.playlists.first { $0.id == playlist.id } ?? playlist
    }

    var body: some View {
        List {
            ForEach(store.videos(in: currentPlaylist)) { video in
                HStack {
                    Button {
                        store.openVideo(video)
                    } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(video.title)
                                .foregroundStyle(CozyTheme.textPrimary)
                                .lineLimit(2)

                            Text(video.channel)
                                .font(.caption)
                                .foregroundStyle(CozyTheme.textSecondary)
                        }
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Button {
                        store.removeFromPlaylist(
                            video,
                            playlistID: playlist.id
                        )
                    } label: {
                        Image(systemName: "minus.circle")
                            .foregroundStyle(CozyTheme.warmAccent)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remove from playlist")
                }
                .listRowBackground(CozyTheme.surface)
            }
        }
        .scrollContentBackground(.hidden)
        .background(CozyTheme.background)
        .navigationTitle(playlist.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
