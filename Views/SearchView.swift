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

                VStack {
                    HStack {
                        Spacer()
                        closeButton
                    }

                    Spacer()
                }
                .padding(.top, 58)
                .padding(.trailing, 22)
                .frame(
                    width: geometry.size.width,
                    height: geometry.size.height
                )
                .zIndex(30)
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
        Button {
            searchTask?.cancel()
            searchFocused = false
            onDismiss()
        } label: {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: 44, height: 44)
                .background(.ultraThinMaterial, in: Circle())
                .overlay {
                    Circle()
                        .strokeBorder(
                            Color.white.opacity(0.22),
                            lineWidth: 0.8
                        )
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Close search")
    }

    // MARK: - Search bar

    private var searchBar: some View {
        HStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 23, weight: .medium))
                .foregroundStyle(.white.opacity(0.95))

            TextField(
                "What would you like to discover?",
                text: $searchText
            )
            .font(.system(size: 18, weight: .medium))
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
                .fill(Color.white.opacity(0.035))
                .overlay {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.09),
                                    .clear,
                                    Color(
                                        red: 0.68,
                                        green: 0.79,
                                        blue: 0.86
                                    ).opacity(0.035)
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
                            .white.opacity(0.88),
                            Color(
                                red: 0.72,
                                green: 0.83,
                                blue: 0.90
                            ).opacity(0.48),
                            .white.opacity(0.16),
                            .white.opacity(0.62)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.25
                )
        }
        .overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: 28)
                .stroke(.white.opacity(0.38), lineWidth: 0.6)
                .padding(.horizontal, 15)
                .padding(.top, 1)
                .frame(height: 1)
        }
        .shadow(
            color: Color(
                red: 0.72,
                green: 0.83,
                blue: 0.90
            ).opacity(0.16),
            radius: 17,
            y: 0
        )
        .shadow(
            color: .white.opacity(0.08),
            radius: 30,
            y: 5
        )
    }

    // MARK: - Fizz Clusters
    
    private func discoveryLayout(in size: CGSize) -> some View {
        ZStack {
            FizzClusterView(
                category: "GAMING",
                suggestions: [
                    "Cozy worlds", "Indie games", "Quiet gameplay",
                    "No commentary", "Pixel adventures", "Slow exploration",
                    "Night sessions", "Peaceful building", "Longplay worlds"
                ],
                queries: [
                    "cozy relaxing gaming worlds sleep",
                    "indie games relaxing gameplay",
                    "quiet relaxing gameplay for sleep",
                    "gaming longplay no commentary",
                    "relaxing pixel art games",
                    "slow exploration games no commentary",
                    "relaxing gaming night longplay",
                    "peaceful building games longplay",
                    "cozy gaming worlds longplay"
                ],
                onSelect: selectSuggestion
            )
            .frame(width: 232, height: 178)
            .position(x: size.width * 0.30, y: size.height * 0.18)

            FizzClusterView(
                category: "RAIN",
                suggestions: [
                    "Rain on glass", "Soft rainfall", "Rainy evening",
                    "Distant thunder", "Gentle drizzle", "Heavy rain",
                    "Forest rainfall", "Rain in a cabin", "Night storm"
                ],
                queries: [
                    "rain sounds on window for sleeping",
                    "soft rainfall ambience for sleep",
                    "cozy rainy evening ambience",
                    "distant soft thunderstorm sleep sounds",
                    "gentle drizzle ambience",
                    "heavy rain sounds for sleeping",
                    "rainfall in forest ambience",
                    "rain sounds inside cozy cabin",
                    "night storm ambience for sleep"
                ],
                onSelect: selectSuggestion
            )
            .frame(width: 232, height: 178)
            .position(x: size.width * 0.70, y: size.height * 0.18)

            FizzClusterView(
                category: "STORIES",
                suggestions: [
                    "Space journeys", "Quiet mysteries", "Dream worlds",
                    "Soft narration", "Calm voices", "Slow adventures",
                    "Bedtime tales", "Fantasy worlds", "Sleep stories"
                ],
                queries: [
                    "relaxing space stories for sleep",
                    "quiet relaxing mystery stories",
                    "dream world stories for sleep",
                    "calm soft spoken narration sleep",
                    "calm voices bedtime narration",
                    "slow relaxing adventure stories",
                    "long bedtime stories for adults",
                    "relaxing fantasy stories for sleep",
                    "sleep stories for adults"
                ],
                onSelect: selectSuggestion
            )
            .frame(width: 232, height: 178)
            .position(x: size.width * 0.50, y: size.height * 0.37)

            Text("A little inspiration for tonight")
                .font(.system(size: 11, weight: .medium))
                .tracking(1.0)
                .foregroundStyle(CozyTheme.textSecondary.opacity(0.45))
                .position(x: size.width / 2, y: size.height * 0.61)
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

// MARK: - Fizz Cluster

private struct FizzClusterView: View {
    let category: String
    let suggestions: [String]
    let queries: [String]
    let onSelect: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var suggestionCycle = 0
    @State private var selectedIndex: Int?
    @State private var isFadingSuggestions = false

    private let sphereSize: CGFloat = 58
    private let categorySize: CGFloat = 72

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let height = geometry.size.height

            ZStack {
                // Moving, delicate strands connecting each sphere
                // to different points around the category sphere.
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    Canvas { context, size in
                        let time = timeline.date.timeIntervalSinceReferenceDate

                        let categoryCenter = CGPoint(
                            x: size.width / 2,
                            y: size.height * 0.82
                        )

                        let suggestionPoints = [
                            CGPoint(x: size.width * 0.18, y: size.height * 0.23),
                            CGPoint(x: size.width * 0.50, y: size.height * 0.10),
                            CGPoint(x: size.width * 0.82, y: size.height * 0.23)
                        ]

                        for index in 0..<3 {
                            let angle = time * 0.13
                                + Double(index) * (.pi * 2 / 3)

                            let attachment = CGPoint(
                                x: categoryCenter.x + cos(angle) * 33,
                                y: categoryCenter.y + sin(angle) * 33
                            )

                            let start = CGPoint(
                                x: suggestionPoints[index].x,
                                y: suggestionPoints[index].y + sphereSize * 0.38
                            )

                            var path = Path()
                            path.move(to: start)

                            path.addQuadCurve(
                                to: attachment,
                                control: CGPoint(
                                    x: (start.x + attachment.x) / 2
                                        + sin(time * 0.17 + Double(index)) * 5,
                                    y: (start.y + attachment.y) / 2
                                        + cos(time * 0.14 + Double(index)) * 7
                                )
                            )

                            context.stroke(
                                path,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        Color.white.opacity(0.04),
                                        Color.white.opacity(0.30),
                                        Color(red: 0.70, green: 0.82, blue: 0.88)
                                            .opacity(0.20)
                                    ]),
                                    startPoint: start,
                                    endPoint: attachment
                                ),
                                style: StrokeStyle(
                                    lineWidth: 0.8,
                                    lineCap: .round
                                )
                            )
                        }
                    }
                }
                .allowsHitTesting(false)

                // Three independent suggestion spheres.
                ForEach(0..<3, id: \.self) { index in
                    let itemIndex = index * 3 + suggestionCycle
                    let safeIndex = itemIndex % suggestions.count
                    let isSelected = selectedIndex == index

                    Button {
                        handleSuggestionTap(
                            index: index,
                            query: queries[safeIndex]
                        )
                    } label: {
                        FizzSphere(
                            text: suggestions[safeIndex],
                            size: sphereSize,
                            isSelected: isSelected,
                            seed: index + suggestionCycle * 3
                        )
                    }
                    .buttonStyle(.plain)
                    .position(
                        x: width * [0.18, 0.50, 0.82][index],
                        y: height * [0.23, 0.10, 0.23][index]
                    )
                    .opacity(isFadingSuggestions ? 0 : 1)
                    .scaleEffect(isFadingSuggestions ? 0.88 : 1)
                    .animation(
                        .easeInOut(duration: 0.45),
                        value: isFadingSuggestions
                    )
                }

                // Category sphere: visual anchor, not a search button.
                FizzSphere(
                    text: category,
                    size: categorySize,
                    isSelected: false,
                    seed: 10,
                    isCategory: true
                )
                .position(
                    x: width / 2,
                    y: height * 0.82
                )
            }
        }
        .task {
            guard !reduceMotion else { return }

            while !Task.isCancelled {
                let delay = UInt64(
                    Double.random(in: 10...15) * 1_000_000_000
                )

                do {
                    try await Task.sleep(nanoseconds: delay)
                } catch {
                    return
                }

                withAnimation(.easeInOut(duration: 0.45)) {
                    isFadingSuggestions = true
                }

                do {
                    try await Task.sleep(nanoseconds: 450_000_000)
                } catch {
                    return
                }

                suggestionCycle = (suggestionCycle + 1) % 3
                selectedIndex = nil

                withAnimation(.easeInOut(duration: 0.65)) {
                    isFadingSuggestions = false
                }
            }
        }
    }

    private func handleSuggestionTap(index: Int, query: String) {
        if selectedIndex == index {
            // Second tap on the same bubble: now search.
            onSelect(query)
            return
        }

        // First tap: select and illuminate only this sphere.
        withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) {
            selectedIndex = index
        }
    }
}

