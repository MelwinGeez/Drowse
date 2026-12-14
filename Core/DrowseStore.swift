//  DrowseStore.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI
import UIKit
import Combine

@MainActor
final class DrowseStore: ObservableObject {

    // MARK: - Navigation

    @Published var selectedTab: AppTab = .home
    @Published private(set) var selectedCategory: SleepCategory = .forYou
    @Published private(set) var customCategories: [DrowseCustomCategory] = []
    @Published private(set) var selectedCustomCategoryID: UUID? = nil
    
    // MARK: - Feed

    @Published private(set) var homeVideos: [SleepVideo] = []
    @Published private(set) var isLoadingFeed = false
    @Published private(set) var isLoadingMore = false
    @Published private(set) var feedStatusNote: String? = nil

    // MARK: - User activity

    @Published private(set) var historyVideos: [SleepVideo] = []
    @Published private(set) var historyWatchDates: [String: Date] = [:]
    @Published private(set) var savedVideoIDs: Set<String> = []
    @Published private(set) var followedChannels: Set<String> = []
    @Published private(set) var likedVideoIDs: Set<String> = []
    @Published private(set) var dislikedVideoIDs: Set<String> = []
    @Published private(set) var playlists: [DrowsePlaylist] = []
    @Published private(set) var hasWatchLaterPlaylist = false

    // MARK: - Video player
    @Published var isImmersed = false
    @Published private(set) var activeVideo: SleepVideo? = nil
    @Published private(set) var isPlaying = false
    @Published private(set) var isPlayerExpanded = false
    @Published private(set) var isMiniPlayerVisible = false
    @Published private(set) var queueVideos: [SleepVideo] = []

    let youtubePlayerController = YouTubePlayerController()

    // MARK: - Sleep settings

    @Published var sleepMinutesRemaining = 0
    @Published var fadeOutSeconds = 60

    // Maximum length for videos in the regular feeds. Zero means unlimited.
    @Published var maximumFeedDurationSeconds: Int = {
        if let saved = UserDefaults.standard.object(
            forKey: "Drowse.MaximumFeedDurationSeconds"
        ) as? Int {
            return saved
        }
        return 30 * 60
    }() {
        didSet {
            UserDefaults.standard.set(
                maximumFeedDurationSeconds,
                forKey: "Drowse.MaximumFeedDurationSeconds"
            )
            applyFeedDurationLimitToCurrentVideos()
            // Re-fetch so raising the limit can discover longer videos too.
            Task { @MainActor in
                await loadCategoryFeed(forceNetwork: true)
            }
        }
    }

    @Published var blackoutWhenTimerEnds = true

    @Published private(set) var isFadingToBlack = false
    @Published private(set) var isScreenBlackedOut = false

    @Published var maxVolumeCap: Double = 0.45
    @Published var softTrebleEnabled = true
    @Published var trebleWarmth: Double = 0.65
    
    // MARK: - Appearance settings

    @Published var liquidGlassTransparency: Double = {
        UserDefaults.standard.object(
            forKey: "Drowse.LiquidGlassTransparency"
        ) as? Double ?? 0.72
    }() {
        didSet {
            UserDefaults.standard.set(
                liquidGlassTransparency,
                forKey: "Drowse.LiquidGlassTransparency"
            )
        }
    }

    // MARK: - Internal services

    private let youtubeService = YouTubeService()
    private var discoverySeenIDs: [String: Set<String>] =
    DrowseDiscoveryPersistence.load()
    private var categoryCache: [SleepCategory: [SleepVideo]] = [:]
    private var nextPageTokens: [SleepCategory: String] = [:]
    private var queryVariantIndices: [SleepCategory: Int] = [:]
    private var activeSearchQueries: [SleepCategory: String] = [:]
    private var lastRefreshDates: [SleepCategory: Date] = [:]
    private var customCategoryCache: [UUID: [SleepVideo]] = [:]
    private var customCategoryNextPageTokens: [UUID: String] = [:]
    private var customCategoryLastRefreshDates: [UUID: Date] = [:]
    private var activeFeedRequestID: UUID? = nil
    private var sleepTimerTask: Task<Void, Never>? = nil
    private var fadeTask: Task<Void, Never>? = nil

    private let cacheLifetime: TimeInterval = 6 * 60 * 60

    // MARK: - Initialization

    init() {
        restoreSavedState()
        youtubePlayerController.onVideoEnded = { [weak self] in
            self?.advanceQueue()
        }

        // Allow iOS to use its normal Auto-Lock behaviour.
        UIApplication.shared.isIdleTimerDisabled = false
    }

    deinit {
        sleepTimerTask?.cancel()
        fadeTask?.cancel()
    }

    // MARK: - Persistence

    private func restoreSavedState() {
        let state = DrowsePersistence.load()
        
        historyVideos = state.historyVideos.map(cleanStoredVideo)
        savedVideoIDs = state.savedVideoIDs
        historyWatchDates = state.historyWatchDates ?? [:]
        followedChannels = state.followedChannels
        likedVideoIDs = state.likedVideoIDs
        dislikedVideoIDs = state.dislikedVideoIDs
        
        // Always start the app on For you,
        // while preserving the user's cached feed for every category.
        selectedCategory = .forYou

        categoryCache = state.categoryCache.mapValues { videos in
            videos.map(cleanStoredVideo)
        }
        
        nextPageTokens = state.nextPageTokens
        queryVariantIndices = state.queryVariantIndices
        activeSearchQueries = state.activeSearchQueries
        lastRefreshDates = state.lastRefreshDates

        let cachedForYouVideos = balanceVideoDurations(
            categoryCache[.forYou] ?? [],
            category: .forYou
        )

        homeVideos = personalizeForYou(cachedForYouVideos)
        playlists = DrowsePlaylistPersistence.loadPlaylists()
        customCategories = DrowseCustomCategoryPersistence.load()
        markDiscoveryVideosAsSeen(
            homeVideos,
            for: discoveryKey(for: .forYou)
        )

        // Preserve any videos saved before Watch Later existed.
        hasWatchLaterPlaylist =
            DrowsePlaylistPersistence.watchLaterWasCreated()
            || !savedVideoIDs.isEmpty

        if hasWatchLaterPlaylist {
            DrowsePlaylistPersistence.setWatchLaterCreated(true)
        }
        if selectedCategory == .forYou,
           selectedCustomCategoryID == nil {
            homeVideos = personalizeForYou(homeVideos)
            categoryCache[.forYou] = homeVideos
        }
    }
    
