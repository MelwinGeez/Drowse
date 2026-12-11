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
    @State private var errorMessage: String?
    @State private var searchTask: Task<Void, Never>?

    private let youtubeService = YouTubeService()

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                searchBackground

                if searchText.isEmpty {
                    discoveryLayout(in: geometry.size)
                        .transition(.opacity)
                } else {
                    resultsView
                        .transition(.opacity)
                }

                searchBar
                    .frame(width: min(geometry.size.width - 36, 560))
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height * 0.47
                    )

                closeButton
                    .position(
                        x: geometry.size.width - 36,
                        y: geometry.safeAreaInsets.top + 27
                    )
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .background(Color.black)
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .onAppear {
            searchFocused = true
        }
        .onDisappear {
            searchTask?.cancel()
        }
    }

    // MARK: - Background

    private var searchBackground: some View {
        ZStack {
            Color(
                red: 11.0 / 255.0,
                green: 10.0 / 255.0,
                blue: 10.0 / 255.0
            )

            RadialGradient(
                colors: [
                    CozyTheme.warmAccent.opacity(0.075),
                    CozyTheme.secondaryAccent.opacity(0.025),
                    .clear
                ],
                center: .init(x: 0.5, y: 0.43),
                startRadius: 10,
                endRadius: 340
            )

            RadialGradient(
                colors: [
                    CozyTheme.warmAccent.opacity(0.035),
                    .clear
                ],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 240
            )
        }
        .ignoresSafeArea()
    }

    // MARK: - Close

    private var closeButton: some View {
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(CozyTheme.textSecondary)
                .frame(width: 38, height: 38)
                .background(.ultraThinMaterial, in: Circle())
                .overlay {
                    Circle()
                        .strokeBorder(
                            Color.white.opacity(0.09),
                            lineWidth: 0.8
                        )
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close search")
    }

    // MARK: - Search bar

    private var searchBar: some View {
        HStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 23, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.95))

            TextField(
                "What would you like to discover?",
                text: $searchText
            )
            .font(.system(size: 18, weight: .medium))
            .foregroundStyle(CozyTheme.textPrimary)
            .tint(CozyTheme.warmAccent)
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
                    searchTask?.cancel()
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 19))
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 25)
        .frame(height: 78)
        .background {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.white.opacity(0.025))
                .overlay {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.075),
                                    Color.clear,
                                    CozyTheme.warmAccent.opacity(0.035)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 28)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.85),
                            CozyTheme.warmAccent.opacity(0.75),
                            Color.white.opacity(0.16),
                            CozyTheme.warmAccent.opacity(0.55)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.35
                )
        }
        .overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: 28)
                .stroke(Color.white.opacity(0.32), lineWidth: 0.6)
                .padding(.horizontal, 15)
                .padding(.top, 1)
                .frame(height: 1)
        }
        .shadow(color: CozyTheme.warmAccent.opacity(0.28), radius: 16, y: 0)
        .shadow(color: CozyTheme.warmAccent.opacity(0.20), radius: 34, y: 5)
        .shadow(color: Color.white.opacity(0.08), radius: 8, y: -3)
    }

    // MARK: - Fizz Clusters

    private func discoveryLayout(in size: CGSize) -> some View {
        ZStack {
            FizzClusterView(
                category: "GAMING",
                suggestions: [
                    "Cozy worlds",
                    "No commentary",
                    "Night sessions"
                ],
                queries: [
                    "cozy relaxing gaming worlds sleep",
                    "gaming longplay no commentary",
                    "relaxing gaming night longplay"
                ],
                onSelect: selectSuggestion
            )
            .frame(width: 174, height: 112)
            .position(
                x: size.width * 0.25,
                y: size.height * 0.19
            )

            FizzClusterView(
                category: "RAIN",
                suggestions: [
                    "Rain on glass",
                    "Distant thunder",
                    "Forest rainfall"
                ],
                queries: [
                    "rain sounds on window for sleeping",
                    "distant soft thunderstorm sleep sounds",
                    "rainfall in forest ambience"
                ],
                onSelect: selectSuggestion
            )
            .frame(width: 174, height: 112)
            .position(
                x: size.width * 0.75,
                y: size.height * 0.19
            )

            FizzClusterView(
                category: "STORIES",
                suggestions: [
                    "Space journeys",
                    "Soft narration",
                    "Bedtime tales"
                ],
                queries: [
                    "relaxing space stories for sleep",
                    "calm soft spoken narration sleep",
                    "long bedtime stories for adults"
                ],
                onSelect: selectSuggestion
            )
            .frame(width: 174, height: 112)
            .position(
                x: size.width * 0.50,
                y: size.height * 0.34
            )

            Text("A little inspiration for tonight")
                .font(.system(size: 11, weight: .medium))
                .tracking(1.0)
                .foregroundStyle(CozyTheme.textSecondary.opacity(0.45))
                .position(
                    x: size.width / 2,
                    y: size.height * 0.61
                )
        }
        .frame(width: size.width, height: size.height)
    }

    private func selectSuggestion(_ suggestion: String) {
        searchText = suggestion
        searchFocused = false
        startSearch()
    }

    // MARK: - Results

    @ViewBuilder
    private var resultsView: some View {
        if isSearching {
            VStack(spacing: 13) {
                ProgressView()
                    .tint(CozyTheme.warmAccent)

                Text("Finding something peaceful...")
                    .font(.subheadline)
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if let errorMessage {
            ContentUnavailableView(
                "Search failed",
                systemImage: "wifi.exclamationmark",
                description: Text(errorMessage)
            )
            .padding(.top, 120)

        } else if results.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: 32))
                    .foregroundStyle(CozyTheme.warmAccent)

                Text("Ready when you are")
                    .font(.headline)
                    .foregroundStyle(CozyTheme.textPrimary)

                Text("Search for something to unwind with.")
                    .font(.subheadline)
                    .foregroundStyle(CozyTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else {
            ScrollView {
                LazyVStack(spacing: 17) {
                    ForEach(results) { video in
                        Button {
                            searchFocused = false
                            onDismiss()

                            DispatchQueue.main.asyncAfter(
                                deadline: .now() + 0.25
                            ) {
                                store.openVideo(video)
                            }
                        } label: {
                            searchResultRow(video)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 22)
                .padding(.top, 125)
                .padding(.bottom, 40)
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

// MARK: - Floating Suggestion Bubble

private struct FizzClusterView: View {
    let category: String
    let suggestions: [String]
    let queries: [String]
    let onSelect: (String) -> Void

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var isExpanded = false
    @State private var floating = false

    private let bubbleWidth: CGFloat = 88
    private let bubbleHeight: CGFloat = 31

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height

            ZStack {
                // Three delicate strands connecting the suggestions
                // to their category bubble.
                Canvas { context, size in
                    let categoryPoint = CGPoint(
                        x: size.width / 2,
                        y: size.height * 0.83
                    )

                    let suggestionPoints = [
                        CGPoint(x: size.width * 0.19, y: size.height * 0.22),
                        CGPoint(x: size.width * 0.50, y: size.height * 0.12),
                        CGPoint(x: size.width * 0.81, y: size.height * 0.22)
                    ]

                    for point in suggestionPoints {
                        var path = Path()
                        path.move(to: point)

                        path.addQuadCurve(
                            to: categoryPoint,
                            control: CGPoint(
                                x: (point.x + categoryPoint.x) / 2,
                                y: (point.y + categoryPoint.y) / 2
                                    + (floating ? -3 : 3)
                            )
                        )

                        context.stroke(
                            path,
                            with: .linearGradient(
                                Gradient(colors: [
                                    Color.white.opacity(isExpanded ? 0.48 : 0.13),
                                    CozyTheme.warmAccent.opacity(isExpanded ? 0.55 : 0.16),
                                    Color.white.opacity(isExpanded ? 0.30 : 0.08)
                                ]),
                                startPoint: point,
                                endPoint: categoryPoint
                            ),
                            style: StrokeStyle(
                                lineWidth: isExpanded ? 1.25 : 0.7,
                                lineCap: .round
                            )
                        )
                    }
                }

                // Suggestion bubbles.
                ForEach(0..<3, id: \.self) { index in
                    suggestionBubble(index: index)
                        .position(
                            x: width * [0.19, 0.50, 0.81][index],
                            y: height * [0.22, 0.12, 0.22][index]
                        )
                }

                // Fixed category bubble, always below the suggestions.
                Button {
                    activateCluster(
                        query: queries.first ?? category.lowercased()
                    )
                } label: {
                    Text(category)
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.5)
                        .foregroundStyle(
                            isExpanded ? Color.white : CozyTheme.textPrimary
                        )
                        .frame(width: 104, height: 31)
                        .background {
                            Capsule()
                                .fill(Color.clear)
                                .overlay {
                                    Capsule()
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color.white.opacity(isExpanded ? 0.11 : 0.035),
                                                    Color.clear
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
                                            Color.white.opacity(isExpanded ? 0.85 : 0.36),
                                            CozyTheme.warmAccent.opacity(isExpanded ? 0.85 : 0.28),
                                            Color.white.opacity(0.10)
                                        ],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: isExpanded ? 1.4 : 0.8
                                )
                        }
                        .shadow(
                            color: CozyTheme.warmAccent.opacity(isExpanded ? 0.48 : 0.08),
                            radius: isExpanded ? 22 : 8
                        )
                }
                .buttonStyle(.plain)
                .scaleEffect(isExpanded ? 1.12 : 1)
                .position(
                    x: width / 2,
                    y: height * 0.83
                )
            }
            .scaleEffect(isExpanded ? 1.12 : 1)
            .offset(y: reduceMotion ? 0 : (floating ? -3 : 3))
            .animation(
                .spring(response: 0.48, dampingFraction: 0.68),
                value: isExpanded
            )
        }
        .task {
            guard !reduceMotion else { return }

            withAnimation(
                .easeInOut(duration: 4.5)
                    .repeatForever(autoreverses: true)
            ) {
                floating = true
            }
        }
    }

    private func suggestionBubble(index: Int) -> some View {
        Button {
            activateCluster(query: queries[index])
        } label: {
            Text(suggestions[index])
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(
                    isExpanded ? Color.white : CozyTheme.textPrimary.opacity(0.88)
                )
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .padding(.horizontal, 7)
                .frame(width: bubbleWidth, height: bubbleHeight)
                .background {
                    Capsule()
                        .fill(Color.clear)
                        .overlay {
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [
                                            Color.white.opacity(isExpanded ? 0.10 : 0.025),
                                            Color.clear,
                                            CozyTheme.warmAccent.opacity(isExpanded ? 0.07 : 0.015)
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
                                    Color.white.opacity(isExpanded ? 0.78 : 0.30),
                                    Color.white.opacity(0.06),
                                    CozyTheme.warmAccent.opacity(isExpanded ? 0.75 : 0.20)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: isExpanded ? 1.25 : 0.7
                        )
                }
                .overlay(alignment: .topLeading) {
                    Capsule()
                        .fill(Color.white.opacity(isExpanded ? 0.20 : 0.07))
                        .frame(width: 30, height: 1)
                        .padding(.leading, 12)
                        .padding(.top, 2)
                }
                .shadow(
                    color: CozyTheme.warmAccent.opacity(isExpanded ? 0.34 : 0.035),
                    radius: isExpanded ? 15 : 5
                )
        }
        .buttonStyle(.plain)
        .scaleEffect(isExpanded ? 1.08 : 1)
    }

    private func activateCluster(query: String) {
        guard !isExpanded else { return }

        withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) {
            isExpanded = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            onSelect(query)
        }
    }
}
