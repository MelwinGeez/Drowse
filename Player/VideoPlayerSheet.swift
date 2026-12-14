//  VideoPlayerSheet.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

private struct VideoConnectedPanelShape: Shape {
    func path(in rect: CGRect) -> Path {
        let shoulder: CGFloat = 17
        let curve: CGFloat = 11

        var path = Path()

        path.move(to: CGPoint(x: 0, y: 0))

        path.addQuadCurve(
            to: CGPoint(x: shoulder, y: curve),
            control: CGPoint(x: shoulder * 0.35, y: 0)
        )

        path.addLine(
            to: CGPoint(x: rect.width - shoulder, y: curve)
        )

        path.addQuadCurve(
            to: CGPoint(x: rect.width, y: 0),
            control: CGPoint(
                x: rect.width - shoulder * 0.35,
                y: 0
            )
        )

        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.addLine(to: CGPoint(x: 0, y: rect.height))
        path.closeSubpath()

        return path
    }
}

struct VideoPlayerSheet: View {
    let video: SleepVideo
    
    @ObservedObject var store: DrowseStore
    
    @State private var showingReportAlert = false
    @State private var isDescriptionExpanded = false
    @State private var showingQueue = false

    private var descriptionText: String {
        video.description.isEmpty
            ? "No description available."
            : video.description
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    playerSection

                    playerDetailsPanel

                    channelSection
                        .padding(.top, 19)

                    descriptionSection
                        .padding(.top, 19)

                    NotesView(video: video)
                        .padding(.top, 19)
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
        .sheet(isPresented: $showingQueue) {
            QueueManagementSheet(store: store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .preferredColorScheme(.dark)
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
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 5)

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
        VStack(alignment: .leading, spacing: 15) {
            videoInformation

            actionButtons
        }
        .padding(.top, 23)
        .padding(.bottom, 17)
        .background {
            LinearGradient(
                colors: [
                    Color(red: 0.115, green: 0.087, blue: 0.075),
                    Color(red: 0.105, green: 0.080, blue: 0.070),
                    Color(red: 0.090, green: 0.070, blue: 0.063)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(
                UnevenRoundedRectangle(
                    cornerRadii: .init(
                        topLeading: 17,
                        bottomLeading: 0,
                        bottomTrailing: 0,
                        topTrailing: 17
                    )
                )
            )
        }
        .padding(.top, -11)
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
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 17) {
                // Like
                actionButton(
                    symbol: store.isLiked(video)
                        ? "hand.thumbsup.fill"
                        : "hand.thumbsup",
                    title: "Like",
                    selected: store.isLiked(video)
                ) {
                    store.toggleLike(video)
                }

                // Dislike
                actionButton(
                    symbol: store.isDisliked(video)
                        ? "hand.thumbsdown.fill"
                        : "hand.thumbsdown",
                    title: "Dislike",
                    selected: store.isDisliked(video)
                ) {
                    store.toggleDislike(video)
                }

                // Watch Later
                actionButton(
                    symbol: store.isInWatchLater(video)
                        ? "clock.fill"
                        : "clock",
                    title: "Watch Later",
                    selected: store.isInWatchLater(video)
                ) {
                    store.toggleWatchLater(video)
                }

                // Share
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
                
                // Queue
                actionButton(
                    symbol: "text.line.3",
                    title: "Queue",
                    selected: !store.queueVideos.isEmpty
                ) {
                    showingQueue = true
                }

                // Sleep timer
                Menu {
                    ForEach([15, 30, 45, 60, 90, 120], id: \.self) { minutes in
                        Button("\(minutes) minutes") {
                            store.setSleepTimer(minutes: minutes)
                        }
                    }

                    Divider()

                    Button(role: .destructive) {
                        store.cancelSleepTimer()
                    } label: {
                        Label("Cancel timer", systemImage: "xmark.circle")
                    }
                    .disabled(store.sleepMinutesRemaining == 0)
                } label: {
                    actionLabel(
                        symbol: "timer",
                        title: "Timer",
                        selected: store.sleepMinutesRemaining > 0
                    )
                }

                // Immerse
                Button {
                    withAnimation(.easeInOut(duration: 1.2)) {
                        store.isImmersed.toggle()
                    }
                } label: {
                    actionLabel(
                        symbol: store.isImmersed ? "sun.max" : "moon.zzz",
                        title: store.isImmersed ? "Normal" : "Immerse",
                        selected: store.isImmersed
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
        }
        .scrollIndicators(.hidden)
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0),
                    .init(color: .black, location: 0.06),
                    .init(color: .black, location: 0.94),
                    .init(color: .clear, location: 1)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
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
        .frame(width: 72)
        .contentShape(Rectangle())
    }
    
    private func immersionDim<Content: View>(
        _ content: Content
    ) -> some View {
        content
            .overlay {
                Color.black
                    .opacity(store.isImmersed ? 0.62 : 0)
                    .allowsHitTesting(false)
            }
            .animation(
                .easeInOut(duration: 1.2),
                value: store.isImmersed
            )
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

private struct QueueManagementSheet: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        NavigationStack {
            List {
                if let current = store.activeVideo {
                    Section("Now Playing") {
                        HStack(spacing: 12) {
                            AsyncImage(url: current.thumbnailURL) { image in
                                image
                                    .resizable()
                                    .scaledToFill()
                            } placeholder: {
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(CozyTheme.elevatedSurface)
                            }
                            .frame(width: 82, height: 48)
                            .clipShape(RoundedRectangle(cornerRadius: 7))

                            VStack(alignment: .leading, spacing: 4) {
                                Text(current.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(CozyTheme.textPrimary)
                                    .lineLimit(2)

                                Text("Currently playing")
                                    .font(.caption)
                                    .foregroundStyle(CozyTheme.warmAccent)
                            }
                        }
                    }
                }

                Section("Up Next") {
                    if store.queueVideos.isEmpty {
                        Text("Your queue is empty.")
                            .foregroundStyle(CozyTheme.textSecondary)
                    } else {
                        ForEach(store.queueVideos) { video in
                            HStack(spacing: 12) {
                                AsyncImage(url: video.thumbnailURL) { image in
                                    image
                                        .resizable()
                                        .scaledToFill()
                                } placeholder: {
                                    RoundedRectangle(cornerRadius: 7)
                                        .fill(CozyTheme.elevatedSurface)
                                }
                                .frame(width: 82, height: 48)
                                .clipShape(RoundedRectangle(cornerRadius: 7))

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(video.title)
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(CozyTheme.textPrimary)
                                        .lineLimit(2)

                                    Text(video.channel)
                                        .font(.caption)
                                        .foregroundStyle(CozyTheme.textSecondary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                Button {
                                    if let index = store.queueVideos.firstIndex(
                                        where: { $0.youtubeID == video.youtubeID }
                                    ) {
                                        store.removeQueueItem(
                                            at: IndexSet(integer: index)
                                        )
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .foregroundStyle(CozyTheme.textSecondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .listRowBackground(CozyTheme.surface)
                        }
                        .onMove(perform: store.moveQueueItems)
                        .onDelete(perform: store.removeQueueItem)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(CozyTheme.background)
            .navigationTitle("Playback Queue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }

                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear") {
                        store.clearQueue()
                    }
                    .disabled(store.queueVideos.isEmpty)
                }
            }
        }
    }
}