    private func cleanStoredVideo(_ video: SleepVideo) -> SleepVideo {
        var cleaned = video
        cleaned.title = video.title.decodingHTMLEntities
        cleaned.description = video.description.decodingHTMLEntities
        return cleaned
    }

    private func saveState() {
        let state = DrowseSavedState(
            historyVideos: historyVideos,
            savedVideoIDs: savedVideoIDs,
            followedChannels: followedChannels,
            likedVideoIDs: likedVideoIDs,
            dislikedVideoIDs: dislikedVideoIDs,
            historyWatchDates: historyWatchDates,
            selectedCategory: selectedCategory,
            categoryCache: categoryCache,
            nextPageTokens: nextPageTokens,
            queryVariantIndices: queryVariantIndices,
            activeSearchQueries: activeSearchQueries,
            lastRefreshDates: lastRefreshDates
        )

        DrowsePersistence.save(state)
    }

    // MARK: - Feed management

    func refreshFeedIfNeeded() {
        Task {
            await loadCategoryFeed()
        }
    }

    // MARK: - Manual feed refresh

    func refreshFeedFromPullToRefresh() async {
        // SwiftUI can cancel its .refreshable task when the view's
        // refresh lifecycle changes. This separate task is not
        // automatically cancelled with the calling task.
        let refreshTask = Task { @MainActor in
            await loadCategoryFeed(forceNetwork: true)
        }

        // Keep the refresh indicator active until the actual
        // feed refresh has finished.
        await refreshTask.value
    }

    func selectCategory(_ category: SleepCategory) {
        guard
            selectedCategory != category
            || selectedCustomCategoryID != nil
        else {
            return
        }

        activeFeedRequestID = nil
        selectedCustomCategoryID = nil
        selectedCategory = category

        homeVideos = balanceVideoDurations(
            categoryCache[category] ?? [],
            category: category
        )
        feedStatusNote = nil
        
        markDiscoveryVideosAsSeen(
            homeVideos,
            for: discoveryKey(for: category)
        )

        saveState()

        Task {
            await loadCategoryFeed()
        }
    }
    
    func selectCustomCategory(_ category: DrowseCustomCategory) {
        guard selectedCustomCategoryID != category.id else {
            return
        }

        activeFeedRequestID = nil

        selectedCustomCategoryID = category.id
        selectedCategory = .forYou

        homeVideos = balanceVideoDurations(
            customCategoryCache[category.id] ?? [],
            category: .forYou
        )
        feedStatusNote = nil

        Task {
            await loadCategoryFeed()
        }
    }

