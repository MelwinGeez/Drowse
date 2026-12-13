//  LibraryViews.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct HistoryView: View {
    @ObservedObject var store: DrowseStore

    @State private var previousScrollOffset: CGFloat = 0
    @State private var isScrollingDown = false

    var body: some View {
        Group {
            if #available(iOS 18.0, *) {
                historyScrollView
                    .onScrollGeometryChange(
                        for: CGFloat.self
                    ) { geometry in
                        geometry.contentOffset.y
                    } action: { _, offset in
                        let delta = offset - previousScrollOffset

                        if abs(delta) > 0.8 {
                            withAnimation(.easeOut(duration: 0.16)) {
                                isScrollingDown = delta > 0
                            }
                        }

                        previousScrollOffset = offset
                    }
            } else {
                historyScrollView
            }
        }
        .background {
            DrowseAmbientBackground()
        }
    }

    private var historyScrollView: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                pageHeader

                if store.historyVideos.isEmpty {
                    LibraryEmptyState(
                        symbol: "clock.arrow.circlepath",
                        title: "Your history is empty",
                        message: "Videos you watch will appear here."
                    )
                } else {
                    historyList
                }
            }
            .padding(18)
            .padding(.bottom, 110)
        }
    }

    private var historyList: some View {
        VStack(spacing: 19) {
            ForEach(
                Array(store.historyVideos.enumerated()),
                id: \.element.id
            ) { index, video in
                VStack(alignment: .leading, spacing: 9) {
                    timelineHeader(for: video)

                    LibraryVideoRow(
                        video: video,
                        store: store,
                        showsHistoryRemoval: true,
                        isHistory: true,
                    )
                    .rotationEffect(
                        .degrees(
                            isScrollingDown
                                ? (index.isMultiple(of: 2) ? 0.3 : -0.3)
                                : 0
                        )
                    )
                    .offset(
                        y: isScrollingDown ? 0.7 : 0
                    )
                    .animation(
                        .easeInOut(duration: 0.16),
                        value: isScrollingDown
                    )
                }
            }
        }
    }

    private func timelineHeader(
        for video: SleepVideo
    ) -> some View {
        HStack(spacing: 11) {
            Text(
                store.historyWatchDates[video.youtubeID]?.formatted(
                    date: .abbreviated,
                    time: .shortened
                ) ?? "Date not recorded"
            )
            .font(
                .system(
                    size: 12,
                    weight: .semibold,
                    design: .rounded
                )
            )
            .foregroundStyle(CozyTheme.warmAccent)
            .fixedSize()

            Rectangle()
                .fill(CozyTheme.warmAccent.opacity(0.48))
                .frame(height: 1)
        }
        .padding(.top, 3)
    }

    private var pageHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 5) {
                Text("History")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Text("Pick up where you left off.")
                    .font(.subheadline)
                    .foregroundStyle(CozyTheme.textSecondary)
            }

            Spacer()

            if !store.historyVideos.isEmpty {
                Menu {
                    Button(
                        "Clear watch history",
                        role: .destructive
                    ) {
                        store.clearHistory()
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .padding(10)
                        .background(CozyTheme.surface)
                        .clipShape(Circle())
                }
            }
        }
    }
}

// MARK: - You

