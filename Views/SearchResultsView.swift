//  SearchResultsView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-12.
import SwiftUI

struct SearchResultsView: View {
    @ObservedObject var store: DrowseStore

    let query: String
    let results: [SleepVideo]
    let nextPageToken: String?
    let onBack: () -> Void
    let onSelectTab: (AppTab) -> Void

    @State private var showingFilters = false
    @State private var selectedDuration: ResultDurationFilter = .any
    @State private var selectedUploadDate: ResultDateFilter = .any
    @State private var selectedSort: ResultSortFilter = .newest
    @State private var loadedResults: [SleepVideo] = []
    @State private var currentPageToken: String?
    @State private var isLoadingMoreResults = false
    @State private var hasInitializedResults = false
    @State private var channelHighlights: [SleepVideo] = []
    @State private var channelHighlightName = ""
    @State private var searchChannelID: String? = nil
    @State private var isLoadingChannelHighlights = false

    private let youtubeService = YouTubeService()
    
    var body: some View {
        ZStack {
            CozyTheme.background
                .ignoresSafeArea()
            
            DrowseAmbientBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                header
                
                if filteredResults.isEmpty
                    && channelHighlights.isEmpty
                    && !isLoadingChannelHighlights {
                    emptyResults
                } else {
                    resultsFeed
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: $showingFilters) {
            SearchFiltersSheet(
                duration: selectedDuration,
                uploadDate: selectedUploadDate,
                sort: selectedSort,
                onApply: { duration, uploadDate, sort in
                    selectedDuration = duration
                    selectedUploadDate = uploadDate
                    selectedSort = sort

                    Task {
                        await refreshSearchResults(
                            duration: duration,
                            uploadDate: uploadDate,
                            sort: sort
                        )
                    }
                }
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
        .onAppear {
            guard !hasInitializedResults else { return }

            hasInitializedResults = true
            currentPageToken = nextPageToken

            // Search results should remain visible even if they appeared
            // in a previous search session.
            loadedResults = results

            Task {
                await loadChannelHighlights()
                await loadUntilEnoughResults()
            }
        }
        .onChange(of: selectedDuration) { _, _ in
            Task {
                await loadUntilEnoughResults()
            }
        }
        .onChange(of: selectedUploadDate) { _, _ in
            Task {
                await loadUntilEnoughResults()
            }
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to search")

            Spacer()
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }
    
    private var hasActiveFilters: Bool {
        selectedDuration != .any
        || selectedUploadDate != .any
        || selectedSort != .newest
    }
    
    private var filteredResults: [SleepVideo] {
        var filtered = loadedResults.filter { video in
            // Exclude Shorts-length videos and videos without duration metadata.
            guard let duration = video.durationSeconds,
                  duration > 180 else {
                return false
            }

            let matchesDuration: Bool

            switch selectedDuration {
            case .any:
                matchesDuration = true

            case .short:
                matchesDuration = duration < 240

            case .medium:
                matchesDuration = duration >= 240 && duration <= 1200

            case .long:
                matchesDuration = duration > 1200
            }

            let matchesDate: Bool

            if let cutoff = selectedUploadDate.cutoffDate {
                matchesDate = (video.publishedAt ?? .distantPast) >= cutoff
            } else {
                matchesDate = true
            }
            return matchesDuration && matchesDate
        }

        switch selectedSort {
        case .relevance:
            break

        case .newest:
            filtered.sort {
                ($0.publishedAt ?? .distantPast)
                    > ($1.publishedAt ?? .distantPast)
            }

        case .longest:
            filtered.sort {
                ($0.durationSeconds ?? 0) > ($1.durationSeconds ?? 0)
            }

        case .shortest:
            filtered.sort {
                ($0.durationSeconds ?? Int.max)
                    < ($1.durationSeconds ?? Int.max)
            }
        }

        return filtered
    }
    
    private var filtersButton: some View {
        Button {
            showingFilters = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "slider.horizontal.3")

                Text("Filters")
                    .font(.system(size: 13, weight: .semibold))

                if hasActiveFilters {
                    Circle()
                        .fill(CozyTheme.warmAccent)
                        .frame(width: 6, height: 6)
                }
            }
            .foregroundStyle(
                hasActiveFilters
                ? CozyTheme.warmAccent
                : CozyTheme.textPrimary
            )
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.34, green: 0.25, blue: 0.19)
                                    .opacity(0.52),
                                Color(red: 0.25, green: 0.19, blue: 0.15)
                                    .opacity(0.38)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        CozyTheme.warmAccent.opacity(
                            hasActiveFilters ? 0.34 : 0.15
                        ),
                        lineWidth: 0.8
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search filters")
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
                
                if !channelHighlights.isEmpty || isLoadingChannelHighlights {
                    channelHighlightsSection
                }

                if channelHighlights.isEmpty && !isLoadingChannelHighlights {
                    HStack {
                        Spacer()
                        filtersButton
                    }
                    .padding(.top, -7)
                    .padding(.bottom, -7)
                }

                ForEach(filteredResults) { video in
                    SearchResultVideoCard(
                        video: video,
                        onSelectTab: onSelectTab,
                        store: store
                    )
                    .onAppear {
                        // Request another page when the user reaches the last result.
                        if video.id == filteredResults.last?.id {
                            Task {
                                await loadMoreResults()
                            }
                        }
                    }
                }

                if isLoadingMoreResults {
                    ProgressView()
                        .tint(CozyTheme.warmAccent)
                        .padding(.vertical, 18)
                } else if currentPageToken == nil && !filteredResults.isEmpty {
                    Text("You've reached the end of these results.")
                        .font(.system(size: 11))
                        .foregroundStyle(CozyTheme.textSecondary.opacity(0.65))
                        .padding(.vertical, 20)
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 5)
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .refreshable {
            await refreshSearchResults(
                duration: selectedDuration,
                uploadDate: selectedUploadDate,
                sort: selectedSort
            )
        }
        .scrollIndicators(.hidden)
    }
    
    // MARK: - Channel highlights

    private func normalizedChannelName(_ value: String) -> String {
        value
            .folding(
                options: [.caseInsensitive, .diacriticInsensitive],
                locale: .current
            )
            .filter { $0.isLetter || $0.isNumber }
    }

    @MainActor
    private func loadChannelHighlights() async {
        let normalizedQuery = normalizedChannelName(query)

        guard !normalizedQuery.isEmpty else { return }

        channelHighlights = []
        channelHighlightName = ""
        isLoadingChannelHighlights = true

        defer {
            isLoadingChannelHighlights = false
        }

        do {
            // Search for channels directly, independently of video results.
            let channelResponse = try await youtubeService.searchChannels(
                query: query,
                maxResults: 10
            )

            // Only activate channel mode when the channel name matches
            // the search query exactly (ignoring case and punctuation).
            guard let matchingChannel = channelResponse.items.first(where: {
                normalizedChannelName($0.snippet.channelTitle)
                    == normalizedQuery
            }),
            let channelID = matchingChannel.id.channelId else {
                searchChannelID = nil
                channelHighlights = []
                channelHighlightName = ""
                return
            }

            searchChannelID = channelID
            channelHighlightName = matchingChannel.snippet.channelTitle

            // Fetch the channel's newest uploads, without a one-year limit.
            let response = try await youtubeService.searchVideos(
                query: "",
                maxResults: 50,
                filters: SearchFilters(
                    duration: .any,
                    uploadDate: .any,
                    sort: .newest
                ),
                channelID: channelID
            )

            let videos = await makeSearchVideos(from: response.items)

            // Keep videos longer than three minutes.
            let eligibleVideos = videos.filter {
                ($0.durationSeconds ?? 0) > 180
            }

            // The slider shows the ten newest eligible uploads.
            channelHighlights = Array(eligibleVideos.prefix(10))

            // Important: the main feed now also contains this channel's
            // uploads, rather than the original global search results.
            loadedResults = eligibleVideos
            currentPageToken = response.nextPageToken

        } catch {
            // If channel lookup fails, preserve the original search results.
            searchChannelID = nil
            channelHighlights = []
            channelHighlightName = ""

            print(
                "[Drowse Search] Channel highlights failed: \(error)"
            )
        }
    }
    
    private var channelHighlightsSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            // Channel heading and filters share one row.
            HStack(spacing: 8) {
                Text("RECENT FROM \(channelHighlightName.uppercased())")
                    .font(.system(size: 10, weight: .semibold))
                    .tracking(1.4)
                    .foregroundStyle(CozyTheme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Spacer(minLength: 8)

                filtersButton
            }

            // Horizontally scrolling channel videos.
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 13) {
                    ForEach(channelHighlights) { video in
                        ChannelHighlightCard(
                            video: video,
                            store: store
                        )
                        .frame(width: 225)
                    }

                    if isLoadingChannelHighlights {
                        ProgressView()
                            .tint(CozyTheme.warmAccent)
                            .frame(width: 50, height: 150)
                    }
                }
                .padding(.horizontal, 18)
            }
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, -18)
            .mask {
                LinearGradient(
                    stops: [
                        .init(color: .clear, location: 0.0),
                        .init(color: .black, location: 0.07),
                        .init(color: .black, location: 0.88),
                        .init(color: .clear, location: 1.0)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }

            // Subtle separation between channel highlights and normal results.
            Rectangle()
                .fill(CozyTheme.border.opacity(0.65))
                .frame(height: 0.7)
                .padding(.top, 1)
        }
    }
    