    func loadCategoryFeed(forceNetwork: Bool = false) async {
        if let customID = selectedCustomCategoryID {
            await loadCustomCategoryFeed(
                id: customID,
                forceNetwork: forceNetwork
            )
            return
        }
        
        let category = selectedCategory
        
        print("""
        [Drowse Refresh] START
        Force network: \(forceNetwork)
        Category: \(category.rawValue)
        Cached videos: \(categoryCache[category]?.count ?? 0)
        """)
        
        let now = Date()

        let cachedVideos = categoryCache[category] ?? []
        let lastRefresh = lastRefreshDates[category]

        // Check whether the For You feed already contains enough gaming videos.
        let gamingKeywords = [
            "gaming",
            "gameplay",
            "playthrough",
            "longplay",
            "let's play",
            "minecraft",
            "stardew"
        ]

        let cachedGamingVideoCount = cachedVideos.filter { video in
            let searchableText = """
            \(video.title) \(video.description)
            """.lowercased()

            return gamingKeywords.contains { keyword in
                searchableText.contains(keyword)
            }
        }.count

        let needsGamingSeed =
            category == .forYou && cachedGamingVideoCount < 2

        // A fresh cache is not sufficient if For You still needs gaming videos.
        let cacheIsFresh: Bool

        if let lastRefresh {
            cacheIsFresh =
                now.timeIntervalSince(lastRefresh) < cacheLifetime
                && !needsGamingSeed
        } else {
            cacheIsFresh = false
        }

        // Show cached videos immediately, but honour the current duration cap.
        // A manual refresh should not wait for metadata enrichment.
        if !cachedVideos.isEmpty {
            homeVideos = balanceVideoDurations(
                cachedVideos,
                category: category
            )

            if !forceNetwork {
                let enrichedVideos = await enrichCachedVideos(homeVideos)

                guard selectedCategory == category else {
                    return
                }

                homeVideos = enrichedVideos
                categoryCache[category] = enrichedVideos

                saveState()
            }
        }

        // Don't make another API request if the cache is still fresh,
        // unless the user explicitly requested a refresh.
        if cacheIsFresh && !forceNetwork {
            isLoadingFeed = false
            return
        }

        let requestID = UUID()
        activeFeedRequestID = requestID

        isLoadingFeed = true
        feedStatusNote = nil

        // Keep the old query and page token in case the refresh fails.
        let previousQuery = activeSearchQueries[category]
        let previousPageToken = nextPageTokens[category]

        // A manual refresh rotates to another search phrase.
        // Initial loads simply select the first available phrase.
        let query = searchQuery(
            for: category,
            rotating: forceNetwork && previousQuery != nil
        )

        // Preserve the existing feed so refreshed results can be placed above it.
        let existingVideos = homeVideos
        
        print("""
        [Drowse Refresh] REQUEST STARTING
        Task cancelled: \(Task.isCancelled)
        Request ID: \(requestID)
        Category: \(category.rawValue)
        """)

        do {
            let filters = forceNetwork
                ? SearchFilters(sort: .newest)
                : SearchFilters()

            let response = try await youtubeService.searchVideos(
                query: query,
                filters: filters
            )

            print("""
            [Drowse Refresh] YouTube search returned
            Query: \(query)
            Raw results: \(response.items.count)
            """)

            var feedItems = response.items

            // Give a fresh For You feed a small gaming presence.
            // The regular search remains the source for pagination.
            if category == .forYou && needsGamingSeed {
                do {
                    let gamingResponse = try await youtubeService.searchVideos(
                        query: "cozy gaming longplay relaxing gameplay no commentary"
                    )

                    let existingIDs = Set(
                        feedItems.compactMap { $0.id.videoId }
                    )

                    let uniqueGamingItems = gamingResponse.items.filter { item in
                        guard let videoID = item.id.videoId else {
                            return false
                        }

                        return !existingIDs.contains(videoID)
                    }

                    // Insert up to two gaming videos near the beginning.
                    for (offset, item) in uniqueGamingItems.prefix(2)
                        .enumerated().reversed() {

                        let insertionIndex = min(
                            offset == 0 ? 2 : 7,
                            feedItems.count
                        )

                        feedItems.insert(item, at: insertionIndex)
                    }

                } catch {
                    print("""
                    [Drowse Refresh] REQUEST FAILED
                    Error: \(error)
                    Task cancelled: \(Task.isCancelled)
                    Request ID: \(requestID)
                    Still active: \(activeFeedRequestID == requestID)
                    Selected category: \(selectedCategory.rawValue)
                    Original category: \(category.rawValue)
                    """)
                }
            }

            guard
                activeFeedRequestID == requestID,
                selectedCategory == category
            else {
                return
            }

            // Convert the combined results into Drowse videos.
            let videos = await makeSleepVideos(
                from: feedItems,
                category: category
            )
            
            print("""
            [Drowse Refresh] Video conversion completed
            Search items: \(feedItems.count)
            Usable Drowse videos: \(videos.count)
            """)

            // Keep already displayed videos out of the refreshed top section.
            let existingIDs = Set(
                existingVideos.map(\.youtubeID)
            )

            let feedKey = discoveryKey(for: category)

            let freshVideos = unseenDiscoveryVideos(
                videos,
                for: feedKey
            ).filter {
                !existingIDs.contains($0.youtubeID)
            }

            // Move the previous top videos further down the feed.
            // This guarantees a visible refresh even when YouTube returns
            // overlapping results.
            let shiftCount = existingVideos.count > 1
                ? min(8, max(1, existingVideos.count / 3))
                : 0

            let eligibleExistingVideos = balanceVideoDurations(
                existingVideos,
                category: category
            )

            let reorderedExistingVideos =
                Array(eligibleExistingVideos.dropFirst(shiftCount))
                + Array(eligibleExistingVideos.prefix(shiftCount))

            // Genuinely unseen videos appear first.
            // Previously visible videos remain available further down.
            let combinedVideos = freshVideos + reorderedExistingVideos

            let mergedVideos = category == .forYou
                ? personalizeForYou(combinedVideos)
                : combinedVideos

            categoryCache[category] = mergedVideos
            nextPageTokens[category] = response.nextPageToken
            lastRefreshDates[category] = Date()

            homeVideos = mergedVideos
            markDiscoveryVideosAsSeen(
                mergedVideos,
                for: feedKey
            )
            isLoadingFeed = false

            if freshVideos.isEmpty && !existingVideos.isEmpty {
                feedStatusNote =
                    "No new videos found this time. Your feed has been refreshed."
            } else {
                feedStatusNote = mergedVideos.isEmpty
                    ? "No videos were found. Try another category."
                    : nil
            }

            print("""
            [Drowse Feed] Refresh completed
            Query: \(query)
            YouTube results: \(videos.count)
            New videos: \(freshVideos.count)
            Previously loaded: \(existingVideos.count)
            """
            )

            saveState()

        } catch {
            print("""
            [Drowse Refresh] REQUEST FAILED
            Error: \(error)
            Task cancelled: \(Task.isCancelled)
            Request ID: \(requestID)
            Still active: \(activeFeedRequestID == requestID)
            Selected category: \(selectedCategory.rawValue)
            Original category: \(category.rawValue)
            """)

            guard activeFeedRequestID == requestID else {
                return
            }

            isLoadingFeed = false

            // A cancelled request is not a feed error.
            if error is CancellationError
                || (error as? URLError)?.code == .cancelled {
                feedStatusNote = nil
                return
            }

            // Restore the previous working query and page token.
            activeSearchQueries[category] = previousQuery
            nextPageTokens[category] = previousPageToken

            if homeVideos.isEmpty {
                feedStatusNote = error.localizedDescription
            } else {
                feedStatusNote =
                    "Showing saved results. Refresh failed: \(error.localizedDescription)"
            }
        }
    }
    