struct YouView: View {
    @ObservedObject var store: DrowseStore
    @State private var showingCustomCategories = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 25) {
                header
                
                customCategoriesSection

                savedSection

                followedSection
            }
            .padding(18)
            .padding(.bottom, 110)
        }
        .background {
            DrowseAmbientBackground()
        }
        .sheet(isPresented: $showingCustomCategories) {
            CustomCategoriesView(store: store)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("You")
                .font(.system(size: 27, weight: .semibold))
                .foregroundStyle(CozyTheme.textPrimary)

            Text("Your personal corner of Drowse.")
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
        }
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Label("Saved videos", systemImage: "bookmark")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Spacer()

                Text("\(store.savedVideoIDs.count)")
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
            }

            if store.savedVideos.isEmpty {
                LibraryEmptyState(
                    symbol: "bookmark",
                    title: "Nothing saved yet",
                    message: "Tap the bookmark on a video to keep it here."
                )
            } else {
                ForEach(store.savedVideos) { video in
                    LibraryVideoRow(
                        video: video,
                        store: store
                    )
                }
            }
        }
    }

    private var followedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Favourite channels", systemImage: "heart")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(CozyTheme.textPrimary)

            if store.followedChannels.isEmpty {
                Text("Channels you favourite will appear here.")
                    .font(.subheadline)
                    .foregroundStyle(CozyTheme.textSecondary)
                    .padding(.vertical, 10)
            } else {
                ForEach(
                    store.followedChannels.sorted(),
                    id: \.self
                ) { channel in
                    HStack(spacing: 12) {
                        Image(systemName: "person.crop.circle")
                            .font(.system(size: 25))
                            .foregroundStyle(CozyTheme.warmAccent)

                        Text(channel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(CozyTheme.textPrimary)

                        Spacer()

                        Button("Following") {
                            store.toggleFollow(channel: channel)
                        }
                        .font(.caption.weight(.medium))
                        .foregroundStyle(CozyTheme.secondaryAccent)
                    }
                    .padding(13)
                    .background(CozyTheme.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                }
            }
        }
    }
    
    private var customCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(
                    "My categories",
                    systemImage: "square.grid.2x2"
                )
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(CozyTheme.textPrimary)

                Spacer()

                Button("Manage") {
                    showingCustomCategories = true
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(CozyTheme.warmAccent)
            }

            if store.customCategories.isEmpty {
                Text("Create your own categories and shape your feed around what you enjoy.")
                    .font(.subheadline)
                    .foregroundStyle(CozyTheme.textSecondary)
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(store.customCategories) { category in
                            Text(category.name)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(CozyTheme.textPrimary)
                                .padding(.horizontal, 13)
                                .padding(.vertical, 9)
                                .background(CozyTheme.surface)
                                .clipShape(Capsule())
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }

            Button {
                showingCustomCategories = true
            } label: {
                Label("Create a category", systemImage: "plus.circle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(CozyTheme.warmAccent)
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - Shared library row

private struct LibraryVideoRow: View {
    let video: SleepVideo
    @ObservedObject var store: DrowseStore
    var showsHistoryRemoval = false
    var isHistory = false

    @State private var showingHistoryRemovalConfirmation = false

    var body: some View {
        HStack(spacing: 13) {
            Button {
                store.openVideo(video)
            } label: {
                ZStack {
                    thumbnail

                    Image(systemName: "play.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.45))
                        .clipShape(Circle())
                }
                .frame(
                    width: isHistory ? 160 : 125,
                    height: isHistory ? 90 : 82
                )
                .clipped()
                .clipShape(RoundedRectangle(cornerRadius: 11))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 6) {
                Text(video.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .lineLimit(2)

                Text(video.channel)
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)

                Text(video.category.rawValue)
                    .font(.caption2)
                    .foregroundStyle(CozyTheme.warmAccent)
            }

            Spacer(minLength: 0)

            if store.isInWatchLater(video) {
                Button {
                    store.toggleWatchLater(video)
                } label: {
                    Image(systemName: "clock.fill")
                        .foregroundStyle(CozyTheme.warmAccent)
                }
                .buttonStyle(.plain)
            }
            
            if showsHistoryRemoval {
                Menu {
                    Button(
                        "Remove from history",
                        systemImage: "trash",
                        role: .destructive
                    ) {
                        store.removeFromHistory(video)
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(CozyTheme.textSecondary)
                        .frame(width: 34, height: 38)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .accessibilityLabel("History options")
            }
        }
        .padding(isHistory ? 12 : 10)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let url = video.thumbnailURL {
            AsyncImage(url: url) { phase in
                if let image = phase.image {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholder
                }
            }
        } else {
            placeholder
        }
    }

    private var placeholder: some View {
        Rectangle()
            .fill(CozyTheme.elevatedSurface)
            .overlay {
                Image(systemName: "moon.stars")
                    .foregroundStyle(CozyTheme.warmAccent)
            }
    }
}

// MARK: - Empty state

private struct LibraryEmptyState: View {
    let symbol: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.system(size: 32))
                .foregroundStyle(CozyTheme.warmAccent)

            Text(title)
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(CozyTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 35)
        .padding(.horizontal, 15)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
