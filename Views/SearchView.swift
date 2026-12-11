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
                    .frame(width: min(geometry.size.width - 44, 430))
                    .position(
                        x: geometry.size.width / 2,
                        y: geometry.size.height * 0.44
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
                red: 19.0 / 255.0,
                green: 16.0 / 255.0,
                blue: 16.0 / 255.0
            )

            RadialGradient(
                colors: [
                    CozyTheme.warmAccent.opacity(0.13),
                    CozyTheme.secondaryAccent.opacity(0.045),
                    .clear
                ],
                center: .center,
                startRadius: 20,
                endRadius: 380
            )

            RadialGradient(
                colors: [
                    CozyTheme.warmAccent.opacity(0.07),
                    .clear
                ],
                center: .topTrailing,
                startRadius: 5,
                endRadius: 280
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
        HStack(spacing: 13) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(CozyTheme.warmAccent)

            TextField(
                "What would you like to discover?",
                text: $searchText
            )
            .font(.system(size: 16))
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
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .frame(height: 62)
        .background {
            RoundedRectangle(cornerRadius: 24)
                .fill(.clear)
                .modifier(AdaptiveSearchBarGlass())
        }
        .overlay {
            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.45),
                            Color.white.opacity(0.06),
                            CozyTheme.warmAccent.opacity(0.35)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        }
        .shadow(
            color: CozyTheme.warmAccent.opacity(0.13),
            radius: 28,
            y: 8
        )
    }

    private struct AdaptiveSearchBarGlass: ViewModifier {
        func body(content: Content) -> some View {
            if #available(iOS 26.0, *) {
                content
                    .glassEffect(
                        .regular.interactive(),
                        in: .rect(cornerRadius: 24)
                    )
            } else {
                content
                    .background(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(CozyTheme.surface.opacity(0.58))
                    }
            }
        }
    }

    // MARK: - Discovery bubbles

    private func discoveryLayout(in size: CGSize) -> some View {
        ZStack {
            // Fine connections between the main category and its suggestions.
            Canvas { context, canvasSize in
                let category = CGPoint(
                    x: canvasSize.width * 0.50,
                    y: canvasSize.height * 0.19
                )

                let suggestions = [
                    CGPoint(x: canvasSize.width * 0.19, y: canvasSize.height * 0.35),
                    CGPoint(x: canvasSize.width * 0.81, y: canvasSize.height * 0.34),
                    CGPoint(x: canvasSize.width * 0.55, y: canvasSize.height * 0.70)
                ]

                for point in suggestions {
                    var path = Path()
                    path.move(to: category)
                    path.addLine(to: point)

                    context.stroke(
                        path,
                        with: .linearGradient(
                            Gradient(colors: [
                                CozyTheme.warmAccent.opacity(0.04),
                                CozyTheme.warmAccent.opacity(0.34),
                                Color.white.opacity(0.12)
                            ]),
                            startPoint: category,
                            endPoint: point
                        ),
                        style: StrokeStyle(
                            lineWidth: 1.1,
                            lineCap: .round
                        )
                    )
                }
            }

            // Four independent glass bubbles.
            bubbleCluster(in: size)

            Text("Find your atmosphere")
                .font(.system(size: 11, weight: .medium))
                .tracking(1.1)
                .foregroundStyle(CozyTheme.textSecondary.opacity(0.55))
                .position(
                    x: size.width / 2,
                    y: size.height * 0.81
                )
        }
        .frame(width: size.width, height: size.height)
    }

    @ViewBuilder
    private func bubbleCluster(in size: CGSize) -> some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: 12) {
                discoveryBubbles(in: size)
            }
        } else {
            discoveryBubbles(in: size)
        }
    }

    private func discoveryBubbles(in size: CGSize) -> some View {
        ZStack {
            DiscoveryGlassBubble(
                title: "GAMING",
                subtitle: "Your category",
                width: 132,
                height: 78,
                isCategory: true
            ) {
                selectSuggestion("cozy gaming sleep no commentary")
            }
            .position(
                x: size.width * 0.50,
                y: size.height * 0.19
            )

            DiscoveryGlassBubble(
                title: "Cozy worlds",
                subtitle: "Relaxing gameplay",
                width: 119,
                height: 72
            ) {
                selectSuggestion("cozy gaming relaxing gameplay")
            }
            .position(
                x: size.width * 0.19,
                y: size.height * 0.35
            )

            DiscoveryGlassBubble(
                title: "No commentary",
                subtitle: "Quiet longplays",
                width: 126,
                height: 74
            ) {
                selectSuggestion("gaming longplay no commentary")
            }
            .position(
                x: size.width * 0.81,
                y: size.height * 0.34
            )

            DiscoveryGlassBubble(
                title: "Night sessions",
                subtitle: "Slow and peaceful",
                width: 132,
                height: 76
            ) {
                selectSuggestion("relaxing gaming night longplay")
            }
            .position(
                x: size.width * 0.55,
                y: size.height * 0.70
            )
        }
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

// MARK: - Floating suggestion bubble

private struct DiscoveryGlassBubble: View {
    let title: String
    let subtitle: String
    let width: CGFloat
    let height: CGFloat
    var isCategory: Bool = false
    let onSelect: () -> Void

    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var isPressed = false
    @State private var drifting = false

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 5) {
                Text(title)
                    .font(.system(
                        size: isCategory ? 12 : 12,
                        weight: .semibold
                    ))
                    .foregroundStyle(
                        isPressed
                            ? Color.white
                            : CozyTheme.textPrimary.opacity(0.92)
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Text(subtitle)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(
                        CozyTheme.textSecondary.opacity(
                            isPressed ? 0.9 : 0.65
                        )
                    )
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(.horizontal, 12)
            .frame(width: width, height: height)
            .background {
                Capsule()
                    .fill(.clear)
                    .modifier(
                        AdaptiveBubbleGlass(
                            tint: isCategory
                                ? CozyTheme.warmAccent
                                : CozyTheme.secondaryAccent
                        )
                    )
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isPressed ? 0.72 : 0.42),
                                Color.white.opacity(0.06),
                                CozyTheme.warmAccent.opacity(
                                    isPressed ? 0.52 : 0.20
                                )
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isPressed ? 1.5 : 0.9
                    )
            }
            .overlay(alignment: .topLeading) {
                // Soft curved reflection on the glass surface.
                Ellipse()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(isPressed ? 0.25 : 0.13),
                                Color.white.opacity(0.015),
                                .clear
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(
                        width: width * 0.48,
                        height: height * 0.25
                    )
                    .rotationEffect(.degrees(-24))
                    .offset(x: width * 0.10, y: height * 0.09)
                    .allowsHitTesting(false)
            }
            .shadow(
                color: CozyTheme.warmAccent.opacity(
                    isPressed ? 0.24 : 0.07
                ),
                radius: isPressed ? 25 : 14,
                y: isPressed ? 7 : 4
            )
            .scaleEffect(isPressed ? 1.13 : 1)
            .blur(radius: isPressed ? 0 : 1.5)
            .opacity(isPressed ? 1 : 0.83)
            .offset(
                x: reduceMotion ? 0 : (drifting ? 5 : -5),
                y: reduceMotion ? 0 : (drifting ? -7 : 7)
            )
            .animation(
                .spring(response: 0.38, dampingFraction: 0.72),
                value: isPressed
            )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.18)
                .onChanged { _ in
                    withAnimation(.spring(
                        response: 0.38,
                        dampingFraction: 0.7
                    )) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(
                        response: 0.42,
                        dampingFraction: 0.75
                    )) {
                        isPressed = false
                    }
                }
        )
        .task {
            guard !reduceMotion else { return }

            withAnimation(
                .easeInOut(duration: 5.2)
                    .repeatForever(autoreverses: true)
            ) {
                drifting = true
            }
        }
        .accessibilityLabel("\(title), \(subtitle)")
    }
}

private struct AdaptiveBubbleGlass: ViewModifier {
    let tint: Color

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
                .glassEffect(
                    .regular
                        .tint(tint.opacity(0.13))
                        .interactive(),
                    in: .capsule
                )
        } else {
            content
                .background(.ultraThinMaterial, in: Capsule())
                .overlay {
                    Capsule()
                        .fill(tint.opacity(0.13))
                }
        }
    }
}