    private func loadCustomCategoryFeed(
        id: UUID,
        forceNetwork: Bool = false
    ) async {
        guard let category = customCategories.first(
            where: { $0.id == id }
        ) else {
            return
        }

        let cachedVideos = customCategoryCache[id] ?? []

        if !cachedVideos.isEmpty {
            homeVideos = balanceVideoDurations(
                cachedVideos,
                category: .forYou
            )
            markDiscoveryVideosAsSeen(
                homeVideos,
                for: discoveryKey(for: id)
            )
        }

        let lastRefresh = customCategoryLastRefreshDates[id]

        if let lastRefresh,
           Date().timeIntervalSince(lastRefresh) < cacheLifetime,
           !forceNetwork {
            isLoadingFeed = false
            return
        }

        let requestID = UUID()
        activeFeedRequestID = requestID

        isLoadingFeed = true
        feedStatusNote = nil

        do {
            let response = try await youtubeService.searchVideos(
                query: category.searchQuery
            )

            guard
                activeFeedRequestID == requestID,
                selectedCustomCategoryID == id
            else {
                return
            }

            let fetchedVideos = await makeSleepVideos(
                from: response.items,
                category: .forYou
            )

            guard
                activeFeedRequestID == requestID,
                selectedCustomCategoryID == id
            else {
                return
            }

            let videos = fetchedVideos.map { video -> SleepVideo in
                var updated = video
                updated.badgeText = category.name
                return updated
            }

            customCategoryCache[id] = videos
            customCategoryNextPageTokens[id] = response.nextPageToken
            customCategoryLastRefreshDates[id] = Date()

            homeVideos = videos
            isLoadingFeed = false

            feedStatusNote = videos.isEmpty
                ? "No videos were found. Try another category."
                : nil

        } catch {
            guard activeFeedRequestID == requestID else {
                return
            }

            isLoadingFeed = false
            feedStatusNote = error.localizedDescription
        }
    }

    func loadMoreVideos() async {
        if let customID = selectedCustomCategoryID {
            await loadMoreCustomCategoryVideos(id: customID)
            return
        }
        
        let category = selectedCategory

        guard
            !isLoadingMore,
            !isLoadingFeed,
            let pageToken = nextPageTokens[category]
        else {
            return
        }

        isLoadingMore = true

        let query = searchQuery(for: category)

        do {
            let response = try await youtubeService.searchVideos(
                query: query,
                pageToken: pageToken
            )

            guard selectedCategory == category else {
                isLoadingMore = false
                return
            }

            let newVideos = await makeSleepVideos(
                from: response.items,
                category: category
            )
            guard selectedCategory == category else {
                isLoadingMore = false
                return
            }

            let existingIDs = Set(
                homeVideos.map(\.youtubeID)
            )

            let feedKey = discoveryKey(for: category)

            let uniqueVideos = unseenDiscoveryVideos(
                newVideos,
                for: feedKey
            ).filter {
                !existingIDs.contains($0.youtubeID)
            }
            
            markDiscoveryVideosAsSeen(
                uniqueVideos,
                for: feedKey
            )

            homeVideos.append(contentsOf: uniqueVideos)
            categoryCache[category] = homeVideos
            nextPageTokens[category] = response.nextPageToken

            saveState()

        } catch {
            feedStatusNote = error.localizedDescription
        }

        isLoadingMore = false
    }
    
    private func loadMoreCustomCategoryVideos(id: UUID) async {
        guard
            selectedCustomCategoryID == id,
            !isLoadingMore,
            !isLoadingFeed,
            let category = customCategories.first(
                where: { $0.id == id }
            ),
            let pageToken = customCategoryNextPageTokens[id]
        else {
            return
        }

        isLoadingMore = true
        defer {
            isLoadingMore = false
        }

        do {
            let response = try await youtubeService.searchVideos(
                query: category.searchQuery,
                pageToken: pageToken
            )

            guard selectedCustomCategoryID == id else {
                return
            }

            let fetchedVideos = await makeSleepVideos(
                from: response.items,
                category: .forYou
            )

            guard selectedCustomCategoryID == id else {
                return
            }

            let newVideos = fetchedVideos.map { video -> SleepVideo in
                var updated = video
                updated.badgeText = category.name
                return updated
            }

            let existingIDs = Set(
                homeVideos.map(\.youtubeID)
            )

            let uniqueVideos = newVideos.filter {
                !existingIDs.contains($0.youtubeID)
            }
            
            markDiscoveryVideosAsSeen(
                uniqueVideos,
                for: discoveryKey(for: id)
            )

            homeVideos.append(contentsOf: uniqueVideos)

            customCategoryCache[id] = homeVideos
            customCategoryNextPageTokens[id] = response.nextPageToken

        } catch {
            feedStatusNote = error.localizedDescription
        }
    }

    private func searchQuery(
        for category: SleepCategory,
        rotating: Bool = false
    ) -> String {
        let queries = category.searchQueries

        guard !queries.isEmpty else {
            return "sleep ambience"
        }

        // Reuse the current query unless this is a deliberate refresh.
        if !rotating,
           let activeQuery = activeSearchQueries[category] {
            return activeQuery
        }

        let index = queryVariantIndices[category] ?? 0
        let safeIndex = index % queries.count
        let query = queries[safeIndex]

        queryVariantIndices[category] = (safeIndex + 1) % queries.count
        activeSearchQueries[category] = query

        return query
    }
    