// MARK: - 3D Transparent Bubble

private struct FizzSphere: View {
    let text: String
    let size: CGFloat
    let isSelected: Bool
    let seed: Int
    var isCategory = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drifting = false
    @State private var breathing = false

    private var driftX: CGFloat {
        CGFloat((seed * 17) % 7 - 3)
    }

    private var driftY: CGFloat {
        CGFloat((seed * 13) % 9 - 4)
    }

    var body: some View {
        ZStack {
            // Subtle outer refraction / rim.
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.white.opacity(0.015),
                            Color.white.opacity(0.025),
                            Color(red: 0.68, green: 0.82, blue: 0.91)
                                .opacity(isSelected ? 0.22 : 0.11),
                            Color.white.opacity(0.04)
                        ],
                        center: .center,
                        startRadius: size * 0.22,
                        endRadius: size * 0.52
                    )
                )

            // Transparent spherical body with a subtle light falloff.
            Circle()
                .fill(
                    LinearGradient(
                        stops: [
                            .init(color: Color.white.opacity(0.15), location: 0),
                            .init(color: Color.white.opacity(0.025), location: 0.28),
                            .init(color: Color.clear, location: 0.62),
                            .init(
                                color: Color(red: 0.62, green: 0.77, blue: 0.87)
                                    .opacity(0.12),
                                location: 1
                            )
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Inner optical rim.
            Circle()
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0.92), location: 0),
                            .init(color: .white.opacity(0.12), location: 0.30),
                            .init(
                                color: Color(red: 0.69, green: 0.83, blue: 0.91)
                                    .opacity(0.55),
                                location: 0.72
                            ),
                            .init(color: .white.opacity(0.82), location: 1)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: isSelected ? 1.8 : 1.15
                )

            // Bright curved specular highlight.
            Ellipse()
                .fill(
                    LinearGradient(
                        colors: [
                            .white.opacity(0.0),
                            .white.opacity(0.72),
                            .white.opacity(0.08)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(width: size * 0.47, height: size * 0.13)
                .blur(radius: 1.3)
                .rotationEffect(.degrees(-37))
                .offset(x: -size * 0.15, y: -size * 0.29)

            // Small reflected light spot.
            Circle()
                .fill(.white.opacity(0.78))
                .frame(width: size * 0.075, height: size * 0.075)
                .blur(radius: 1)
                .offset(x: -size * 0.23, y: -size * 0.28)

            // Tiny bubbles inside the sphere.
            if !isCategory {
                Circle()
                    .fill(.white.opacity(0.34))
                    .frame(width: 3, height: 3)
                    .offset(x: size * 0.17, y: size * 0.14)

                Circle()
                    .fill(.white.opacity(0.22))
                    .frame(width: 2, height: 2)
                    .offset(x: -size * 0.10, y: size * 0.23)

                Circle()
                    .fill(.white.opacity(0.28))
                    .frame(width: 1.8, height: 1.8)
                    .offset(x: size * 0.25, y: -size * 0.03)
            }

            // Text remains crisp, never blurred.
            Text(text)
                .font(
                    .system(
                        size: isCategory ? 9 : 8,
                        weight: isCategory ? .bold : .semibold
                    )
                )
                .tracking(isCategory ? 1.1 : 0)
                .foregroundStyle(.white.opacity(isSelected ? 1 : 0.88))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 7)
                .frame(maxWidth: size * 0.84)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .shadow(
            color: Color(red: 0.68, green: 0.82, blue: 0.91)
                .opacity(isSelected ? 0.48 : 0.13),
            radius: isSelected ? 20 : 8
        )
        .shadow(
            color: .white.opacity(isSelected ? 0.22 : 0.04),
            radius: isSelected ? 10 : 4
        )
        .scaleEffect(isSelected ? 1.22 : 1)
        .scaleEffect(
            x: breathing ? 1.025 : 0.985,
            y: breathing ? 0.975 : 1.02
        )
        .offset(
            x: reduceMotion ? 0 : (drifting ? driftX : -driftX),
            y: reduceMotion ? 0 : (drifting ? driftY : -driftY)
        )
        .animation(
            .spring(response: 0.42, dampingFraction: 0.58),
            value: isSelected
        )
        .task {
            guard !reduceMotion else { return }

            let duration = Double.random(in: 3.2...6.8)
            let delay = Double.random(in: 0...2.5)

            withAnimation(
                .easeInOut(duration: duration)
                    .repeatForever(autoreverses: true)
                    .delay(delay)
            ) {
                drifting = true
            }

            withAnimation(
                .easeInOut(duration: Double.random(in: 2.8...5.0))
                    .repeatForever(autoreverses: true)
                    .delay(Double.random(in: 0...2))
            ) {
                breathing = true
            }
        }
    }
}
