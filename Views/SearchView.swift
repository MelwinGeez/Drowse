//  SearchView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-08.

import SwiftUI

struct SearchView: View {
    @ObservedObject var store: DrowseStore
    
    @Binding var searchText: String
    
    let onDismiss: () -> Void
    let onSearchResults: ([SleepVideo], String, String?) -> Void

    @FocusState private var searchFocused: Bool
    @StateObject private var voiceSearch = VoiceSearchService()

    @State private var results: [SleepVideo] = []
    @State private var isSearching = false
    @State private var hasSubmittedSearch = false
    @State private var errorMessage: String?

    @State private var searchTask: Task<Void, Never>?
    @State private var voiceSearchDebounceTask: Task<Void, Never>?
    @State private var suggestionTask: Task<Void, Never>?
    @State private var focusTask: Task<Void, Never>?
    @State private var searchNextPageToken: String? = nil

    @State private var activeQuery = ""
    @State private var nextPageToken: String?
    @State private var isLoadingMoreResults = false
    @State private var isResultsRevealed = false

    @State private var suggestionIndex = 0
    @State private var suggestionVisible = true
    @State private var liveSuggestions: [String] = []
    @State private var autocompleteTask: Task<Void, Never>?

    private let suggestionService = YouTubeSuggestionService()

    private let youtubeService = YouTubeService()

    private let suggestions = [
        "Rain falling on a cabin roof",
        "A peaceful world to explore",
        "Soft ocean waves at night",
        "A quiet gaming longplay",
        "A fireplace on a rainy evening",
        "Gentle sounds of distant thunder",
        "A journey through outer space",
        "A story to drift off to"
    ]