    private func personalizeForYou(
        _ videos: [SleepVideo]
    ) -> [SleepVideo] {
        guard !historyVideos.isEmpty else {
            return videos
        }

        let recentHistory = Array(historyVideos.prefix(30))

        // Avoid immediately recommending the most recently watched videos.
        let recentlyWatchedIDs = Set(
            recentHistory.prefix(12).map(\.youtubeID)
        )

        var keywordWeights: [String: Double] = [:]
        var channelWeights: [String: Double] = [:]

        for (index, watchedVideo) in recentHistory.enumerated() {
            let weight = max(
                0.6,
                3.0 - Double(index) * 0.08
            )

            for keyword in recommendationKeywords(
                in: watchedVideo.title
            ) {
                keywordWeights[keyword, default: 0] += weight
            }

            channelWeights[watchedVideo.channel, default: 0] += weight
        }

        // Likes are a stronger indication of interest.
        for likedVideo in likedVideos {
            for keyword in recommendationKeywords(
                in: likedVideo.title
            ) {
                keywordWeights[keyword, default: 0] += 2.5
            }

            channelWeights[likedVideo.channel, default: 0] += 2.5
        }

        let unseenVideos = videos.filter {
            !recentlyWatchedIDs.contains($0.youtubeID)
        }

        // Keep the feed populated if every available result was watched recently.
        let candidates = unseenVideos.isEmpty ? videos : unseenVideos

        return candidates.enumerated()
            .sorted { first, second in
                let firstScore = recommendationScore(
                    for: first.element,
                    keywordWeights: keywordWeights,
                    channelWeights: channelWeights
                )

                let secondScore = recommendationScore(
                    for: second.element,
                    keywordWeights: keywordWeights,
                    channelWeights: channelWeights
                )

                if firstScore == secondScore {
                    return first.offset < second.offset
                }

                return firstScore > secondScore
            }
            .map(\.element)
    }

    private func recommendationScore(
        for video: SleepVideo,
        keywordWeights: [String: Double],
        channelWeights: [String: Double]
    ) -> Double {
        let titleKeywords = recommendationKeywords(
            in: video.title
        )

        let keywordScore = titleKeywords.reduce(0.0) {
            $0 + keywordWeights[$1, default: 0]
        }

        let channelScore =
            channelWeights[video.channel, default: 0] * 0.65

        let followedChannelBonus =
            followedChannels.contains(video.channel) ? 4.0 : 0.0

        return keywordScore + channelScore + followedChannelBonus
    }

    private func recommendationKeywords(
        in text: String
    ) -> [String] {
        let ignoredWords: Set<String> = [
            "the", "and", "for", "with", "from",
            "this", "that", "your", "you", "are",
            "was", "have", "has", "not", "but",
            "part", "episode", "full", "official",
            "into", "over", "under", "about"
        ]

        return text.lowercased()
            .components(
                separatedBy: CharacterSet.letters.inverted
            )
            .filter {
                $0.count >= 3 && !ignoredWords.contains($0)
            }
    }

    private func makeSleepVideos(
        from items: [YouTubeSearchItem],
        category: SleepCategory
    ) async -> [SleepVideo] {

        let videoIDs = items.compactMap {
            $0.id.videoId
        }

        var metadata: [String: YouTubeVideoMetadata] = [:]

        do {
            metadata = try await youtubeService.fetchMetadata(
                videoIDs: videoIDs
            )
        } catch {
            print("Could not load video metadata: \(error)")
        }

        let videos = items.compactMap { item -> SleepVideo? in
            guard
                let videoID = item.id.videoId,
                !videoID.isEmpty
            else {
                return nil
            }

            let thumbnail =
                item.snippet.thumbnails.high
                ?? item.snippet.thumbnails.medium
                ?? item.snippet.thumbnails.defaultThumbnail

            let thumbnailURL = thumbnail.flatMap {
                URL(string: $0.url)
            }

            let videoMetadata = metadata[videoID]

            return SleepVideo(
                id: UUID().uuidString,
                youtubeID: videoID,
                channel: item.snippet.channelTitle,
                category: category,
                subtitleText: item.snippet.description ?? "",
                accentSymbol: "moon.stars.fill",
                customThumbnailURL: thumbnailURL,
                title: item.snippet.title,
                description: videoMetadata?.description
                    ?? item.snippet.description
                    ?? "",
                badgeText: category.rawValue,
                durationSeconds: videoMetadata?.durationSeconds,
                publishedAt: videoMetadata?.publishedAt,
                channelID: videoMetadata?.channelID,
                channelThumbnailURL: videoMetadata?.channelThumbnailURL
            )
        }

        let videosWithoutShorts = excludingShortFormVideos(videos)

        return balanceVideoDurations(
            videosWithoutShorts,
            category: category
        )
    }
    
    // MARK: - Short-form video filtering

    private func excludingShortFormVideos(
        _ videos: [SleepVideo]
    ) -> [SleepVideo] {
        videos.filter { video in
            // Keep videos with unknown duration rather than accidentally
            // emptying the feed if YouTube metadata cannot be retrieved.
            guard let duration = video.durationSeconds else {
                return true
            }

            return duration >= 4 * 60
        }
    }
    
