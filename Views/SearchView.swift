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
            Color(red: 0.025, green: 0.025, blue: 0.045)

            RadialGradient(
                colors: [
                    Color(red: 0.20, green: 0.12, blue: 0.19).opacity(0.55),
                    Color(red: 0.08, green: 0.07, blue: 0.12).opacity(0.2),
                    .clear
                ],
                center: .init(x: 0.5, y: 0.42),
                startRadius: 10,
                endRadius: 440
            )

            StarfieldView()

            // A quiet crescent moon, not a second focal point.
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                .white.opacity(0.20),
                                .white.opacity(0.045),
                                .clear
                            ],
                            center: .center,
                            startRadius: 8,
                            endRadius: 48
                        )
                    )
                    .frame(width: 96, height: 96)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.95),
                                Color(red: 0.76, green: 0.82, blue: 0.94)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 34, height: 34)

                Circle()
                    .fill(Color(red: 0.035, green: 0.035, blue: 0.06))
                    .frame(width: 31, height: 31)
                    .offset(x: 12, y: -7)
            }
            .position(x: 68, y: 142)
            .allowsHitTesting(false)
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
                .font(.system(size: 22, weight: .medium))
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
        .padding(.horizontal, 27)
        .frame(height: 76)
        .background {
            Capsule()
                .fill(Color.white.opacity(0.045))
                .overlay {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(0.10),
                                    .clear,
                                    Color(red: 0.48, green: 0.59, blue: 0.76)
                                        .opacity(0.07)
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
                            .white.opacity(0.85),
                            Color(red: 0.70, green: 0.65, blue: 0.91)
                                .opacity(0.42),
                            Color(red: 0.54, green: 0.78, blue: 0.91)
                                .opacity(0.45),
                            .white.opacity(0.20)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.2
                )
        }
        .shadow(
            color: Color(red: 0.63, green: 0.70, blue: 0.95).opacity(0.15),
            radius: 22
        )
    }

    // MARK: - Fizz Clusters
    
    private func discoveryLayout(in size: CGSize) -> some View {
        let clusterWidth: CGFloat = 190
        let clusterHeight: CGFloat = 145
        let searchBarTop = size.height * 0.47 - 38
        let lowerClusterY = min(
            size.height * 0.33,
            searchBarTop - clusterHeight / 2 - 8
        )

        return ZStack {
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
            .frame(width: clusterWidth, height: clusterHeight)
            .position(x: size.width * 0.27, y: size.height * 0.16)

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
            .frame(width: clusterWidth, height: clusterHeight)
            .position(x: size.width * 0.73, y: size.height * 0.16)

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
            .frame(width: clusterWidth, height: clusterHeight)
            .position(x: size.width * 0.50, y: lowerClusterY)

            Text("A little inspiration for tonight")
                .font(.system(size: 11, weight: .medium))
                .tracking(1)
                .foregroundStyle(CozyTheme.textSecondary.opacity(0.45))
                .position(x: size.width / 2, y: size.height * 0.58)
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

private struct StarfieldView: View {
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 15.0)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate

                for index in 0..<150 {
                    let seed = Double(index)

                    let x = CGFloat(
                        abs(sin(seed * 127.1) * 43758.5453)
                            .truncatingRemainder(dividingBy: 1)
                    ) * size.width

                    let y = CGFloat(
                        abs(sin(seed * 269.5) * 23421.631)
                            .truncatingRemainder(dividingBy: 1)
                    ) * size.height

                    let radius: CGFloat =
                        index.isMultiple(of: 13) ? 1.25 : 0.65

                    let pulse = 0.55 + 0.45 * sin(
                        time * (0.35 + seed.truncatingRemainder(dividingBy: 5) * 0.09)
                        + seed
                    )

                    let rect = CGRect(
                        x: x - radius,
                        y: y - radius,
                        width: radius * 2,
                        height: radius * 2
                    )

                    let star = Path(ellipseIn: rect)

                    if index.isMultiple(of: 13) {
                        let glow = CGRect(
                            x: x - radius * 3,
                            y: y - radius * 3,
                            width: radius * 6,
                            height: radius * 6
                        )

                        context.fill(
                            Path(ellipseIn: glow),
                            with: .color(.white.opacity(0.10 * pulse))
                        )
                    }

                    context.fill(
                        star,
                        with: .color(.white.opacity(0.35 + 0.55 * pulse))
                    )
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: - Fizz Cluster

private struct FizzClusterView: View {
    let category: String
    let suggestions: [String]
    let queries: [String]
    let onSelect: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let bubbleSizes: [CGFloat] = [48, 56, 44]
    private let categorySize: CGFloat = 38

    @State private var positions: [CGPoint] = [
        CGPoint(x: 35, y: 29),
        CGPoint(x: 95, y: 25),
        CGPoint(x: 155, y: 31)
    ]

    @State private var velocities: [CGSize] = [
        CGSize(width: 8, height: 5),
        CGSize(width: -7, height: 6),
        CGSize(width: 6, height: -5)
    ]

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Lines are deliberately drawn first.
                // The category and suggestion spheres cover their endpoints.
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { _ in
                    Canvas { context, size in
                        let center = CGPoint(
                            x: size.width / 2,
                            y: 115
                        )

                        let radius = categorySize / 2

                        let angles: [CGFloat] = [
                            -.pi * 0.81,
                            -.pi / 2,
                            -.pi * 0.19
                        ]

                        for index in 0..<3 {
                            let bubbleRadius = bubbleSizes[index] / 2
                            let start = CGPoint(
                                x: positions[index].x,
                                y: positions[index].y + bubbleRadius - 2
                            )

                            let angle = angles[index]

                            let end = CGPoint(
                                x: center.x + cos(angle) * radius,
                                y: center.y + sin(angle) * radius
                            )

                            let control = CGPoint(
                                x: (start.x + end.x) / 2
                                    + CGFloat(index - 1) * 4,
                                y: (start.y + end.y) / 2 + 5
                            )

                            var path = Path()
                            path.move(to: start)
                            path.addQuadCurve(to: end, control: control)

                            context.stroke(
                                path,
                                with: .linearGradient(
                                    Gradient(colors: [
                                        .white.opacity(0.04),
                                        Color(
                                            red: 0.72,
                                            green: 0.77,
                                            blue: 0.94
                                        ).opacity(0.24),
                                        .white.opacity(0.08)
                                    ]),
                                    startPoint: start,
                                    endPoint: end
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

                // Small, quiet category sphere.
                FizzSphere(
                    text: category,
                    size: categorySize,
                    isSelected: false,
                    seed: 20,
                    isCategory: true
                )
                .position(
                    x: geometry.size.width / 2,
                    y: 115
                )

                // Each suggestion owns its own fade and rotation cycle.
                ForEach(0..<3, id: \.self) { index in
                    FizzSuggestionBubble(
                        slot: index,
                        suggestions: suggestions,
                        queries: queries,
                        size: bubbleSizes[index],
                        seed: index + Int(category.hashValue.magnitude) % 100,
                        onSelect: onSelect
                    )
                    .position(positions[index])
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .task {
            guard !reduceMotion else { return }

            let radii = bubbleSizes.map { $0 / 2 }

            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 33_000_000)

                if Task.isCancelled { break }

                var nextPositions = positions
                var nextVelocities = velocities

                // Move each bubble independently.
                for index in 0..<3 {
                    nextPositions[index].x += nextVelocities[index].width * 0.033
                    nextPositions[index].y += nextVelocities[index].height * 0.033

                    let radius = radii[index]

                    if nextPositions[index].x < radius ||
                        nextPositions[index].x > 190 - radius {
                        nextVelocities[index].width *= -1
                    }

                    if nextPositions[index].y < radius ||
                        nextPositions[index].y > 53 {
                        nextVelocities[index].height *= -1
                    }

                    nextPositions[index].x = min(
                        max(nextPositions[index].x, radius),
                        190 - radius
                    )

                    nextPositions[index].y = min(
                        max(nextPositions[index].y, radius),
                        53
                    )
                }

                // Bubble-to-bubble collision response.
                for first in 0..<3 {
                    for second in (first + 1)..<3 {
                        let dx = nextPositions[second].x - nextPositions[first].x
                        let dy = nextPositions[second].y - nextPositions[first].y

                        let distance = max(
                            sqrt(dx * dx + dy * dy),
                            0.001
                        )

                        let minimumDistance = radii[first] + radii[second] + 3

                        guard distance < minimumDistance else { continue }

                        let nx = dx / distance
                        let ny = dy / distance
                        let overlap = minimumDistance - distance

                        // Separate the spheres so they never remain overlapped.
                        nextPositions[first].x -= nx * overlap / 2
                        nextPositions[first].y -= ny * overlap / 2
                        nextPositions[second].x += nx * overlap / 2
                        nextPositions[second].y += ny * overlap / 2

                        // Exchange velocity along the collision normal.
                        let firstNormal =
                            nextVelocities[first].width * nx
                            + nextVelocities[first].height * ny

                        let secondNormal =
                            nextVelocities[second].width * nx
                            + nextVelocities[second].height * ny

                        let relativeSpeed = secondNormal - firstNormal

                        if relativeSpeed < 0 {
                            nextVelocities[first].width += relativeSpeed * nx
                            nextVelocities[first].height += relativeSpeed * ny

                            nextVelocities[second].width -= relativeSpeed * nx
                            nextVelocities[second].height -= relativeSpeed * ny
                        }
                    }
                }

                // Keep the bubbles inside their cluster after collisions.
                for index in 0..<3 {
                    let radius = radii[index]

                    nextPositions[index].x = min(
                        max(nextPositions[index].x, radius),
                        190 - radius
                    )

                    nextPositions[index].y = min(
                        max(nextPositions[index].y, radius),
                        53
                    )
                }

                positions = nextPositions
                velocities = nextVelocities
            }
        }
    }
}

// MARK: - Independent Suggestion Bubble

private struct FizzSuggestionBubble: View {
    let slot: Int
    let suggestions: [String]
    let queries: [String]
    let size: CGFloat
    let seed: Int
    let onSelect: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var cycle = 0
    @State private var isSelected = false
    @State private var isVisible = true

    private var itemIndex: Int {
        (slot * 3 + cycle) % suggestions.count
    }

    var body: some View {
        Button {
            if isSelected {
                onSelect(queries[itemIndex])
            } else {
                withAnimation(.spring(response: 0.55, dampingFraction: 0.62)) {
                    isSelected = true
                }
            }
        } label: {
            FizzSphere(
                text: suggestions[itemIndex],
                size: size,
                isSelected: isSelected,
                seed: seed + cycle
            )
        }
        .buttonStyle(.plain)
        .opacity(isVisible ? 1 : 0)
        .scaleEffect(isVisible ? 1 : 0.88)
        .animation(.easeInOut(duration: 1.5), value: isVisible)
        .task {
            guard !reduceMotion else { return }

            // Give each suggestion a different starting phase.
            let initialDelay = UInt64(
                Double.random(in: 0...9) * 1_000_000_000
            )

            try? await Task.sleep(nanoseconds: initialDelay)

            while !Task.isCancelled {
                let delay = UInt64(
                    Double.random(in: 18...27) * 1_000_000_000
                )

                try? await Task.sleep(nanoseconds: delay)

                if Task.isCancelled { break }

                withAnimation(.easeInOut(duration: 1.5)) {
                    isVisible = false
                }

                try? await Task.sleep(nanoseconds: 1_500_000_000)

                if Task.isCancelled { break }

                cycle = (cycle + 1) % 3
                isSelected = false

                withAnimation(.easeInOut(duration: 1.8)) {
                    isVisible = true
                }
            }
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
