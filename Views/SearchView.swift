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
        .ignoresSafeArea(edges: .top)
        .preferredColorScheme(.dark)
        .onAppear {
            startSuggestionRotation()

            Task {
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
                .animation(
                    .easeInOut(duration: 1.25),
                    value: suggestionIndex
                )
        }
        .frame(maxWidth: .infinity)
    }

    private func startSuggestionRotation() {
        Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(5))

                guard !Task.isCancelled else { return }
                guard searchText.isEmpty, !hasSubmittedSearch else {
                    continue
                }

                withAnimation(.easeInOut(duration: 1.25)) {
                    suggestionVisible = false
                }

                try? await Task.sleep(for: .milliseconds(1350))

                guard !Task.isCancelled else { return }

                suggestionIndex = (suggestionIndex + 1) % suggestions.count

                withAnimation(.easeInOut(duration: 1.25)) {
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
        HStack(spacing: 13) {
            AsyncImage(url: video.thumbnailURL) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()

                case .failure, .empty:
                    CozyTheme.elevatedSurface
                        .overlay {
                            Image(systemName: "moon.stars")
                                .foregroundStyle(CozyTheme.warmAccent)
                        }

                @unknown default:
                    CozyTheme.elevatedSurface
                }
            }
            .frame(width: 126, height: 76)
            .clipShape(RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 6) {
                Text(video.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Text(video.channel)
                    .font(.system(size: 12))
                    .foregroundStyle(CozyTheme.textSecondary)
                    .lineLimit(1)

                Text("VIDEO")
                    .font(.system(size: 9, weight: .semibold))
                    .tracking(1.2)
                    .foregroundStyle(CozyTheme.warmAccent)
            }

            Spacer(minLength: 0)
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

            results = response.items.compactMap { item in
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
                    description: item.snippet.description ?? "",
                    badgeText: "Search"
                )
            }

        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Starry background

private struct StarrySearchBackground: View {
    var body: some View {
        ZStack {
            Color(
                red: 8.0 / 255.0,
                green: 8.0 / 255.0,
                blue: 15.0 / 255.0
            )

            RadialGradient(
                colors: [
                    Color(
                        red: 0.27,
                        green: 0.20,
                        blue: 0.48
                    ).opacity(0.27),
                    Color(
                        red: 0.15,
                        green: 0.13,
                        blue: 0.30
                    ).opacity(0.10),
                    .clear
                ],
                center: .init(x: 0.50, y: 0.38),
                startRadius: 5,
                endRadius: 420
            )

            RadialGradient(
                colors: [
                    Color(
                        red: 0.40,
                        green: 0.30,
                        blue: 0.60
                    ).opacity(0.10),
                    .clear
                ],
                center: .init(x: 0.95, y: 0.12),
                startRadius: 0,
                endRadius: 270
            )

            TwinklingStars()
        }
        .ignoresSafeArea()
    }
}

private struct TwinklingStars: View {
    var body: some View {
        TimelineView(
            .animation(minimumInterval: 1.0 / 20.0)
        ) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate

                for index in 0..<175 {
                    let seed = Double(index)

                    let xValue = abs(
                        sin(seed * 127.1) * 43758.5453
                    ).truncatingRemainder(dividingBy: 1)

                    let yValue = abs(
                        sin(seed * 269.5) * 24634.6345
                    ).truncatingRemainder(dividingBy: 1)

                    let x = CGFloat(xValue) * size.width
                    let y = CGFloat(yValue) * size.height

                    let wave = (
                        sin(time * (0.32 + seed.truncatingRemainder(dividingBy: 7) * 0.075)
                            + seed * 2.1) + 1
                    ) / 2

                    let intensity = 0.10 + wave * 0.68
                    let isLarge = index % 5 == 0

                    let tint: Color = index % 7 == 0
                        ? Color(
                            red: 0.79,
                            green: 0.73,
                            blue: 1.0
                        )
                        : .white

                    if isLarge {
                        let radius: CGFloat = index % 10 == 0 ? 4.2 : 2.8
                        let center = CGPoint(x: x, y: y)

                        var star = Path()
                        star.move(to: CGPoint(x: x, y: y - radius * 2.2))
                        star.addLine(to: CGPoint(x: x + radius * 0.28, y: y - radius * 0.28))
                        star.addLine(to: CGPoint(x: x + radius * 2.2, y: y))
                        star.addLine(to: CGPoint(x: x + radius * 0.28, y: y + radius * 0.28))
                        star.addLine(to: CGPoint(x: x, y: y + radius * 2.2))
                        star.addLine(to: CGPoint(x: x - radius * 0.28, y: y + radius * 0.28))
                        star.addLine(to: CGPoint(x: x - radius * 2.2, y: y))
                        star.addLine(to: CGPoint(x: x - radius * 0.28, y: y - radius * 0.28))
                        star.closeSubpath()

                        context.addFilter(
                            .blur(radius: 2.2)
                        )

                        context.fill(
                            star,
                            with: .color(tint.opacity(intensity * 0.30))
                        )

                        context.addFilter(.blur(radius: 0))

                        context.fill(
                            star,
                            with: .color(tint.opacity(intensity))
                        )

                        let centerRect = CGRect(
                            x: center.x - 0.7,
                            y: center.y - 0.7,
                            width: 1.4,
                            height: 1.4
                        )

                        context.fill(
                            Path(ellipseIn: centerRect),
                            with: .color(.white.opacity(intensity))
                        )

                    } else {
                        let radius: CGFloat = index % 3 == 0 ? 1.15 : 0.65

                        let rect = CGRect(
                            x: x - radius,
                            y: y - radius,
                            width: radius * 2,
                            height: radius * 2
                        )

                        context.fill(
                            Path(ellipseIn: rect),
                            with: .color(tint.opacity(intensity))
                        )
                    }
                }
            }
        }
        .allowsHitTesting(false)
        .ignoresSafeArea()
    }
}