    private func balanceVideoDurations(
        _ videos: [SleepVideo],
        category: SleepCategory
    ) -> [SleepVideo] {

        let limit = maximumFeedDurationSeconds

        // Unknown durations remain visible so temporary metadata failures
        // cannot empty the feed. A zero limit means unlimited.
        let withinLimit = videos.filter { video in
            guard limit > 0,
                  let duration = video.durationSeconds else {
                return true
            }
            return duration <= limit
        }

        // Keep the existing mix of shorter and longer material, but only
        // among videos that satisfy the user's selected maximum.
        let shortVideos = withinLimit.filter {
            guard let duration = $0.durationSeconds else { return false }
            return duration <= 30 * 60
        }
        let longerVideos = withinLimit.filter {
            guard let duration = $0.durationSeconds else { return false }
            return duration > 30 * 60
        }
        let unknownVideos = withinLimit.filter {
            $0.durationSeconds == nil
        }

        var result: [SleepVideo] = []
        var shortIndex = 0
        var longerIndex = 0

        let favourShort = category == .forYou
            || category == .gaming
            || category == .spooky
            || category == .stories
            || category == .asmr

        while shortIndex < shortVideos.count
            || longerIndex < longerVideos.count {
            if favourShort {
                if shortIndex < shortVideos.count {
                    result.append(shortVideos[shortIndex])
                    shortIndex += 1
                }
                if longerIndex < longerVideos.count {
                    result.append(longerVideos[longerIndex])
                    longerIndex += 1
                }
            } else {
                if longerIndex < longerVideos.count {
                    result.append(longerVideos[longerIndex])
                    longerIndex += 1
                }
                if shortIndex < shortVideos.count {
                    result.append(shortVideos[shortIndex])
                    shortIndex += 1
                }
            }
        }

        result.append(contentsOf: unknownVideos)
        return result
    }

    private func applyFeedDurationLimitToCurrentVideos() {
        let filtered = balanceVideoDurations(
            homeVideos,
            category: selectedCategory
        )
        homeVideos = filtered

        if let customID = selectedCustomCategoryID {
            customCategoryCache[customID] = filtered
        } else {
            categoryCache[selectedCategory] = filtered
        }
        saveState()
    }

    private func enrichCachedVideos(
        _ videos: [SleepVideo]
    ) async -> [SleepVideo] {

        let eligibleVideos = excludingShortFormVideos(videos)

        let videosNeedingMetadata = eligibleVideos.filter {
            $0.description.isEmpty
            || $0.durationSeconds == nil
            || $0.publishedAt == nil
            || $0.channelID == nil
            || $0.channelThumbnailURL == nil
        }

        guard !videosNeedingMetadata.isEmpty else {
            return balanceVideoDurations(
                eligibleVideos,
                category: selectedCategory
            )
        }

        let ids = videosNeedingMetadata.map(\.youtubeID)

        do {
            let metadata = try await youtubeService.fetchMetadata(
                videoIDs: ids
            )

            let enrichedVideos = eligibleVideos.map { video in
                guard let details = metadata[video.youtubeID] else {
                    return video
                }

                var updated = video
                
                updated.description =
                    details.description ?? updated.description

                updated.durationSeconds =
                    details.durationSeconds ?? updated.durationSeconds

                updated.publishedAt =
                    details.publishedAt ?? updated.publishedAt

                updated.channelID =
                    details.channelID ?? updated.channelID

                updated.channelThumbnailURL =
                    details.channelThumbnailURL ?? updated.channelThumbnailURL

                return updated
            }

            // Filter again now that missing durations have been retrieved.
            return balanceVideoDurations(
                excludingShortFormVideos(enrichedVideos),
                category: selectedCategory
            )

        } catch {
            print("Could not update cached video metadata: \(error)")
            return balanceVideoDurations(
                eligibleVideos,
                category: selectedCategory
            )
        }
    }

    // MARK: - Video playback

    func openVideo(_ video: SleepVideo) {
        activeVideo = video
        isPlaying = true
        isImmersed = false

        isPlayerExpanded = true
        isMiniPlayerVisible = false

        // Add the video to the beginning of history.
        historyVideos.removeAll {
            $0.youtubeID == video.youtubeID
        }

        // Update the latest watch timestamp.
        historyWatchDates[video.youtubeID] = Date()

        historyVideos.insert(video, at: 0)

        // Keep history at a reasonable size.
        if historyVideos.count > 200 {
            let removedVideos = historyVideos.suffix(
                from: 200
            )

            for removedVideo in removedVideos {
                historyWatchDates[removedVideo.youtubeID] = nil
            }

            historyVideos = Array(historyVideos.prefix(200))
        }

        saveState()
    }

    // Collapse the full player without stopping playback.
    func collapsePlayer() {
        guard activeVideo != nil else {
            return
        }

        isPlayerExpanded = false
    }

    // Called after the full-screen player has finished dismissing.
    func showMiniPlayerIfNeeded() {
        guard activeVideo != nil, !isPlayerExpanded else {
            return
        }

        isMiniPlayerVisible = true
    }

    // Reopen the full player from the mini-player.
    func expandPlayer() {
        guard activeVideo != nil else {
            return
        }

        isMiniPlayerVisible = false
        isPlayerExpanded = true
    }

    // Completely stop playback and remove the mini-player.
    func closeVideo() {
        isPlaying = false
        isPlayerExpanded = false
        isMiniPlayerVisible = false
        activeVideo = nil
    }
    
    // MARK: - Playback queue

    private func saveQueue() {
        DrowseQueuePersistence.save(queueVideos)
    }

    func addToQueue(_ video: SleepVideo) {
        guard video.youtubeID != activeVideo?.youtubeID else {
            return
        }

        guard !queueVideos.contains(
            where: { $0.youtubeID == video.youtubeID }
        ) else {
            return
        }

        queueVideos.append(video)
        saveQueue()
    }

    func playNext(_ video: SleepVideo) {
        guard video.youtubeID != activeVideo?.youtubeID else {
            return
        }

        queueVideos.removeAll {
            $0.youtubeID == video.youtubeID
        }

        queueVideos.insert(video, at: 0)
        saveQueue()
    }

    func removeQueueItem(at offsets: IndexSet) {
        queueVideos.remove(atOffsets: offsets)
        saveQueue()
    }

