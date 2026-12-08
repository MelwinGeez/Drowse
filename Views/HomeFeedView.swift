//  HomeFeedView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct HomeFeedView: View {
    @ObservedObject var store: DrowseStore
    
    @State private var showingSearch = false
    @State private var quoteIndex = DrowseQuote.dailyIndex
    @State private var quoteVisible = true
    @State private var showFloatingCategories = false
    
    var body: some View {
        if #available(iOS 18.0, *) {
            ScrollView {
                VStack(alignment: .leading, spacing: 13) {
                    VStack(alignment: .leading, spacing: 19) {
                        header
                        categorySelector
                    }
                    
                    feedContent
                        .padding(.top, 1)
                }
                .padding(.horizontal, 18)
                .padding(.top, 16)
                .padding(.bottom, 30)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .overlay(alignment: .top) {
                floatingCategoryBar
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentOffset.y
            } action: { _, offset in
                // Use slightly different thresholds to prevent flickering.
                let shouldShow = showFloatingCategories
                    ? offset > 135
                    : offset > 155

                guard shouldShow != showFloatingCategories else {
                    return
                }

                if shouldShow {
                    // Keep the gentle downward entrance.
                    withAnimation(
                        .spring(response: 0.42, dampingFraction: 0.88)
                    ) {
                        showFloatingCategories = shouldShow
                    }
                } else {
                    // A simple fade makes the upward disappearance feel smoother.
                    withAnimation(.easeOut(duration: 0.24)) {
                        showFloatingCategories = false
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .scrollIndicators(.hidden)
            // Deliberately no opaque background here.
            .task {
                store.refreshFeedIfNeeded()
                await rotateQuotes()
            }
            .fullScreenCover(isPresented: $showingSearch) {
                SearchView(store: store)
            }
        } else {
            // Fallback on earlier versions
        }
    }
    
    
    // MARK: - Header
    
    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 9) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 23))
                    .foregroundStyle(CozyTheme.warmAccent)
                
                Text("Drowse")
                    .font(.system(size: 27, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                
                Spacer()
                
                Button {
                    showingSearch = true
                } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Search Drowse")
            }
            
            Text("“\(DrowseQuote.collection[quoteIndex])”")
                .font(.system(size: 14, weight: .regular))
                .foregroundStyle(CozyTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .lineLimit(2)
                .opacity(quoteVisible ? 1 : 0)
                .blur(radius: quoteVisible ? 0 : 7)
                .scaleEffect(quoteVisible ? 1.0 : 0.92)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func rotateQuotes() async {
        while !Task.isCancelled {
            do {
                // The complete cycle, including the transition,
                // takes approximately 20 seconds.
                try await Task.sleep(
                    nanoseconds: 14_900_000_000
                )
            } catch {
                return
            }
            
            guard !Task.isCancelled else { return }
            
            // Slowly shrink, blur and fade the outgoing quote.
            withAnimation(.easeInOut(duration: 1.4)) {
                quoteVisible = false
            }
            
            do {
                try await Task.sleep(
                    nanoseconds: 1_500_000_000
                )
            } catch {
                return
            }
            
            guard !Task.isCancelled else { return }
            
            quoteIndex = (
                quoteIndex + 1
            ) % DrowseQuote.collection.count
            
            // Bring the new quote into focus.
            withAnimation(.easeInOut(duration: 2.2)) {
                quoteVisible = true
            }
        }
    }
    
    
    // MARK: - Categories
    
    private var categorySelector: some View {
        ScrollView(.horizontal) {
            Group {
                if #available(iOS 26.0, *) {
                    GlassEffectContainer(spacing: 9) {
                        categoryPills
                    }
                } else {
                    categoryPills
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 3)
        }
        .scrollIndicators(.hidden)
        .padding(.horizontal, -18)
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: .black, location: 0.12),
                    .init(color: .black, location: 0.88),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
    }

    private var floatingCategoryBar: some View {
        ScrollView(.horizontal) {
            Group {
                if #available(iOS 26.0, *) {
                    GlassEffectContainer(spacing: 9) {
                        categoryPills
                    }
                } else {
                    categoryPills
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 9)
        }
        .scrollIndicators(.hidden)
        .mask {
            LinearGradient(
                stops: [
                    .init(color: .clear, location: 0.0),
                    .init(color: .black, location: 0.08),
                    .init(color: .black, location: 0.92),
                    .init(color: .clear, location: 1.0)
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        }
        .padding(.top, 14)
        .padding(.bottom, 28)
        .background(alignment: .top) {
            GeometryReader { geometry in
                let screenTopOffset = max(
                    0,
                    geometry.frame(in: .global).minY
                )

                let screenLeftInset = max(
                    0,
                    geometry.frame(in: .global).minX
                )

                ZStack {
                    Rectangle()
                        .fill(.ultraThinMaterial.opacity(0.50))

                    LinearGradient(
                        stops: [
                            .init(
                                color: CozyTheme.background.opacity(0.68),
                                location: 0.0
                            ),
                            .init(
                                color: CozyTheme.background.opacity(0.63),
                                location: 0.42
                            ),
                            .init(
                                color: CozyTheme.background.opacity(0.38),
                                location: 0.75
                            ),
                            .init(
                                color: CozyTheme.background.opacity(0.0),
                                location: 1.0
                            )
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .frame(
                    width: geometry.size.width + (screenLeftInset * 2),
                    height: 145 + screenTopOffset
                )
                .offset(x: -screenLeftInset)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0.0),
                            .init(color: .black, location: 0.55),
                            .init(
                                color: .black.opacity(0.7),
                                location: 0.75
                            ),
                            .init(color: .clear, location: 1.0)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .offset(y: -screenTopOffset)
            }
            .ignoresSafeArea(edges: [.leading, .trailing])
            .allowsHitTesting(false)
        }
        // Animate the same movement in both directions.
        .opacity(showFloatingCategories ? 1 : 0)
        .offset(y: showFloatingCategories ? 0 : -18)
        .allowsHitTesting(showFloatingCategories)
        .accessibilityHidden(!showFloatingCategories)
        .zIndex(10)
    }
    
    private var categoryPills: some View {
        HStack(spacing: 9) {
            ForEach(SleepCategory.allCases) { category in
                categoryButton(category)
            }
            
            ForEach(store.customCategories) { category in
                customCategoryButton(category)
            }
        }
    }
    
    private func categoryButton(_ category: SleepCategory) -> some View {
        let isSelected =
        store.selectedCategory == category
        && store.selectedCustomCategoryID == nil
        
        return Button {
            store.selectCategory(category)
        } label: {
            categoryPillContent(
                title: category.rawValue,
                isSelected: isSelected
            )
        }
        .buttonStyle(.plain)
    }
    
    private func customCategoryButton(
        _ category: DrowseCustomCategory
    ) -> some View {
        let isSelected = store.selectedCustomCategoryID == category.id
        
        return Button {
            store.selectCustomCategory(category)
        } label: {
            categoryPillContent(
                title: category.name,
                isSelected: isSelected
            )
        }
        .buttonStyle(.plain)
    }
    
    @ViewBuilder
    private func categoryPillBackground(
        isSelected: Bool
    ) -> some View {
        if #available(iOS 26.0, *) {
            Capsule()
                .fill(.clear)
                .glassEffect(
                    .regular.tint(
                        isSelected
                        ? CozyTheme.warmAccent.opacity(0.10)
                        : Color.white.opacity(0.015)
                    ),
                    in: Capsule()
                )
        } else {
            Capsule()
                .fill(.ultraThinMaterial)
        }
    }
    
    @ViewBuilder
    private func categoryPillContent(
        title: String,
        isSelected: Bool
    ) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(
                    .system(
                        size: 17,
                        weight: isSelected ? .semibold : .medium
                    )
                )
                .foregroundStyle(
                    isSelected
                    ? CozyTheme.warmAccent
                    : CozyTheme.textSecondary
                )

            Capsule()
                .fill(
                    isSelected
                    ? CozyTheme.warmAccent
                    : .clear
                )
                .frame(
                    width: isSelected ? 25 : 0,
                    height: 2.5
                )
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 11)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
        .animation(
            .easeInOut(duration: 0.22),
            value: isSelected
        )
    }
    
    // MARK: - Feed
    
    @ViewBuilder
    private var feedContent: some View {
        if store.isLoadingFeed && store.homeVideos.isEmpty {
            VStack(spacing: 14) {
                ProgressView()
                    .tint(CozyTheme.warmAccent)
                
                Text("Finding something peaceful...")
                    .font(.subheadline)
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 75)
            
        } else if store.homeVideos.isEmpty {
            emptyFeed
            
        } else {
            VStack(alignment: .leading, spacing: 15) {
                if store.isLoadingFeed {
                    ProgressView()
                        .tint(CozyTheme.warmAccent)
                        .frame(maxWidth: .infinity)
                }
            }
            
            if let message = store.feedStatusNote {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            
            LazyVStack(spacing: 17) {
                ForEach(store.homeVideos) { video in
                    VideoFeedCard(
                        video: video,
                        store: store
                    )
                    .onAppear {
                        if video.id == store.homeVideos.last?.id {
                            Task {
                                await store.loadMoreVideos()
                            }
                        }
                    }
                }
            }
            
            if store.isLoadingMore {
                ProgressView()
                    .tint(CozyTheme.warmAccent)
                    .frame(maxWidth: .infinity)
                    .padding()
            }
        }
    }
    
    
    private var emptyFeed: some View {
        VStack(spacing: 13) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 42))
                .foregroundStyle(CozyTheme.warmAccent)
            
            Text("Nothing here just yet")
                .font(.headline)
                .foregroundStyle(CozyTheme.textPrimary)
            
            Text(
                store.feedStatusNote
                ?? "Try refreshing or choosing another category."
            )
            .font(.subheadline)
            .foregroundStyle(CozyTheme.textSecondary)
            .multilineTextAlignment(.center)
            
            Button {
                Task {
                    await store.loadCategoryFeed(forceNetwork: true)
                }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .frame(width: 48, height: 48)
                    .background {
                        Circle()
                            .fill(.ultraThinMaterial)
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(
                                CozyTheme.warmAccent.opacity(0.45),
                                lineWidth: 1
                            )
                    }
                    .rotationEffect(
                        .degrees(store.isLoadingFeed ? 360 : 0)
                    )
                    .animation(
                        store.isLoadingFeed
                        ? .linear(duration: 0.85).repeatForever(
                            autoreverses: false
                        )
                        : .default,
                        value: store.isLoadingFeed
                    )
            }
            .disabled(store.isLoadingFeed)
            .accessibilityLabel("Try loading videos again")
            .padding(.top, 5)
            
            .buttonStyle(.borderedProminent)
            .tint(CozyTheme.warmAccent)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 65)
    }
    
    
    // MARK: - Feed video card
    
    private struct VideoFeedCard: View {
        let video: SleepVideo
        @ObservedObject var store: DrowseStore
        
        private let thumbnailCornerRadius: CGFloat = 15
        
        private var channelAvatar: some View {
            AsyncImage(url: video.channelThumbnailURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                channelAvatarPlaceholder
            }
            .frame(width: 29, height: 29)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .strokeBorder(
                        Color.white.opacity(0.13),
                        lineWidth: 0.8
                    )
            }
        }
        
        private var channelAvatarPlaceholder: some View {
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
                                store.selectedTab = .playlists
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
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contextMenu {
                if store.playlists.isEmpty {
                    Button {
                        store.selectedTab = .playlists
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
                    DurationLabel(text: duration)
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
    }
    
    private struct DurationLabel: View {
        let text: String
        
        var body: some View {
            Text(text)
                .font(.system(size: 11, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(
                    Color.black.opacity(0.48),
                    in: RoundedRectangle(cornerRadius: 4)
                )
                .accessibilityLabel("Duration \(text)")
        }
    }
    
    // MARK: - Drowse quotes
    
    private enum DrowseQuote {
        static let collection: [String] = [
            "Let the day loosen its grip.",
            "You don't have to carry tomorrow tonight.",
            "Slow down. The world can wait.",
            "Rest is part of the journey.",
            "Let quiet find its way back to you.",
            "There is nothing you need to solve right now.",
            "Give yourself permission to pause.",
            "A softer night begins with a slower moment.",
            "Leave a little room for stillness.",
            "Breathe out the noise of the day.",
            "The night is yours to unwind.",
            "Tomorrow can wait until tomorrow.",
            "Find a little peace in the present moment.",
            "Let your thoughts settle like evening rain.",
            "You have done enough for today."
        ]
        
        static var daily: String {
            let day = Calendar.current.ordinality(
                of: .day,
                in: .era,
                for: Date()
            ) ?? 0
            
            return collection[day % collection.count]
        }
        
        static var dailyIndex: Int {
            let day = Calendar.current.ordinality(
                of: .day,
                in: .era,
                for: Date()
            ) ?? 0
            
            return day % collection.count
        }
    }
}