    var body: some View {
        ZStack {
            // Existing starry background.
            StarrySearchBackground()
                .blur(radius: 1.2)
                .overlay(Color.black.opacity(0.10))

            // Soft toffee glow, brightest behind the central suggestion.
            GeometryReader { geometry in
                RadialGradient(
                    stops: [
                        .init(
                            color: Color(
                                red: 0.40,
                                green: 0.25,
                                blue: 0.16
                            ).opacity(0.62),
                            location: 0
                        ),
                        .init(
                            color: Color(
                                red: 0.29,
                                green: 0.19,
                                blue: 0.13
                            ).opacity(0.42),
                            location: 0.42
                        ),
                        .init(
                            color: CozyTheme.background.opacity(0.12),
                            location: 1
                        )
                    ],
                    center: UnitPoint(x: 0.5, y: 0.50),
                    startRadius: 8,
                    endRadius: 440
                )
                .frame(
                    width: geometry.size.width,
                    height: geometry.size.height
                )
            }
            .ignoresSafeArea(.keyboard)
            .allowsHitTesting(false)

            VStack(spacing: 0) {
                navigationHeader
                    .padding(.top, 58)

                searchBar
                    .padding(.top, 18)

                if !liveSuggestions.isEmpty {
                    autocompleteSuggestions
                        .padding(.top, 22)
                        .frame(maxHeight: .infinity, alignment: .top)

                } else if !searchText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty {
                    typingPreview
                        .padding(.top, 35)
                        .frame(maxHeight: .infinity)

                } else {
                    Color.clear
                        .frame(maxHeight: .infinity)
                }
            }
            .padding(.horizontal, 22)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            
            if searchText.trimmingCharacters(
                in: .whitespacesAndNewlines
            ).isEmpty && liveSuggestions.isEmpty && !hasSubmittedSearch {
                GeometryReader { geometry in
                    idleSuggestions
                        .frame(
                            width: min(340, geometry.size.width - 44),
                            height: 190
                        )
                        .position(
                            x: geometry.size.width / 2,
                            y: UIScreen.main.bounds.midY
                        )
                }
                .ignoresSafeArea(.keyboard, edges: .all)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .allowsHitTesting(false)
                .transition(.opacity)
            }
        }
        .background(CozyTheme.background)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.container, edges: .all)
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .preferredColorScheme(.dark)
        .background {
            GeometryReader { geometry in
                Color.clear
                    .onAppear {
                        print(
                            """
                            [Drowse Search] Appeared.
                            Size: \(geometry.size)
                            """
                        )
                    }
                    .onChange(of: geometry.size) { oldSize, newSize in
                        print(
                            """
                            [Drowse Search] SIZE CHANGED
                            Old: \(oldSize)
                            New: \(newSize)
                            """
                        )
                    }
            }
        }
        .onAppear {
            startSuggestionRotation()

            focusTask?.cancel()
            focusTask = Task {
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                searchFocused = true
            }
        }
        .onDisappear {
            print("[Drowse Search] onDisappear fired")
            searchTask?.cancel()
            suggestionTask?.cancel()
            focusTask?.cancel()
            autocompleteTask?.cancel()
            searchFocused = false
            voiceSearch.stopRecording()
            voiceSearchDebounceTask?.cancel()
        }
        .onChange(of: searchText) { _, newValue in
            updateAutocomplete(for: newValue)
        }
        .onChange(of: voiceSearch.transcribedText) { _, transcript in
            guard !transcript.isEmpty else { return }

            searchText = transcript

            // Every new transcription update restarts the silence timer.
            voiceSearchDebounceTask?.cancel()

            let capturedTranscript = transcript

            voiceSearchDebounceTask = Task {
                do {
                    // Wait until the user has stopped speaking.
                    try await Task.sleep(for: .milliseconds(1400))
                } catch {
                    return
                }

                guard !Task.isCancelled,
                      voiceSearch.isRecording,
                      voiceSearch.transcribedText == capturedTranscript else {
                    return
                }

                finishVoiceSearch()
            }
        }
    }
    
    // MARK: - YouTube autocomplete

    private var autocompleteSuggestions: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(liveSuggestions, id: \.self) { suggestion in
                Button {
                    autocompleteTask?.cancel()
                    searchFocused = false
                    searchText = suggestion
                    liveSuggestions = []
                    startSearch()
                } label: {
                    HStack(spacing: 13) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 14, weight: .regular))
                            .foregroundStyle(CozyTheme.warmAccent.opacity(0.8))

                        Text(suggestion)
                            .font(.system(size: 15, weight: .medium, design: .rounded))
                            .foregroundStyle(CozyTheme.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        Image(systemName: "arrow.up.left")
                            .font(.system(size: 11))
                            .foregroundStyle(CozyTheme.textSecondary.opacity(0.6))
                    }
                    .padding(.vertical, 15)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Rectangle()
                    .fill(Color.white.opacity(0.07))
                    .frame(height: 1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 5)
    }

    private func updateAutocomplete(for text: String) {
        autocompleteTask?.cancel()

        guard !voiceSearch.isRecording else {
            liveSuggestions = []
            return
        }

        let query = text.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        autocompleteTask = Task {
            do {
                // Wait briefly so we don't request suggestions for every keystroke.
                try await Task.sleep(for: .milliseconds(300))

                guard !Task.isCancelled else { return }

                let suggestions = try await suggestionService.fetchSuggestions(
                    for: query
                )

                guard !Task.isCancelled else { return }

                // Ignore responses for text that has since changed.
                guard searchText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ) == query else {
                    return
                }

                liveSuggestions = suggestions

            } catch {
                guard !Task.isCancelled else { return }
                liveSuggestions = []
            }
        }
    }

    // MARK: - Navigation

    private var navigationHeader: some View {
        HStack {
            Button(action: dismissSearch) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back")

            Spacer()
        }
    }

    private func dismissSearch() {
        searchTask?.cancel()
        autocompleteTask?.cancel()
        focusTask?.cancel()

        searchFocused = false
        liveSuggestions = []
        results = []
        errorMessage = nil
        hasSubmittedSearch = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) {
            onDismiss()
        }
    }

    // MARK: - Search field

    private var searchBar: some View {
        HStack(spacing: 14) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))

            TextField(
                "Drowse Search",
                text: $searchText
            )
            .font(.system(size: 17, weight: .medium))
            .foregroundStyle(CozyTheme.textPrimary)
            .tint(.white)
            .focused($searchFocused)
            .submitLabel(.search)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .onSubmit {
                startSearch()
            }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    results = []
                    errorMessage = nil
                    hasSubmittedSearch = false
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .buttonStyle(.plain)
            }
            Button {
                if voiceSearch.isRecording {
                    // Manually tapping the microphone again submits the transcript.
                    finishVoiceSearch()
                } else {
                    voiceSearchDebounceTask?.cancel()
                    liveSuggestions = []
                    searchFocused = false

                    Task {
                        await voiceSearch.startRecording()
                    }
                }
            } label: {
                Image(
                    systemName: voiceSearch.isRecording
                        ? "stop.fill"
                        : "mic.fill"
                )
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(
                    voiceSearch.isRecording
                        ? CozyTheme.warmAccent
                        : CozyTheme.textPrimary.opacity(0.85)
                )
                .frame(width: 34, height: 34)
                .background {
                    Circle()
                        .fill(
                            CozyTheme.warmAccent.opacity(
                                voiceSearch.isRecording ? 0.22 : 0.10
                            )
                        )
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                voiceSearch.isRecording
                    ? "Stop voice search"
                    : "Start voice search"
            )
        }
        .padding(.horizontal, 23)
        .frame(height: 70)
        .background {
            Capsule()
                .fill(.white.opacity(0.045))
                .overlay {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.10),
                                    .clear,
                                    Color(
                                        red: 0.72,
                                        green: 0.76,
                                        blue: 1.0
                                    ).opacity(0.045)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
        }
        .overlay {
            Capsule()
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            CozyTheme.warmAccent.opacity(0.78),
                            CozyTheme.warmAccent.opacity(0.34),
                            Color.white.opacity(0.13),
                            CozyTheme.warmAccent.opacity(0.48)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .shadow(
            color: CozyTheme.warmAccent.opacity(0.19),
            radius: 28,
            y: 2
        )
    }

    // MARK: - Idle suggestions

    private var idleSuggestions: some View {
        VStack {
            Spacer(minLength: 0)

            Text(suggestions[suggestionIndex])
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(CozyTheme.textPrimary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(maxWidth: 310)
                .frame(height: 64)
                .opacity(suggestionVisible ? 1 : 0)
                .blur(radius: suggestionVisible ? 0 : 18)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }

    private func startSuggestionRotation() {
        suggestionTask?.cancel()
        suggestionTask = Task {
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(5))
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                guard searchText.isEmpty, !hasSubmittedSearch else {
                    continue
                }

                // Fade and heavily blur the old sentence.
                withAnimation(.easeInOut(duration: 0.85)) {
                    suggestionVisible = false
                }

                do {
                    try await Task.sleep(for: .milliseconds(900))
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                guard searchText.isEmpty, !hasSubmittedSearch else {
                    suggestionVisible = true
                    continue
                }

                // Change the text only after it has completely disappeared.
                suggestionIndex = (suggestionIndex + 1) % suggestions.count

                // Reveal the new sentence.
                withAnimation(.easeInOut(duration: 1.0)) {
                    suggestionVisible = true
                }
            }
        }
    }

    // MARK: - Live search suggestions

    private var typingPreview: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkle.magnifyingglass")
                .font(.system(size: 22, weight: .light))
                .foregroundStyle(CozyTheme.warmAccent.opacity(0.75))

            Text("Find your next quiet moment")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(CozyTheme.textPrimary.opacity(0.85))

            Text("Search for a video, creator, game or sound.")
                .font(.system(size: 12))
                .foregroundStyle(CozyTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 12)
    }

    // MARK: - Search feed

    @ViewBuilder
    private var resultsView: some View {
        if results.isEmpty && isSearching {
            VStack(spacing: 18) {
                ProgressView().tint(CozyTheme.warmAccent).scaleEffect(1.05)
                Text("Finding something peaceful...")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(CozyTheme.textSecondary)
                VStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 15)
                            .fill(.white.opacity(0.055))
                            .aspectRatio(16 / 9, contentMode: .fit)
                    }
                }
                .blur(radius: 7)
                .opacity(0.55)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorMessage, results.isEmpty {
            ContentUnavailableView(
                "Search failed", systemImage: "wifi.exclamationmark",
                description: Text(errorMessage)
            )
            .foregroundStyle(CozyTheme.textPrimary)
        } else if results.isEmpty {
            ContentUnavailableView(
                "No videos found", systemImage: "sparkle.magnifyingglass",
                description: Text("Try another search.")
            )
            .foregroundStyle(CozyTheme.textPrimary)
        } else {
            ScrollView {
                LazyVStack(spacing: 19) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("SEARCH RESULTS")
                            .font(.system(size: 10, weight: .semibold))
                            .tracking(2)
                            .foregroundStyle(CozyTheme.warmAccent)
                        Text(activeQuery)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(CozyTheme.textPrimary)
                            .lineLimit(2)
                        Text("Videos matching your search")
                            .font(.system(size: 12))
                            .foregroundStyle(CozyTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.bottom, 3)

                    ForEach(results) { video in
                        Button {
                            searchFocused = false
                            searchTask?.cancel()
                            onDismiss()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                                store.openVideo(video)
                            }
                        } label: {
                            searchResultRow(video)
                        }
                        .buttonStyle(.plain)
                        .onAppear {
                            if video.id == results.last?.id {
                                Task { await loadMoreResults() }
                            }
                        }
                        .alert(
                            "Voice search",
                            isPresented: $voiceSearch.showErrorAlert
                        ) {
                            Button("OK", role: .cancel) {
                                voiceSearch.showErrorAlert = false
                            }
                        } message: {
                            Text(
                                voiceSearch.errorMessage
                                    ?? "Voice search couldn't start."
                            )
                        }
                    }

                    if isLoadingMoreResults {
                        ProgressView().tint(CozyTheme.warmAccent).padding(.vertical, 18)
                    } else if nextPageToken == nil {
                        Text("You've reached the end of these results.")
                            .font(.system(size: 11))
                            .foregroundStyle(CozyTheme.textSecondary.opacity(0.65))
                            .padding(.vertical, 20)
                    }
                }
                .padding(.bottom, 35)
                .blur(radius: isResultsRevealed ? 0 : 11)
                .opacity(isResultsRevealed ? 1 : 0.35)
                .animation(.easeOut(duration: 0.85), value: isResultsRevealed)
            }
            .scrollIndicators(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func searchResultRow(_ video: SleepVideo) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            AsyncImage(url: video.thumbnailURL) { phase in
                switch phase {
                case .success(let image):
                    image.resizable().scaledToFill()
                case .failure, .empty:
                    CozyTheme.elevatedSurface
                        .overlay {
                            Image(systemName: "moon.stars")
                                .font(.system(size: 28))
                                .foregroundStyle(CozyTheme.warmAccent)
                        }
                @unknown default:
                    CozyTheme.elevatedSurface
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(16 / 9, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 15))

            HStack(alignment: .top, spacing: 10) {
                Circle()
                    .fill(CozyTheme.elevatedSurface)
                    .frame(width: 34, height: 34)
                    .overlay {
                        Text(String(video.channel.prefix(1)).uppercased())
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(CozyTheme.textPrimary)
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(video.title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 6) {
                        Text(video.channel)
                        if let duration = video.durationText {
                            Text("·")
                            Text(duration)
                        }
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(CozyTheme.textSecondary)
                    .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
        }
        .contentShape(Rectangle())
    }

    // MARK: - Search action
    
    private func finishVoiceSearch() {
        voiceSearchDebounceTask?.cancel()
        voiceSearchDebounceTask = nil

        let query = voiceSearch.transcribedText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        voiceSearch.stopRecording()

        guard !query.isEmpty else { return }

        searchText = query
        liveSuggestions = []
        autocompleteTask?.cancel()
        searchFocused = false

        startSearch()
    }

    private func startSearch() {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !query.isEmpty else { return }

        searchTask?.cancel()
        searchFocused = false

        searchTask = Task {
            await performSearch(query: query)
        }
    }

    @MainActor
    private func performSearch(query: String) async {
        isSearching = true
        isResultsRevealed = false
        errorMessage = nil
        results = []
        nextPageToken = nil
        activeQuery = query
        defer { isSearching = false }

        do {
            let response = try await youtubeService.searchVideos(
                query: query,
                maxResults: 50,
                filters: SearchFilters(sort: .newest)
            )

            guard !Task.isCancelled else { return }

            nextPageToken = response.nextPageToken

            let mappedResults = await makeSearchVideos(from: response.items)

            guard !Task.isCancelled else { return }

            // Sort by the requested duration when the query includes one.
            // Otherwise, preserve YouTube's original result order.
            let finalResults: [SleepVideo]

            if let requestedDuration = Self.requestedDurationSeconds(in: query) {
                finalResults = mappedResults.sorted { first, second in
                    let a = first.durationSeconds.map {
                        abs($0 - requestedDuration)
                    } ?? Int.max

                    let b = second.durationSeconds.map {
                        abs($0 - requestedDuration)
                    } ?? Int.max

                    return a < b
                }
            } else {
                finalResults = mappedResults
            }

            guard !Task.isCancelled else { return }

            // Send the completed results to the independent results page.
            onSearchResults(finalResults, query, nextPageToken)

        } catch {
            guard !Task.isCancelled else { return }

            errorMessage = error.localizedDescription
            isSearching = false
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

            let videoMetadata = metadata[videoID]

            // If both responses provide channel IDs, they must agree.
            // Otherwise discard the inconsistent result.
            if let searchChannelID = item.snippet.channelId,
               let metadataChannelID = videoMetadata?.channelID,
               searchChannelID != metadataChannelID {
                print(
                    "[Drowse Search] Rejected inconsistent channel metadata for \(videoID)"
                )
                return nil
            }

            let thumbnail =
                item.snippet.thumbnails.high
                ?? item.snippet.thumbnails.medium
                ?? item.snippet.thumbnails.defaultThumbnail

            let verifiedChannelName =
                videoMetadata?.channelTitle?
                    .trimmingCharacters(in: .whitespacesAndNewlines)

            let channelName: String

            if let verifiedChannelName,
               !verifiedChannelName.isEmpty {
                channelName = verifiedChannelName
            } else {
                channelName = item.snippet.channelTitle
            }

            return SleepVideo(
                id: videoID,
                youtubeID: videoID,
                channel: channelName,
                category: .forYou,
                subtitleText: item.snippet.description ?? "",
                accentSymbol: "magnifyingglass",
                customThumbnailURL: thumbnail.flatMap {
                    URL(string: $0.url)
                },
                title: item.snippet.title,
                description: videoMetadata?.description
                    ?? item.snippet.description
                    ?? "",
                badgeText: "Search",
                durationSeconds: videoMetadata?.durationSeconds,
                publishedAt: videoMetadata?.publishedAt,
                channelID: videoMetadata?.channelID
                    ?? item.snippet.channelId,
                channelThumbnailURL:
                    videoMetadata?.channelThumbnailURL
            )
        }
    }
    
    @MainActor
    private func makeChannelVideos(
        from items: [YouTubePlaylistItem],
        channelID: String
    ) async -> [SleepVideo] {

        let videoIDs = items.compactMap {
            $0.contentDetails?.videoId
                ?? $0.snippet.resourceId?.videoId
        }

        guard !videoIDs.isEmpty else {
            return []
        }

        let metadata = (
            try? await youtubeService.fetchMetadata(
                videoIDs: videoIDs
            )
        ) ?? [:]

        return items.compactMap { item -> SleepVideo? in

            guard
                let videoID =
                    item.contentDetails?.videoId
                    ?? item.snippet.resourceId?.videoId,

                let videoMetadata = metadata[videoID],

                // The video's own metadata must confirm the channel.
                videoMetadata.channelID == channelID,

                let actualChannelName = videoMetadata.channelTitle?
                    .trimmingCharacters(in: .whitespacesAndNewlines),
                !actualChannelName.isEmpty,

                let duration = videoMetadata.durationSeconds,
                duration > 180
            else {
                return nil
            }

            let thumbnail =
                item.snippet.thumbnails?.high
                ?? item.snippet.thumbnails?.medium
                ?? item.snippet.thumbnails?.defaultThumbnail

            return SleepVideo(
                id: videoID,
                youtubeID: videoID,
                channel: actualChannelName,
                category: .forYou,
                subtitleText: item.snippet.description ?? "",
                accentSymbol: "magnifyingglass",
                customThumbnailURL: thumbnail.flatMap {
                    URL(string: $0.url)
                },
                title: item.snippet.title,
                description: videoMetadata.description
                    ?? item.snippet.description
                    ?? "",
                badgeText: "Search",
                durationSeconds: duration,
                publishedAt: videoMetadata.publishedAt,
                channelID: videoMetadata.channelID,
                channelThumbnailURL: videoMetadata.channelThumbnailURL
            )
        }
    }

    @MainActor
    private func loadMoreResults() async {
        guard !isLoadingMoreResults, !isSearching,
              let pageToken = nextPageToken, !activeQuery.isEmpty else { return }

        isLoadingMoreResults = true
        defer { isLoadingMoreResults = false }

        do {
            let response = try await youtubeService.searchVideos(
                query: activeQuery, pageToken: pageToken, maxResults: 50
            )
            guard !Task.isCancelled else { return }
            let newVideos = await makeSearchVideos(from: response.items)
            guard !Task.isCancelled else { return }

            let existingIDs = Set(results.map(\.youtubeID))
            let uniqueVideos = newVideos.filter { !existingIDs.contains($0.youtubeID) }

            withAnimation(.easeOut(duration: 0.65)) {
                results.append(contentsOf: uniqueVideos)
                nextPageToken = response.nextPageToken
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private static func requestedDurationSeconds(in query: String) -> Int? {
        let pattern = #"(?i)(\d+(?:\.\d+)?)\s*(hours?|hrs?|h|minutes?|mins?|m)\b"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return nil
        }

        let range = NSRange(query.startIndex..<query.endIndex, in: query)
        guard let match = regex.firstMatch(in: query, range: range),
              let numberRange = Range(match.range(at: 1), in: query),
              let unitRange = Range(match.range(at: 2), in: query),
              let amount = Double(query[numberRange]) else {
            return nil
        }

        let unit = query[unitRange].lowercased()
        let multiplier = ["h", "hr", "hrs", "hour", "hours"].contains(unit)
            ? 3600.0
            : 60.0
        return Int(amount * multiplier)
    }
}

// MARK: - Starry background

private struct StarrySearchBackground: View {
    var body: some View {
        ZStack {
            CozyTheme.background

            RadialGradient(
                colors: [
                    CozyTheme.warmAccent.opacity(0.17),
                    CozyTheme.warmAccent.opacity(0.07),
                    .clear
                ],
                center: UnitPoint(x: 0.72, y: 0.38),
                startRadius: 10,
                endRadius: 470
            )

            TwinklingStars()
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

private struct TwinklingStars: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate

                // MARK: - Five layered sine waves

                let waveCount = 5
                let steps = 240

                for waveIndex in 0..<waveCount {
                    let index = Double(waveIndex)

                    // Evenly distribute the waves vertically.
                    let centerY = size.height * CGFloat(0.23 + index * 0.105)

                    // Keep every wave mathematically smooth.
                    let amplitude = size.height * 0.035
                    let cycles = 1.0

                    // Slow movement with a slightly different phase per wave.
                    let phase = time * 0.035 + index * 0.85

                    var wavePath = Path()

                    for step in 0...steps {
                        let progress = Double(step) / Double(steps)

                        let x = CGFloat(progress) * size.width
                        let angle = progress * .pi * 2 * cycles + phase

                        let y = centerY
                            + CGFloat(sin(angle)) * amplitude

                        let point = CGPoint(x: x, y: y)

                        if step == 0 {
                            wavePath.move(to: point)
                        } else {
                            wavePath.addLine(to: point)
                        }
                    }

                    // Background waves are softer; foreground waves
                    // are slightly more visible to suggest depth.
                    let opacity = 0.105 + Double(waveIndex) * 0.022

                    // Soft atmospheric glow.
                    var glow = context
                    glow.addFilter(.blur(radius: 20))
                    glow.stroke(
                        wavePath,
                        with: .color(
                            CozyTheme.warmAccent.opacity(opacity * 0.65)
                        ),
                        style: StrokeStyle(
                            lineWidth: 22,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )

                    // Fine, smooth wave line.
                    context.stroke(
                        wavePath,
                        with: .color(
                            CozyTheme.warmAccent.opacity(opacity)
                        ),
                        style: StrokeStyle(
                            lineWidth: 2.2,
                            lineCap: .round,
                            lineJoin: .round
                        )
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
}
