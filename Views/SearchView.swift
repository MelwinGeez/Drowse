//  SearchView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-08.

import SwiftUI

struct SearchView: View {
    @ObservedObject var store: DrowseStore
    let onDismiss: () -> Void

    @FocusState private var searchFocused: Bool

    @State private var searchText = ""
    @State private var results: [SleepVideo] = []
    @State private var isSearching = false
    @State private var hasSubmittedSearch = false
    @State private var errorMessage: String?

    @State private var searchTask: Task<Void, Never>?
    @State private var suggestionTask: Task<Void, Never>?
    @State private var focusTask: Task<Void, Never>?

    @State private var activeQuery = ""
    @State private var nextPageToken: String?
    @State private var isLoadingMoreResults = false
    @State private var isResultsRevealed = false

    @State private var suggestionIndex = 0
    @State private var suggestionVisible = true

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
            StarrySearchBackground()
                .blur(radius: 1.2)
                .overlay(Color.black.opacity(0.10))

            VStack(spacing: 0) {
                navigationHeader
                    .padding(.top, 58)

                searchBar
                    .padding(.top, 18)

                if hasSubmittedSearch {
                    resultsView
                        .padding(.top, 25)
                        .frame(maxHeight: .infinity)

                } else if searchText.isEmpty {
                    idleSuggestions
                        .padding(.top, 28)
                        .frame(maxHeight: .infinity)

                } else {
                    typingPreview
                        .padding(.top, 35)
                        .frame(maxHeight: .infinity)
                }
            }
            .padding(.horizontal, 22)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.black)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea(.container, edges: .all)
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
            searchFocused = false
        }
    }

    // MARK: - Navigation

    private var navigationHeader: some View {
        HStack {
            if hasSubmittedSearch {
                Button {
                    withAnimation(.easeInOut(duration: 0.55)) {
                        hasSubmittedSearch = false
                        results = []
                        errorMessage = nil
                    }

                    searchFocused = true
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 15, weight: .semibold))

                        Text("Back")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(.white.opacity(0.85))
                    .frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Spacer()
                    .frame(width: 60)
            }

            Spacer()

            Button {
                dismissSearch()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(width: 44, height: 44)
                    .background {
                        Circle()
                            .fill(.ultraThinMaterial)
                    }
                    .overlay {
                        Circle()
                            .strokeBorder(
                                .white.opacity(0.20),
                                lineWidth: 0.8
                            )
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close search")
        }
    }

    private func dismissSearch() {
        print("[Drowse Search] Close button tapped")
        print("[Drowse Search] Search text: \(searchText)")
        print("[Drowse Search] Submitted search: \(hasSubmittedSearch)")

        searchTask?.cancel()
        focusTask?.cancel()
        searchFocused = false

        print("[Drowse Search] Calling onDismiss()")
        onDismiss()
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
                            .white.opacity(0.80),
                            Color(
                                red: 0.75,
                                green: 0.78,
                                blue: 1.0
                            ).opacity(0.40),
                            .white.opacity(0.13),
                            .white.opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.1
                )
        }
        .shadow(
            color: Color(
                red: 0.57,
                green: 0.48,
                blue: 0.95
            ).opacity(0.13),
            radius: 25,
            y: 0
        )
    }

    // MARK: - Idle suggestions

    private var idleSuggestions: some View {
        VStack(spacing: 13) {
            Text(suggestions[suggestionIndex])
                .font(.system(size: 19, weight: .regular))
                .foregroundStyle(CozyTheme.textPrimary.opacity(0.94))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(maxWidth: 310)
                .frame(height: 58)
                .opacity(suggestionVisible ? 1 : 0)
                .blur(radius: suggestionVisible ? 0 : 18)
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

    private func startSearch() {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !query.isEmpty else { return }

        searchTask?.cancel()
        searchFocused = false

        withAnimation(.easeInOut(duration: 0.55)) {
            hasSubmittedSearch = true
        }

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
                query: query, maxResults: 50
            )
            guard !Task.isCancelled else { return }
            nextPageToken = response.nextPageToken
            let mappedResults = await makeSearchVideos(from: response.items)
            guard !Task.isCancelled else { return }

            if let requestedDuration = Self.requestedDurationSeconds(in: query) {
                results = mappedResults.sorted { first, second in
                    let a = first.durationSeconds.map { abs($0 - requestedDuration) } ?? Int.max
                    let b = second.durationSeconds.map { abs($0 - requestedDuration) } ?? Int.max
                    return a < b
                }
            } else {
                // Search is explicit intent: do not silently apply the home-feed
                // duration cap to these results.
                results = mappedResults
            }

            withAnimation(.easeOut(duration: 0.85)) {
                isResultsRevealed = true
            }
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }

    @MainActor
    private func makeSearchVideos(from items: [YouTubeSearchItem]) async -> [SleepVideo] {
        let videoIDs = items.compactMap { $0.id.videoId }
        let metadata = (try? await youtubeService.fetchMetadata(videoIDs: videoIDs)) ?? [:]

        return items.compactMap { item -> SleepVideo? in
            guard let videoID = item.id.videoId, !videoID.isEmpty else { return nil }
            let thumbnail = item.snippet.thumbnails.high
                ?? item.snippet.thumbnails.medium
                ?? item.snippet.thumbnails.defaultThumbnail

            return SleepVideo(
                id: videoID,
                youtubeID: videoID,
                title: item.snippet.title,
                channel: item.snippet.channelTitle,
                category: .forYou,
                subtitleText: item.snippet.description ?? "",
                accentSymbol: "magnifyingglass",
                customThumbnailURL: thumbnail.flatMap { URL(string: $0.url) },
                description: metadata[videoID]?.description ?? item.snippet.description ?? "",
                badgeText: "Search",
                durationSeconds: metadata[videoID]?.durationSeconds,
                publishedAt: metadata[videoID]?.publishedAt,
                channelID: metadata[videoID]?.channelID,
                channelThumbnailURL: metadata[videoID]?.channelThumbnailURL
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
            Color(red: 5.0 / 255.0, green: 6.0 / 255.0, blue: 8.0 / 255.0)

            RadialGradient(
                colors: [
                    Color(red: 0.20, green: 0.14, blue: 0.38).opacity(0.20),
                    Color(red: 0.12, green: 0.10, blue: 0.24).opacity(0.08),
                    .clear
                ],
                center: .init(x: 0.72, y: 0.38),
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

                // Slow, painterly horizontal spiral bands inspired by Starry Night.
                for band in 0..<2 {
                    let phase = time * 0.035 + Double(band) * 1.15
                    let yBase = size.height * CGFloat(0.22 + Double(band) * 0.135)
                    let drift = CGFloat(sin(phase)) * size.width * 0.13
                    var swirl = Path()
                    for step in 0...90 {
                        let t = Double(step) / 90
                        let x = CGFloat(t) * size.width
                        let envelope = sin(t * .pi)
                        let wave = sin(t * .pi * 2.2 + phase) * 26
                            + sin(t * .pi * 4.1 - phase * 0.7) * 9
                        let y = CGFloat(yBase) + CGFloat(wave) * CGFloat(envelope)
                            + drift * CGFloat(t - 0.5)
                        if step == 0 {
                            swirl.move(to: CGPoint(x: x, y: y))
                        } else {
                            swirl.addLine(to: CGPoint(x: x, y: y))
                        }
                    }

                    var glow = context
                    glow.addFilter(.blur(radius: 15))
                    glow.stroke(
                        swirl,
                        with: .color(
                            Color(red: 0.55, green: 0.34, blue: 0.19)
                                .opacity(0.018)
                        ),
                        lineWidth: 18
                    )
                    context.stroke(
                        swirl,
                        with: .color(
                            Color(red: 0.67, green: 0.48, blue: 0.31)
                                .opacity(0.025)
                        ),
                        lineWidth: 2.2
                    )
                }

                // Two broad, slowly drifting vortices give the sky
                // a more recognisable Starry Night-style whirl.
                for vortex in 0..<1 {
                    let centerX = size.width * (vortex == 0 ? 0.72 : 0.25)
                    let centerY = size.height * (vortex == 0 ? 0.30 : 0.66)
                    let horizontalDrift = CGFloat(
                        sin(time * 0.028 + Double(vortex) * 2.0)
                    ) * size.width * 0.045

                    for arm in 0..<2 {
                        var spiral = Path()
                        for step in 0...110 {
                            let progress = Double(step) / 110
                            let angle = progress * .pi * 3.2
                                + time * 0.018
                                + Double(arm) * (.pi * 2 / 3)
                            let radius = CGFloat(8) + CGFloat(progress) * min(
                                size.width * 0.20,
                                size.height * 0.18
                            )
                            let x = centerX + horizontalDrift
                                + CGFloat(cos(angle)) * radius
                            let y = centerY
                                + CGFloat(sin(angle)) * radius * 0.56
                            if step == 0 {
                                spiral.move(to: CGPoint(x: x, y: y))
                            } else {
                                spiral.addLine(to: CGPoint(x: x, y: y))
                            }
                        }

                        var glow = context
                        glow.addFilter(.blur(radius: 12))
                        glow.stroke(
                            spiral,
                            with: .color(
                                Color(red: 0.55, green: 0.34, blue: 0.19)
                                    .opacity(0.018)
                            ),
                            lineWidth: 13
                        )
                        context.stroke(
                            spiral,
                            with: .color(
                                Color(red: 0.68, green: 0.49, blue: 0.31)
                                    .opacity(0.028)
                            ),
                            lineWidth: 1.8
                        )
                    }
                }

                // A denser field of independently twinkling stars.
                for index in 0..<95 {
                    let seed = Double(index)
                    let xValue = abs(sin(seed * 127.1) * 43758.5453)
                        .truncatingRemainder(dividingBy: 1)
                    let yValue = abs(sin(seed * 269.5) * 24634.6345)
                        .truncatingRemainder(dividingBy: 1)

                    let drift = CGFloat(sin(time * 0.055 + seed * 0.37)) * 2.2
                    let x = CGFloat(xValue) * size.width + drift
                    let y = CGFloat(yValue) * size.height

                    let wave = (sin(time * (0.28 + seed.truncatingRemainder(dividingBy: 9) * 0.055)
                        + seed * 2.1) + 1) / 2
                    let intensity = 0.08 + wave * 0.24
                    let isFourPoint = index % 18 == 0
                    let tint: Color = index % 11 == 0
                        ? Color(red: 1.0, green: 0.83, blue: 0.66)
                        : .white

                    if isFourPoint {
                        let radius: CGFloat = index % 36 == 0 ? 2.8 : 1.8
                        var star = Path()
                        star.move(to: CGPoint(x: x, y: y - radius * 2.4))
                        star.addLine(to: CGPoint(x: x + radius * 0.25, y: y - radius * 0.25))
                        star.addLine(to: CGPoint(x: x + radius * 2.4, y: y))
                        star.addLine(to: CGPoint(x: x + radius * 0.25, y: y + radius * 0.25))
                        star.addLine(to: CGPoint(x: x, y: y + radius * 2.4))
                        star.addLine(to: CGPoint(x: x - radius * 0.25, y: y + radius * 0.25))
                        star.addLine(to: CGPoint(x: x - radius * 2.4, y: y))
                        star.addLine(to: CGPoint(x: x - radius * 0.25, y: y - radius * 0.25))
                        star.closeSubpath()

                        var glow = context
                        glow.addFilter(.blur(radius: 1.8))
                        glow.fill(star, with: .color(tint.opacity(intensity * 0.42)))
                        context.fill(star, with: .color(tint.opacity(intensity)))
                    } else {
                        let radius: CGFloat = index % 4 == 0 ? 1.0 : 0.65
                        let dot = Path(
                            ellipseIn: CGRect(
                                x: x - radius,
                                y: y - radius,
                                width: radius * 2,
                                height: radius * 2
                            )
                        )
                        context.fill(dot, with: .color(tint.opacity(intensity)))
                    }
                }
            }
        }
        .ignoresSafeArea()
    }
}
