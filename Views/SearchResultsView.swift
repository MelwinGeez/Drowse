//  SearchResultsView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-12.
import SwiftUI

struct SearchResultsView: View {
    @ObservedObject var store: DrowseStore

    let query: String
    let results: [SleepVideo]
    let onBack: () -> Void
    let onSelectTab: (AppTab) -> Void

    var body: some View {
        ZStack {
            CozyTheme.background
                .ignoresSafeArea()

            DrowseAmbientBackground()
                .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                if results.isEmpty {
                    emptyResults
                } else {
                    resultsFeed
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 13) {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to search")

            VStack(alignment: .leading, spacing: 4) {
                Text("Search results")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Text(query)
                    .font(.system(size: 12))
                    .foregroundStyle(CozyTheme.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            Text("\(results.count)")
                .font(.system(size: 12, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(CozyTheme.textSecondary)
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 14)
    }

    // MARK: - Results feed

    private var resultsFeed: some View {
        ScrollView {
            LazyVStack(spacing: 19) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("SEARCH")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(CozyTheme.warmAccent)

                    Text(query)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .lineLimit(2)

                    Text("Videos matching your search")
                        .font(.system(size: 12))
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 2)

                ForEach(results) { video in
                    SearchResultVideoCard(
                        video: video,
                        store: store,
                        onSelectTab: onSelectTab
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 5)
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Empty results

    private var emptyResults: some View {
        VStack(spacing: 13) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 42))
                .foregroundStyle(CozyTheme.warmAccent)

            Text("No results found")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Try searching for something else.")
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Search result video card

private struct SearchResultVideoCard: View {
    let video: SleepVideo

    @ObservedObject var store: DrowseStore

    let onSelectTab: (AppTab) -> Void

    private let thumbnailCornerRadius: CGFloat = 15

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                store.openVideo(video)
            } label: {
                thumbnailPreview
            }
            .buttonStyle(.plain)

            HStack(alignment: .center, spacing: 11) {
                channelAvatar
                    .frame(width: 36, height: 36)

                VStack(alignment: .leading, spacing: 4) {
                    Text(video.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(video.channel)
                        .font(.system(size: 12))
                        .foregroundStyle(CozyTheme.textSecondary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                videoOptions
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contextMenu {
            playlistContextMenu
        }
    }

    // MARK: - Thumbnail

    private var thumbnailPreview: some View {
        GeometryReader { geometry in
            thumbnail
                .frame(
                    width: geometry.size.width,
                    height: geometry.size.height
                )
                .clipped()
        }
        .aspectRatio(16.0 / 9.0, contentMode: .fit)
        .clipShape(
            RoundedRectangle(cornerRadius: thumbnailCornerRadius)
        )
        .overlay(alignment: .bottomTrailing) {
            if let duration = video.durationText {
                Text(duration)
                    .font(.system(size: 11, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(
                        Color.black.opacity(0.55),
                        in: RoundedRectangle(cornerRadius: 4)
                    )
                    .padding(9)
            }
        }
        .contentShape(
            RoundedRectangle(cornerRadius: thumbnailCornerRadius)
        )
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let url = video.thumbnailURL {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()

                case .failure:
                    thumbnailPlaceholder

                case .empty:
                    thumbnailPlaceholder
                        .overlay {
                            ProgressView()
                                .tint(CozyTheme.warmAccent)
                        }

                @unknown default:
                    thumbnailPlaceholder
                }
            }
        } else {
            thumbnailPlaceholder
        }
    }

    private var thumbnailPlaceholder: some View {
        Rectangle()
            .fill(CozyTheme.elevatedSurface)
            .overlay {
                Image(systemName: "moon.stars")
                    .font(.system(size: 35))
                    .foregroundStyle(CozyTheme.warmAccent)
            }
    }

    // MARK: - Channel avatar

    private var channelAvatar: some View {
        AsyncImage(url: video.channelThumbnailURL) { image in
            image
                .resizable()
                .scaledToFill()
        } placeholder: {
            Circle()
                .fill(CozyTheme.elevatedSurface)
                .overlay {
                    Text(
                        String(video.channel.prefix(1)).uppercased()
                    )
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                }
        }
        .frame(width: 36, height: 36)
        .clipShape(Circle())
        .overlay {
            Circle()
                .strokeBorder(
                    Color.white.opacity(0.13),
                    lineWidth: 0.8
                )
        }
    }

    // MARK: - Video options

    private var videoOptions: some View {
        Menu {
            Button {
                store.toggleWatchLater(video)
            } label: {
                Label(
                    store.isInWatchLater(video)
                        ? "Remove from Watch Later"
                        : "Watch Later",
                    systemImage: store.isInWatchLater(video)
                        ? "clock.badge.xmark"
                        : "clock"
                )
            }

            Divider()

            if store.playlists.isEmpty {
                Button {
                    onSelectTab(.playlists)
                } label: {
                    Label(
                        "Create a playlist",
                        systemImage: "plus.rectangle.on.rectangle"
                    )
                }
            } else {
                ForEach(store.playlists) { playlist in
                    Button {
                        store.addToPlaylist(
                            video,
                            playlistID: playlist.id
                        )
                    } label: {
                        Label(
                            playlist.name,
                            systemImage: "rectangle.stack"
                        )
                    }
                }
            }
        } label: {
            Image(systemName: "ellipsis.vertical")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(CozyTheme.textSecondary)
                .frame(width: 36, height: 42, alignment: .trailing)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Video options")
    }

    @ViewBuilder
    private var playlistContextMenu: some View {
        if store.playlists.isEmpty {
            Button {
                onSelectTab(.playlists)
            } label: {
                Label(
                    "Create your first playlist",
                    systemImage: "plus.circle"
                )
            }
        } else {
            ForEach(store.playlists) { playlist in
                Button {
                    store.addToPlaylist(
                        video,
                        playlistID: playlist.id
                    )
                } label: {
                    Label(
                        playlist.name,
                        systemImage: "rectangle.stack"
                    )
                }
            }
        }
    }
}
