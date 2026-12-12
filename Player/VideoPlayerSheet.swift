//  VideoPlayerSheet.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct VideoPlayerSheet: View {
    let video: SleepVideo
    
    @ObservedObject var store: DrowseStore
    
    @State private var showingSettings = false
    @State private var showingReportAlert = false
    @State private var isDescriptionExpanded = false
    
    private var descriptionText: String {
        video.description.isEmpty
            ? "No description available."
            : video.description
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 19) {
                    playerSection

                    playerDetailsPanel

                    channelSection
                    
                    descriptionSection
                    
                    NotesView(video: video)
                }
                .padding(.bottom, 35)
            }
            .scrollDismissesKeyboard(.interactively)
            .background {
                ZStack {
                    CozyTheme.background

                    LinearGradient(
                        stops: [
                            .init(
                                color: Color(red: 0.16, green: 0.115, blue: 0.09),
                                location: 0
                            ),
                            .init(
                                color: CozyTheme.background,
                                location: 0.42
                            ),
                            .init(
                                color: Color(red: 0.105, green: 0.085, blue: 0.075),
                                location: 1
                            )
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )

                    RadialGradient(
                        colors: [
                            CozyTheme.warmAccent.opacity(0.10),
                            .clear
                        ],
                        center: UnitPoint(x: 0.82, y: 0.28),
                        startRadius: 10,
                        endRadius: 420
                    )
                }
                .ignoresSafeArea()
            }
            .safeAreaInset(edge: .bottom, spacing: 0) {
                BottomNavigationBar(
                    selectedTab: store.selectedTab,
                    onSelect: { tab in
                        store.selectedTab = tab
                        store.collapsePlayer()
                    }
                )
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingSettings) {
            VideoSettingsSheet(store: store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .alert("Report video", isPresented: $showingReportAlert) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Video reporting is not connected yet. You can report content directly through YouTube.")
        }
    }
    
    // MARK: - Player

    private var playerSection: some View {
        VStack(spacing: 10) {
            // Compact control row above the video.
            HStack {
                Button {
                    store.collapsePlayer()
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(CozyTheme.surface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Minimize player")

                Spacer()

                Text("NOW PLAYING")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(CozyTheme.warmAccent)

                Spacer()

                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(width: 40, height: 40)
                        .background(CozyTheme.surface)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Sleep settings")
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 5)
            .background {
                LinearGradient(
                    colors: [
                        Color(red: 0.20, green: 0.145, blue: 0.115)
                            .opacity(0.48),
                        CozyTheme.background.opacity(0.08)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }

            // Keep the video at a natural 16:9 ratio.
            YouTubePlayer(
                controller: store.youtubePlayerController,
                videoID: video.youtubeID,
                isPlaying: Binding(
                    get: { store.isPlaying },
                    set: { store.setPlaying($0) }
                )
            )
            .frame(maxWidth: .infinity)
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 17))
        }
        .padding(.top, 8)
    }
    
    // MARK: - Player details panel

    private var playerDetailsPanel: some View {
        VStack(alignment: .leading, spacing: 17) {
            videoInformation

            Rectangle()
                .fill(Color.white.opacity(0.075))
                .frame(height: 1)
                .padding(.horizontal, 18)

            actionButtons
        }
        .padding(.vertical, 18)
        .background {
            LinearGradient(
                stops: [
                    .init(
                        color: Color(red: 0.19, green: 0.13, blue: 0.10),
                        location: 0
                    ),
                    .init(
                        color: Color(red: 0.15, green: 0.105, blue: 0.085),
                        location: 0.55
                    ),
                    .init(
                        color: Color(red: 0.12, green: 0.09, blue: 0.075),
                        location: 1
                    )
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
        .overlay(alignment: .top) {
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [
                            CozyTheme.warmAccent.opacity(0.24),
                            CozyTheme.warmAccent.opacity(0.04),
                            .clear
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 1)
        }
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.black.opacity(0.22))
                .frame(height: 1)
        }
    }
    
    // MARK: - Video information
    
    private var videoInformation: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(video.title)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(CozyTheme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            
            HStack(spacing: 7) {
                Text(video.channel)
                
                Text("•")
                
                Text(video.category.rawValue)
            }
            .font(.subheadline)
            .foregroundStyle(CozyTheme.textSecondary)
        }
        .padding(.horizontal, 18)
    }
    
    // MARK: - Actions
    
    private var actionButtons: some View {
        HStack(spacing: 0) {
            actionButton(
                symbol: store.isLiked(video) ? "hand.thumbsup.fill" : "hand.thumbsup",
                title: "Like",
                selected: store.isLiked(video)
            ) {
                store.toggleLike(video)
            }
            
            actionButton(
                symbol: store.isDisliked(video) ? "hand.thumbsdown.fill" : "hand.thumbsdown",
                title: "Dislike",
                selected: store.isDisliked(video)
            ) {
                store.toggleDislike(video)
            }
            
            actionButton(
                symbol: store.isInWatchLater(video) ? "clock.fill" : "clock",
                title: "Watch Later",
                selected: store.isInWatchLater(video)
            ) {
                store.toggleWatchLater(video)
            }
            
            
            if let shareURL = URL(
                string: "https://www.youtube.com/watch?v=\(video.youtubeID)"
            ) {
                ShareLink(item: shareURL) {
                    actionLabel(
                        symbol: "square.and.arrow.up",
                        title: "Share",
                        selected: false
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 9)
    }
    
    private func actionButton(
        symbol: String,
        title: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            actionLabel(
                symbol: symbol,
                title: title,
                selected: selected
            )
        }
        .buttonStyle(.plain)
    }
    
    private func actionLabel(
        symbol: String,
        title: String,
        selected: Bool
    ) -> some View {
        VStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 18))
            
            Text(title)
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundStyle(
            selected ? CozyTheme.warmAccent : CozyTheme.textSecondary
        )
        .frame(maxWidth: .infinity)
        .contentShape(Rectangle())
    }
    
    // MARK: - Channel
    
    private var channelSection: some View {
        HStack(spacing: 12) {
            AsyncImage(url: video.channelThumbnailURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                Circle()
                    .fill(CozyTheme.elevatedSurface)
                    .overlay {
                        Text(String(video.channel.prefix(1)).uppercased())
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(CozyTheme.textPrimary)
                    }
            }
            .frame(width: 42, height: 42)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .strokeBorder(
                        Color.white.opacity(0.13),
                        lineWidth: 0.8
                    )
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(video.channel)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                
                Text("YouTube channel")
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            
            Spacer()
            
            Button {
                store.toggleFollow(channel: video.channel)
            } label: {
                Text(
                    store.isFollowing(channel: video.channel)
                    ? "Following"
                    : "Follow"
                )
                .font(.caption.weight(.semibold))
                .foregroundStyle(
                    store.isFollowing(channel: video.channel)
                    ? CozyTheme.textPrimary
                    : CozyTheme.background
                )
                .padding(.horizontal, 16)
                .padding(.vertical, 9)
                .background(
                    store.isFollowing(channel: video.channel)
                    ? CozyTheme.elevatedSurface
                    : CozyTheme.warmAccent
                )
                .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(15)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .padding(.horizontal, 18)
    }
    
    // MARK: - Description
    
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("About this video")
                    .font(.headline)
                    .foregroundStyle(CozyTheme.textPrimary)
                
                Spacer()
                
                Menu {
                    Button(role: .destructive) {
                        showingReportAlert = true
                    } label: {
                        Label("Report video", systemImage: "flag")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(CozyTheme.textSecondary)
                        .padding(7)
                }
                
                Button {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        isDescriptionExpanded.toggle()
                    }
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(CozyTheme.warmAccent)
                        .rotationEffect(
                            .degrees(isDescriptionExpanded ? 180 : 0)
                        )
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(
                    isDescriptionExpanded
                    ? "Collapse description"
                    : "Expand full description"
                )
            }
            
            Text(descriptionText)
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
                .lineSpacing(4)
                .lineLimit(isDescriptionExpanded ? nil : 4)
                .fixedSize(horizontal: false, vertical: true)
                .animation(
                    .easeInOut(duration: 0.28),
                    value: isDescriptionExpanded
                )
        }
        .padding(15)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 15))
        .padding(.horizontal, 18)
    }
}