    private func makeAPIFilters(
        duration: ResultDurationFilter,
        uploadDate: ResultDateFilter,
        sort: ResultSortFilter
    ) -> SearchFilters {

        let apiDuration: SearchFilters.Duration

        switch duration {
        case .any:
            apiDuration = .any
        case .short:
            apiDuration = .short
        case .medium:
            apiDuration = .medium
        case .long:
            apiDuration = .long
        }

        let apiUploadDate: SearchFilters.UploadDate

        switch uploadDate {
        case .any:
            apiUploadDate = .any
        case .today:
            apiUploadDate = .today
        case .week:
            apiUploadDate = .week
        case .month:
            apiUploadDate = .month
        case .year:
            apiUploadDate = .year
        }

        let apiSort: SearchFilters.Sort

        switch sort {
        case .newest:
            apiSort = .newest

        case .relevance, .longest, .shortest:
            // Longest and shortest are sorted locally after fetching.
            apiSort = .relevance
        }

        return SearchFilters(
            duration: apiDuration,
            uploadDate: apiUploadDate,
            sort: apiSort
        )
    }
    
    // MARK: - Search pagination

    @MainActor
    private func loadMoreResults() async {
        guard
            !isLoadingMoreResults,
            let pageToken = currentPageToken
        else {
            return
        }

        isLoadingMoreResults = true
        defer {
            isLoadingMoreResults = false
        }

        do {
            let response = try await youtubeService.searchVideos(
                query: searchChannelID == nil ? query : "",
                pageToken: pageToken,
                maxResults: 50,
                filters: makeAPIFilters(
                    duration: selectedDuration,
                    uploadDate: selectedUploadDate,
                    sort: selectedSort
                ),
                channelID: searchChannelID
            )

            let newVideos = await makeSearchVideos(
                from: response.items
            )

            // Avoid duplicates within this search session, but don't
            // suppress videos simply because they appeared in an older search.
            let existingIDs = Set(
                loadedResults.map(\.youtubeID)
            )

            let uniqueVideos = newVideos.filter {
                !existingIDs.contains($0.youtubeID)
            }

            loadedResults.append(contentsOf: uniqueVideos)
            currentPageToken = response.nextPageToken

        } catch {
            print("[Drowse Search Results] Pagination failed: \(error)")
        }
    }