    func moveQueueItems(
        fromOffsets: IndexSet,
        toOffset: Int
    ) {
        queueVideos.move(
            fromOffsets: fromOffsets,
            toOffset: toOffset
        )

        saveQueue()
    }

    func clearQueue() {
        queueVideos.removeAll()
        saveQueue()
    }

    func advanceQueue() {
        guard !queueVideos.isEmpty else {
            setPlaying(false)
            return
        }

        let nextVideo = queueVideos.removeFirst()
        saveQueue()

        openVideo(nextVideo)
    }

    func setPlaying(_ playing: Bool) {
        isPlaying = playing
    }

    // MARK: - Saved videos

    func toggleSaved(_ video: SleepVideo) {
        if savedVideoIDs.contains(video.youtubeID) {
            savedVideoIDs.remove(video.youtubeID)
        } else {
            savedVideoIDs.insert(video.youtubeID)
        }

        saveState()
    }

    func isSaved(_ video: SleepVideo) -> Bool {
        savedVideoIDs.contains(video.youtubeID)
    }

    var savedVideos: [SleepVideo] {
        let allVideos = historyVideos
            + categoryCache.values.flatMap { $0 }

        var uniqueVideos: [String: SleepVideo] = [:]

        for video in allVideos {
            uniqueVideos[video.youtubeID] = video
        }

        return savedVideoIDs.compactMap {
            uniqueVideos[$0]
        }
    }
    
    var likedVideos: [SleepVideo] {
        let allVideos = historyVideos
            + categoryCache.values.flatMap { $0 }
            + (activeVideo.map { [$0] } ?? [])

        var uniqueVideos: [String: SleepVideo] = [:]

        for video in allVideos {
            uniqueVideos[video.youtubeID] = video
        }

        return likedVideoIDs.compactMap {
            uniqueVideos[$0]
        }
    }
    
    // MARK: - Watch Later

    func toggleWatchLater(_ video: SleepVideo) {
        if savedVideoIDs.contains(video.youtubeID) {
            savedVideoIDs.remove(video.youtubeID)
        } else {
            hasWatchLaterPlaylist = true
            DrowsePlaylistPersistence.setWatchLaterCreated(true)
            savedVideoIDs.insert(video.youtubeID)
        }

        saveState()
    }

    func isInWatchLater(_ video: SleepVideo) -> Bool {
        savedVideoIDs.contains(video.youtubeID)
    }

    // MARK: - Custom playlists

    func createPlaylist(name: String) {
        let cleanedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedName.isEmpty else {
            return
        }

        let playlist = DrowsePlaylist(name: cleanedName)
        playlists.append(playlist)

        DrowsePlaylistPersistence.savePlaylists(playlists)
    }

    func deletePlaylist(_ playlist: DrowsePlaylist) {
        playlists.removeAll {
            $0.id == playlist.id
        }

        DrowsePlaylistPersistence.savePlaylists(playlists)
    }

    func addToPlaylist(
        _ video: SleepVideo,
        playlistID: UUID
    ) {
        guard let index = playlists.firstIndex(
            where: { $0.id == playlistID }
        ) else {
            return
        }

        guard !playlists[index].videoIDs.contains(video.youtubeID) else {
            return
        }

        playlists[index].videoIDs.insert(video.youtubeID, at: 0)

        DrowsePlaylistPersistence.savePlaylists(playlists)
    }

    func removeFromPlaylist(
        _ video: SleepVideo,
        playlistID: UUID
    ) {
        guard let index = playlists.firstIndex(
            where: { $0.id == playlistID }
        ) else {
            return
        }

        playlists[index].videoIDs.removeAll {
            $0 == video.youtubeID
        }

        DrowsePlaylistPersistence.savePlaylists(playlists)
    }

    func videos(in playlist: DrowsePlaylist) -> [SleepVideo] {
        let allVideos = historyVideos
            + categoryCache.values.flatMap { $0 }
            + (activeVideo.map { [$0] } ?? [])

        var uniqueVideos: [String: SleepVideo] = [:]

        for video in allVideos {
            uniqueVideos[video.youtubeID] = video
        }

        return playlist.videoIDs.compactMap {
            uniqueVideos[$0]
        }
    }

    // MARK: - Individual history management

    func removeFromHistory(_ video: SleepVideo) {
        historyVideos.removeAll {
            $0.youtubeID == video.youtubeID
        }
        historyWatchDates[video.youtubeID] = nil
        saveState()
    }

    //MARK – Custom Saved Categories
    
    func saveCustomCategory(_ category: DrowseCustomCategory) {
        guard
            !category.name.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty,
            !category.searchTerms.isEmpty
        else {
            return
        }

        if let index = customCategories.firstIndex(
            where: { $0.id == category.id }
        ) {
            customCategories[index] = category
        } else {
            customCategories.append(category)
        }

        DrowseCustomCategoryPersistence.save(customCategories)

        if selectedCustomCategoryID == category.id {
            customCategoryCache[category.id] = nil
            customCategoryLastRefreshDates[category.id] = nil

            Task {
                await loadCustomCategoryFeed(
                    id: category.id,
                    forceNetwork: true
                )
            }
        }
    }

    func deleteCustomCategory(_ category: DrowseCustomCategory) {
        customCategories.removeAll {
            $0.id == category.id
        }

        customCategoryCache[category.id] = nil
        customCategoryNextPageTokens[category.id] = nil
        customCategoryLastRefreshDates[category.id] = nil

        DrowseCustomCategoryPersistence.save(customCategories)

        if selectedCustomCategoryID == category.id {
            activeFeedRequestID = nil
            selectedCustomCategoryID = nil
            selectedCategory = .forYou

            homeVideos = categoryCache[.forYou] ?? []

            Task {
                await loadCategoryFeed()
            }
        }
    }
    
