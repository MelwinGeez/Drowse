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
    @State private var previewTask: Task<Void, Never>?
    @State private var suggestionTask: Task<Void, Never>?
    @State private var focusTask: Task<Void, Never>?

    @State private var isPreviewBlurred = true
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
        .onAppear {
            startSuggestionRotation()

            focusTask?.cancel()
            focusTask = Task {
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                searchFocused = true
            }
        }
        .onChange(of: searchText) { _, newValue in
            guard !hasSubmittedSearch else { return }

            isPreviewBlurred = true
            previewTask?.cancel()

            guard !newValue.isEmpty else { return }

            previewTask = Task {
                try? await Task.sleep(for: .milliseconds(550))

                guard !Task.isCancelled else { return }

                withAnimation(.easeOut(duration: 0.85)) {
                    isPreviewBlurred = false
                }
            }
        }
        .onDisappear {
            searchTask?.cancel()
            previewTask?.cancel()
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
        searchTask?.cancel()
        previewTask?.cancel()
        focusTask?.cancel()
        searchFocused = false
        onDismiss()
    }

    // MARK: - Search field

    private var searchBar: some View {
        HStack(spacing: 14) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(.white.opacity(0.9))

            TextField(
                "Search Drowse",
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
            Text("A little inspiration")
                .font(.system(size: 10, weight: .semibold))
                .tracking(2.2)
                .foregroundStyle(.white.opacity(0.36))

            Text(suggestions[suggestionIndex])
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(
                    CozyTheme.textPrimary.opacity(0.78)
                )
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .frame(maxWidth: 310)
                .opacity(suggestionVisible ? 1 : 0)
                .blur(radius: suggestionVisible ? 0 : 5)
                .animation(
                    .easeInOut(duration: 1.25),
                    value: suggestionVisible
                )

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

                // Complete the outgoing fade before changing the sentence.
                withAnimation(.easeInOut(duration: 0.7)) {
                    suggestionVisible = false
                }

                do {
                    try await Task.sleep(for: .milliseconds(740))
                } catch {
                    return
                }

                guard !Task.isCancelled else { return }
                guard searchText.isEmpty, !hasSubmittedSearch else {
                    suggestionVisible = true
                    continue
                }

                suggestionIndex = (suggestionIndex + 1) % suggestions.count

                withAnimation(.easeInOut(duration: 0.9)) {
                    suggestionVisible = true
                }
            }
        }
    }

    // MARK: - Typing preview

    private var typingPreview: some View {
        VStack(spacing: 14) {
            Text(searchText)
                .font(.system(size: 30, weight: .light))
                .tracking(-0.7)
                .foregroundStyle(
                    CozyTheme.textPrimary.opacity(0.92)
                )
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 340)
                .blur(radius: isPreviewBlurred ? 9 : 0)
                .opacity(isPreviewBlurred ? 0.45 : 1)
                .animation(
                    .easeOut(duration: 0.85),
                    value: isPreviewBlurred
                )

            Text("Press search when you're ready")
                .font(.system(size: 11, weight: .medium))
                .tracking(0.5)
                .foregroundStyle(.white.opacity(0.35))
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Results

    @ViewBuilder
    private var resultsView: some View {
        if isSearching {
            VStack(spacing: 13) {
                ProgressView()
                    .tint(CozyTheme.warmAccent)

                Text("Finding something peaceful...")
                    .font(.system(size: 13))
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if let errorMessage {
            ContentUnavailableView(
                "Search failed",
                systemImage: "wifi.exclamationmark",
                description: Text(errorMessage)
            )
            .foregroundStyle(CozyTheme.textPrimary)

        } else if results.isEmpty {
            ContentUnavailableView(
                "No videos found",
                systemImage: "sparkle.magnifyingglass",
                description: Text("Try another search.")
            )
            .foregroundStyle(CozyTheme.textPrimary)

        } else {
            ScrollView {
                LazyVStack(spacing: 17) {
                    ForEach(results) { video in
                        Button {
                            searchFocused = false
                            searchTask?.cancel()

                            onDismiss()

                            DispatchQueue.main.asyncAfter(
                                deadline: .now() + 0.55
                            ) {
                                store.openVideo(video)
                            }
                        } label: {
                            searchResultRow(video)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 35)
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
        previewTask?.cancel()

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
        errorMessage = nil
        results = []

        defer {
            isSearching = false
        }

        do {
            let response = try await youtubeService.searchVideos(
                query: query
            )

            guard !Task.isCancelled else { return }

            let videoIDs = response.items.compactMap { $0.id.videoId }
            let metadata = (try? await youtubeService.fetchMetadata(
                videoIDs: videoIDs
            )) ?? [:]

            guard !Task.isCancelled else { return }

            let mappedResults = response.items.compactMap { item -> SleepVideo? in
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
                    title: item.snippet.title,
                    channel: item.snippet.channelTitle,
                    category: .forYou,
                    subtitleText: item.snippet.description ?? "",
                    accentSymbol: "magnifyingglass",
                    customThumbnailURL: thumbnail.flatMap {
                        URL(string: $0.url)
                    },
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

            let requestedDuration = Self.requestedDurationSeconds(in: query)

            if let requestedDuration {
                let lowerBound = Int(Double(requestedDuration) * 0.70)
                let upperBound = Int(Double(requestedDuration) * 1.45)
                let matching = mappedResults.filter { video in
                    guard let duration = video.durationSeconds else {
                        return false
                    }
                    return duration >= lowerBound && duration <= upperBound
                }

                // If YouTube's result set has no close duration matches,
                // keep relevant results but put the closest durations first.
                results = matching.isEmpty
                    ? mappedResults.sorted { first, second in
                        switch (first.durationSeconds, second.durationSeconds) {
                        case let (a?, b?):
                            return abs(a - requestedDuration) < abs(b - requestedDuration)
                        case (_?, nil):
                            return true
                        case (nil, _?):
                            return false
                        case (nil, nil):
                            return false
                        }
                    }
                    : matching
            } else {
                let limit = store.maximumFeedDurationSeconds
                results = mappedResults.filter { video in
                    guard limit > 0,
                          let duration = video.durationSeconds else {
                        return true
                    }
                    return duration <= limit
                }
            }

        } catch {
            guard !Task.isCancelled else { return }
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
            Color(red: 8 / 255, green: 8 / 255, blue: 18 / 255)

            RadialGradient(
                colors: [
                    Color(red: 0.34, green: 0.24, blue: 0.58).opacity(0.34),
                    Color(red: 0.19, green: 0.15, blue: 0.38).opacity(0.15),
                    .clear
                ],
                center: .init(x: 0.48, y: 0.42),
                startRadius: 4,
                endRadius: 520
            )

            RadialGradient(
                colors: [
                    Color(red: 0.42, green: 0.30, blue: 0.68).opacity(0.16),
                    .clear
                ],
                center: .init(x: 0.95, y: 0.18),
                startRadius: 0,
                endRadius: 360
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
                for band in 0..<5 {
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
                            Color(red: 0.54, green: 0.43, blue: 0.82)
                                .opacity(0.045)
                        ),
                        lineWidth: 18
                    )
                    context.stroke(
                        swirl,
                        with: .color(
                            Color(red: 0.68, green: 0.58, blue: 0.94)
                                .opacity(0.075)
                        ),
                        lineWidth: 2.2
                    )
                }

                // Two broad, slowly drifting vortices give the sky
                // a more recognisable Starry Night-style whirl.
                for vortex in 0..<2 {
                    let centerX = size.width * (vortex == 0 ? 0.72 : 0.25)
                    let centerY = size.height * (vortex == 0 ? 0.30 : 0.66)
                    let horizontalDrift = CGFloat(
                        sin(time * 0.028 + Double(vortex) * 2.0)
                    ) * size.width * 0.045

                    for arm in 0..<3 {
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
                                Color(red: 0.60, green: 0.48, blue: 0.88)
                                    .opacity(0.055)
                            ),
                            lineWidth: 13
                        )
                        context.stroke(
                            spiral,
                            with: .color(
                                Color(red: 0.72, green: 0.63, blue: 0.98)
                                    .opacity(0.10)
                            ),
                            lineWidth: 1.8
                        )
                    }
                }

                // A denser field of independently twinkling stars.
                for index in 0..<520 {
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
                    let intensity = 0.30 + wave * 0.66
                    let isFourPoint = index % 8 == 0
                    let tint: Color = index % 9 == 0
                        ? Color(red: 0.82, green: 0.76, blue: 1.0)
                        : .white

                    if isFourPoint {
                        let radius: CGFloat = index % 24 == 0 ? 4.4 : 2.8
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
                        glow.addFilter(.blur(radius: 3.2))
                        glow.fill(star, with: .color(tint.opacity(intensity * 0.42)))
                        context.fill(star, with: .color(tint.opacity(intensity)))
                    } else {
                        let radius: CGFloat = index % 4 == 0 ? 1.35 : 0.85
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