    @MainActor
    private func loadUntilEnoughResults() async {
        // Make a few additional requests if Shorts filtering leaves
        // the initial page with too few usable videos.
        for _ in 0..<3 {
            guard
                filteredResults.count < 12,
                currentPageToken != nil,
                !isLoadingMoreResults
            else {
                break
            }

            await loadMoreResults()
        }
    }

    @MainActor
    private func refreshSearchResults(
        duration: ResultDurationFilter,
        uploadDate: ResultDateFilter,
        sort: ResultSortFilter
    ) async {
        let previousResults = loadedResults

        loadedResults = []
        currentPageToken = nil

        do {
            let response = try await youtubeService.searchVideos(
                query: searchChannelID == nil ? query : "",
                maxResults: 50,
                filters: makeAPIFilters(
                    duration: duration,
                    uploadDate: uploadDate,
                    sort: sort
                ),
                channelID: searchChannelID
            )

            let refreshedVideos = await makeSearchVideos(
                from: response.items
            )

            loadedResults = refreshedVideos.filter {
                ($0.durationSeconds ?? 0) > 180
            }

            currentPageToken = response.nextPageToken

            await loadUntilEnoughResults()

        } catch {
            // Preserve the previous results only if the request itself fails.
            loadedResults = previousResults

            print(
                "[Drowse Search Results] Refresh failed: \(error)"
            )
        }
    }