    // MARK: - Followed channels

    func toggleFollow(channel: String) {
        if followedChannels.contains(channel) {
            followedChannels.remove(channel)
        } else {
            followedChannels.insert(channel)
        }

        saveState()
    }

    func isFollowing(channel: String) -> Bool {
        followedChannels.contains(channel)
    }

    // MARK: - Likes and dislikes

    func toggleLike(_ video: SleepVideo) {
        let videoID = video.youtubeID

        if likedVideoIDs.contains(videoID) {
            likedVideoIDs.remove(videoID)
        } else {
            likedVideoIDs.insert(videoID)
            dislikedVideoIDs.remove(videoID)
        }

        saveState()
    }

    func toggleDislike(_ video: SleepVideo) {
        let videoID = video.youtubeID

        if dislikedVideoIDs.contains(videoID) {
            dislikedVideoIDs.remove(videoID)
        } else {
            dislikedVideoIDs.insert(videoID)
            likedVideoIDs.remove(videoID)
        }

        saveState()
    }

    func isLiked(_ video: SleepVideo) -> Bool {
        likedVideoIDs.contains(video.youtubeID)
    }

    func isDisliked(_ video: SleepVideo) -> Bool {
        dislikedVideoIDs.contains(video.youtubeID)
    }

    // MARK: - History

    func clearHistory() {
        historyVideos.removeAll()
        historyWatchDates.removeAll()
        saveState()
    }

    // MARK: - Sleep timer

    func setSleepTimer(minutes: Int) {
        sleepTimerTask?.cancel()

        sleepMinutesRemaining = max(0, minutes * 60)

        guard sleepMinutesRemaining > 0 else {
            return
        }

        sleepTimerTask = Task { [weak self] in
            guard let self else {
                return
            }

            while self.sleepMinutesRemaining > 0 {
                do {
                    try await Task.sleep(
                        nanoseconds: 1_000_000_000
                    )
                } catch {
                    return
                }

                if Task.isCancelled {
                    return
                }

                self.sleepMinutesRemaining -= 1
            }
            self.beginFadeToSleep()
        }
    }

    func cancelSleepTimer() {
        sleepTimerTask?.cancel()
        sleepTimerTask = nil
        sleepMinutesRemaining = 0
    }

    var formattedSleepTime: String {
        let minutes = sleepMinutesRemaining / 60
        let seconds = sleepMinutesRemaining % 60

        return String(
            format: "%02d:%02d",
            minutes,
            seconds
        )
    }

    // MARK: - Fade to Black

    func beginFadeToSleep() {
        fadeTask?.cancel()

        isFadingToBlack = true
        isScreenBlackedOut = false

        // Let iOS manage Auto-Lock normally.
        UIApplication.shared.isIdleTimerDisabled = false

        fadeTask = Task { [weak self] in
            do {
                try await Task.sleep(
                    nanoseconds: 2_500_000_000
                )
            } catch {
                return
            }

            guard let self, !Task.isCancelled else {
                return
            }

            self.isPlaying = false
            self.isScreenBlackedOut = true
            self.isFadingToBlack = false
        }
    }

    func fadeToBlack() {
        beginFadeToSleep()
    }

    func wakeScreen() {
        fadeTask?.cancel()
        fadeTask = nil

        isFadingToBlack = false
        isScreenBlackedOut = false

        // The user can wake the screen without automatically
        // restarting the video.
        UIApplication.shared.isIdleTimerDisabled = false
    }

    // MARK: - Reset

    func resetUserData() {
        cancelSleepTimer()
        closeVideo()
        
        customCategories.removeAll()
        selectedCustomCategoryID = nil

        customCategoryCache.removeAll()
        customCategoryNextPageTokens.removeAll()
        customCategoryLastRefreshDates.removeAll()

        DrowseCustomCategoryPersistence.save([])

        historyVideos.removeAll()
        savedVideoIDs.removeAll()
        followedChannels.removeAll()
        likedVideoIDs.removeAll()
        dislikedVideoIDs.removeAll()
        historyWatchDates.removeAll()
        categoryCache.removeAll()
        nextPageTokens.removeAll()
        queryVariantIndices.removeAll()
        activeSearchQueries.removeAll()
        lastRefreshDates.removeAll()

        homeVideos.removeAll()

        saveState()
    }

    // MARK: - Persistent discovery history

    func unseenDiscoveryVideos(
        _ videos: [SleepVideo],
        for key: String
    ) -> [SleepVideo] {
        let seenIDs = discoverySeenIDs[key, default: []]

        return videos.filter {
            !seenIDs.contains($0.youtubeID)
        }
    }

    func markDiscoveryVideosAsSeen(
        _ videos: [SleepVideo],
        for key: String
    ) {
        guard !videos.isEmpty else { return }

        var seenIDs = discoverySeenIDs[key, default: []]

        for video in videos {
            seenIDs.insert(video.youtubeID)
        }

        discoverySeenIDs[key] = seenIDs
        DrowseDiscoveryPersistence.save(discoverySeenIDs)
    }

    func discoveryKey(for category: SleepCategory) -> String {
        "category:\(category.rawValue)"
    }

    func discoveryKey(for customCategoryID: UUID) -> String {
        "custom:\(customCategoryID.uuidString)"
    }

    func discoveryKey(forSearch query: String) -> String {
        let normalizedQuery = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: .current
            )
            .lowercased()

        return "search:\(normalizedQuery)"
    }
}