    @MainActor
    private func makeSearchVideos(
        from items: [YouTubeSearchItem]
    ) async -> [SleepVideo] {
        let videoIDs = items.compactMap {
            $0.id.videoId
        }

        let metadata = (
            try? await youtubeService.fetchMetadata(
                videoIDs: videoIDs
            )
        ) ?? [:]

        return items.compactMap { item -> SleepVideo? in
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

            return SleepVideo(
                id: videoID,
                youtubeID: videoID,
                channel: item.snippet.channelTitle,
                category: .forYou,
                subtitleText: item.snippet.description ?? "",
                accentSymbol: "magnifyingglass",
                customThumbnailURL: thumbnail.flatMap {
                    URL(string: $0.url)
                },
                title: item.snippet.title,
                description: metadata[videoID]?.description
                    ?? item.snippet.description
                    ?? "",
                badgeText: "Search",
                durationSeconds: metadata[videoID]?.durationSeconds,
                publishedAt: metadata[videoID]?.publishedAt,
                channelID: metadata[videoID]?.channelID,
                channelThumbnailURL: metadata[videoID]?.channelThumbnailURL
            )
        }
    }
    
    // MARK: - Empty results
    
    private var emptyResults: some View {
        VStack(spacing: 13) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 42))
                .foregroundStyle(CozyTheme.warmAccent)

            Text(
                loadedResults.isEmpty
                ? "Try searching for something else."
                : "Try changing or clearing your filters."
            )
            .font(.system(size: 14))
            .foregroundStyle(CozyTheme.textSecondary)
            .multilineTextAlignment(.center)

            if isLoadingMoreResults {
                ProgressView()
                    .tint(CozyTheme.warmAccent)
                    .padding(.top, 8)
            } else if currentPageToken == nil {
                Text("You've reached the end of these results.")
                    .font(.system(size: 11))
                    .foregroundStyle(CozyTheme.textSecondary.opacity(0.65))
                    .padding(.top, 8)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 28)
    }
    
    private struct ChannelHighlightCard: View {
        let video: SleepVideo

        @ObservedObject var store: DrowseStore

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    store.openVideo(video)
                } label: {
                    ZStack(alignment: .bottomTrailing) {
                        AsyncImage(url: video.thumbnailURL) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .scaledToFill()

                            case .failure:
                                placeholder

                            case .empty:
                                placeholder
                                    .overlay {
                                        ProgressView()
                                            .tint(CozyTheme.warmAccent)
                                    }

                            @unknown default:
                                placeholder
                            }
                        }
                        .frame(height: 127)
                        .frame(maxWidth: .infinity)
                        .clipped()

                        if let duration = video.durationText {
                            Text(duration)
                                .font(.system(size: 10, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .background(
                                    Color.black.opacity(0.65),
                                    in: RoundedRectangle(cornerRadius: 4)
                                )
                                .padding(7)
                        }
                    }
                    .clipShape(
                        RoundedRectangle(cornerRadius: 12)
                    )
                }
                .buttonStyle(.plain)

                Text(video.title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 5) {
                    Text(video.publishedDateText ?? video.channel)
                        .font(.system(size: 10))
                        .foregroundStyle(CozyTheme.textSecondary)

                    if video.publishedDateText != nil {
                        Circle()
                            .fill(CozyTheme.textSecondary.opacity(0.5))
                            .frame(width: 3, height: 3)

                        Text(video.channel)
                            .font(.system(size: 10))
                            .foregroundStyle(CozyTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var placeholder: some View {
            Rectangle()
                .fill(CozyTheme.elevatedSurface)
                .overlay {
                    Image(systemName: "play.rectangle")
                        .font(.system(size: 28))
                        .foregroundStyle(CozyTheme.warmAccent)
                }
                .frame(height: 127)
        }
    }
    
    // MARK: - Search result video card
    
    private struct SearchResultVideoCard: View {
        let video: SleepVideo
        let onSelectTab: (AppTab) -> Void
        
        @ObservedObject var store: DrowseStore
        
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
    
    fileprivate enum ResultDurationFilter: String, CaseIterable, Identifiable {
        case any = "Any length"
        case short = "Under 4 minutes"
        case medium = "4–20 minutes"
        case long = "Over 20 minutes"
        
        var id: String { rawValue }
    }
    
    fileprivate enum ResultDateFilter: String, CaseIterable, Identifiable {
        case any = "Any time"
        case today = "Today"
        case week = "This week"
        case month = "This month"
        case year = "This year"
        
        var id: String { rawValue }
        
        var cutoffDate: Date? {
            let calendar = Calendar.current
            let now = Date()
            
            switch self {
            case .any:
                return nil
            case .today:
                return calendar.startOfDay(for: now)
            case .week:
                return calendar.date(byAdding: .day, value: -7, to: now)
            case .month:
                return calendar.date(byAdding: .month, value: -1, to: now)
            case .year:
                return calendar.date(byAdding: .year, value: -1, to: now)
            }
        }
    }
    
    fileprivate enum ResultSortFilter: String, CaseIterable, Identifiable {
        case relevance = "Relevance"
        case newest = "Newest first"
        case longest = "Longest first"
        case shortest = "Shortest first"
        
        var id: String { rawValue }
    }

    private struct SearchFiltersSheet: View {
    @Environment(\.dismiss) private var dismiss

    @State private var duration: ResultDurationFilter
    @State private var uploadDate: ResultDateFilter
    @State private var sort: ResultSortFilter
    @State private var expandedFilter: FilterField? = nil

    private enum FilterField: Hashable {
        case duration
        case uploadDate
        case sort
    }

    let onApply: (
        ResultDurationFilter,
        ResultDateFilter,
        ResultSortFilter
    ) -> Void

    init(
        duration: ResultDurationFilter,
        uploadDate: ResultDateFilter,
        sort: ResultSortFilter,
        onApply: @escaping (
            ResultDurationFilter,
            ResultDateFilter,
            ResultSortFilter
        ) -> Void
    ) {
        _duration = State(initialValue: duration)
        _uploadDate = State(initialValue: uploadDate)
        _sort = State(initialValue: sort)
        self.onApply = onApply
    }

        var body: some View {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.17, green: 0.12, blue: 0.095),
                        CozyTheme.background,
                        Color(red: 0.115, green: 0.09, blue: 0.075)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {

                            filterDivider

                            filterRow(
                                title: "Duration",
                                selection: $duration,
                                options: ResultDurationFilter.allCases,
                                field: .duration
                            )

                            filterDivider

                            filterRow(
                                title: "Upload date",
                                selection: $uploadDate,
                                options: ResultDateFilter.allCases,
                                field: .uploadDate
                            )

                            filterDivider

                            filterRow(
                                title: "Sort by",
                                selection: $sort,
                                options: ResultSortFilter.allCases,
                                field: .sort
                            )

                            Button {
                                var transaction = Transaction()
                                transaction.animation = nil

                                withTransaction(transaction) {
                                    duration = .any
                                    uploadDate = .any
                                    sort = .newest
                                    expandedFilter = nil
                                }
                            } label: {
                                Text("Reset filters")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(CozyTheme.warmAccent)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 24)

                            Text("Apply refreshes the search using your selected filters.")
                                .font(.system(size: 11))
                                .foregroundStyle(
                                    CozyTheme.textSecondary.opacity(0.75)
                                )
                                .padding(.top, 12)
                        }
                        .padding(.horizontal, 23)
                        .padding(.top, 16)
                        .padding(.bottom, 30)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .presentationBackground(.clear)
            .preferredColorScheme(.dark)
        }

        private var header: some View {
            HStack {
                Text("Filters")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Spacer()

                Button {
                    onApply(duration, uploadDate, sort)
                    dismiss()
                } label: {
                    Text("Apply")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(minWidth: 96, minHeight: 38)
                        .background {
                            RoundedRectangle(cornerRadius: 11)
                                .fill(
                                    Color(
                                        red: 0.46,
                                        green: 0.31,
                                        blue: 0.22
                                    )
                                    .opacity(0.92)
                                )
                        }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 23)
            .padding(.top, 17)
            .padding(.bottom, 10)
        }

        private var filterDivider: some View {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
                .padding(.vertical, 3)
        }
    
        private func filterRow<Option: RawRepresentable & CaseIterable & Identifiable>(
            title: String,
            selection: Binding<Option>,
            options: Option.AllCases,
            field: FilterField
        ) -> some View
        where
            Option.RawValue == String,
            Option.AllCases: RandomAccessCollection,
            Option.AllCases.Element == Option {

            let isExpanded = expandedFilter == field

            return VStack(spacing: 0) {
                // Main row: title, selected value and arrow.
                Button {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        expandedFilter = isExpanded ? nil : field
                    }
                } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(CozyTheme.textPrimary)

                            Text(selection.wrappedValue.rawValue)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(CozyTheme.warmAccent)
                        }

                        Spacer(minLength: 12)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(CozyTheme.textSecondary.opacity(0.8))
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    }
                    .padding(.vertical, 17)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // Dropdown options.
                if isExpanded {
                    VStack(spacing: 0) {
                        ForEach(options) { option in
                            Button {
                                selection.wrappedValue = option

                                withAnimation(.easeInOut(duration: 0.28)) {
                                    expandedFilter = nil
                                }
                            } label: {
                                HStack {
                                    Text(option.rawValue)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(
                                            selection.wrappedValue.id == option.id
                                                ? CozyTheme.warmAccent
                                                : CozyTheme.textPrimary
                                        )

                                    Spacer()

                                    if selection.wrappedValue.id == option.id {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(CozyTheme.warmAccent)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background {
                        RoundedRectangle(cornerRadius: 11)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.57, green: 0.38, blue: 0.26),
                                        Color(red: 0.39, green: 0.25, blue: 0.18)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 11)
                                    .strokeBorder(
                                        CozyTheme.warmAccent.opacity(0.24),
                                        lineWidth: 0.8
                                    )
                            }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 13)
                            .strokeBorder(
                                CozyTheme.warmAccent.opacity(0.13),
                                lineWidth: 0.8
                            )
                    }
                    .transition(
                        .move(edge: .top).combined(with: .opacity)
                    )
                }
            }
        }
    }
}
