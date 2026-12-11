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
        .padding(.horizontal, 19)
        .frame(height: 62)
        .background {
            RoundedRectangle(cornerRadius: 22)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 22)
                        .fill(CozyTheme.surface.opacity(0.52))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 22)
                        .strokeBorder(
                            CozyTheme.warmAccent.opacity(0.32),
                            lineWidth: 1
                        )
                }
        }
        .shadow(
            color: CozyTheme.warmAccent.opacity(0.10),
            radius: 25,
            y: 7
        )
    }

    // MARK: - Discovery bubbles

    private func discoveryLayout(in size: CGSize) -> some View {
        let centerX = size.width / 2
        let bubbleY = size.height * 0.255
        let categoryY = size.height * 0.68

        return ZStack {
            // Fine connecting lines, behind the bubbles.
            Canvas { context, canvasSize in
                let categoryPoint = CGPoint(
                    x: centerX,
                    y: categoryY
                )

                let bubblePoints = [
                    CGPoint(x: centerX - canvasSize.width * 0.30, y: bubbleY),
                    CGPoint(x: centerX, y: bubbleY - 15),
                    CGPoint(x: centerX + canvasSize.width * 0.30, y: bubbleY)
                ]

                for point in bubblePoints {
                    var path = Path()
                    path.move(to: point)
                    path.addLine(to: categoryPoint)

                    context.stroke(
                        path,
                        with: .color(CozyTheme.warmAccent.opacity(0.20)),
                        style: StrokeStyle(
                            lineWidth: 1,
                            lineCap: .round
                        )
                    )
                }

                // Small central connection point.
                let dot = CGRect(
                    x: centerX - 3,
                    y: categoryY - 3,
                    width: 6,
                    height: 6
                )

                context.fill(
                    Path(ellipseIn: dot),
                    with: .color(CozyTheme.warmAccent.opacity(0.65))
                )
            }

            HStack(spacing: 8) {
                FloatingSearchBubble(
                    title: "GAMING",
                    suggestions: [
                        "Cozy gaming",
                        "No commentary",
                        "Longplay",
                        "Relaxing gameplay"
                    ],
                    width: size.width * 0.29
                ) { suggestion in
                    selectSuggestion(suggestion)
                }

                FloatingSearchBubble(
                    title: "RAIN",
                    suggestions: [
                        "Rain on windows",
                        "Gentle thunder",
                        "Cabin rain",
                        "Night rainfall"
                    ],
                    width: size.width * 0.29
                ) { suggestion in
                    selectSuggestion(suggestion)
                }

                FloatingSearchBubble(
                    title: "STORIES",
                    suggestions: [
                        "Sleep stories",
                        "Space journeys",
                        "Soft narration",
                        "Bedtime tales"
                    ],
                    width: size.width * 0.29
                ) { suggestion in
                    selectSuggestion(suggestion)
                }
            }
            .position(x: centerX, y: bubbleY)

            // Main category bubble.
            Button {
                selectSuggestion("Relaxing videos for sleep")
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 15))

                    Text("EXPLORE")
                        .font(.system(size: 12, weight: .semibold))
                        .tracking(2)
                }
                .foregroundStyle(CozyTheme.textPrimary)
                .padding(.horizontal, 27)
                .frame(height: 53)
                .background {
                    Capsule()
                        .fill(.ultraThinMaterial)
                        .overlay {
                            Capsule()
                                .fill(CozyTheme.surface.opacity(0.65))
                        }
                        .overlay {
                            Capsule()
                                .strokeBorder(
                                    CozyTheme.warmAccent.opacity(0.38),
                                    lineWidth: 1
                                )
                        }
                }
                .shadow(
                    color: CozyTheme.warmAccent.opacity(0.12),
                    radius: 18,
                    y: 5
                )
            }
            .buttonStyle(.plain)
            .position(x: centerX, y: categoryY)

            Text("A little inspiration for tonight")
                .font(.system(size: 12))
                .foregroundStyle(CozyTheme.textSecondary.opacity(0.75))
                .position(
                    x: centerX,
                    y: categoryY + 53
                )
        }
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(true)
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

private struct FloatingSearchBubble: View {
    let title: String
    let suggestions: [String]
    let width: CGFloat
    let onSelect: (String) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var suggestionIndex = 0
    @State private var isVisible = true
    @State private var isPressed = false
    @State private var drifting = false

    var body: some View {
        Button {
            onSelect(suggestions[suggestionIndex])
        } label: {
            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.5)
                    .foregroundStyle(CozyTheme.warmAccent.opacity(0.9))

                Text(suggestions[suggestionIndex])
                    .font(.system(
                        size: isPressed ? 14 : 12,
                        weight: .medium
                    ))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .opacity(isVisible ? 1 : 0)
                    .blur(radius: isVisible ? 0 : 5)
            }
            .padding(.horizontal, 9)
            .frame(width: width, height: isPressed ? 116 : 101)
            .background {
                RoundedRectangle(cornerRadius: 25)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 25)
                            .fill(
                                CozyTheme.surface.opacity(
                                    isPressed ? 0.88 : 0.53
                                )
                            )
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 25)
                            .strokeBorder(
                                CozyTheme.warmAccent.opacity(
                                    isPressed ? 0.65 : 0.22
                                ),
                                lineWidth: isPressed ? 1.5 : 0.8
                            )
                    }
            }
            .shadow(
                color: CozyTheme.warmAccent.opacity(
                    isPressed ? 0.23 : 0.06
                ),
                radius: isPressed ? 23 : 10,
                y: isPressed ? 5 : 2
            )
            .scaleEffect(isPressed ? 1.12 : 1)
            .offset(
                x: reduceMotion ? 0 : (drifting ? 5 : -5),
                y: reduceMotion ? 0 : (drifting ? -7 : 7)
            )
            .animation(
                .spring(response: 0.3, dampingFraction: 0.7),
                value: isPressed
            )
        }
        .buttonStyle(.plain)
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.12)
                .onChanged { _ in
                    withAnimation(.spring(
                        response: 0.3,
                        dampingFraction: 0.68
                    )) {
                        isPressed = true
                    }
                }
                .onEnded { _ in
                    withAnimation(.spring(
                        response: 0.35,
                        dampingFraction: 0.72
                    )) {
                        isPressed = false
                    }
                }
        )
        .task {
            guard !reduceMotion else { return }

            withAnimation(
                .easeInOut(duration: 4.5)
                    .repeatForever(autoreverses: true)
            ) {
                drifting = true
            }

            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 4_000_000_000)

                guard !Task.isCancelled else { return }

                withAnimation(.easeInOut(duration: 0.8)) {
                    isVisible = false
                }

                try? await Task.sleep(nanoseconds: 850_000_000)

                guard !Task.isCancelled else { return }

                suggestionIndex = (suggestionIndex + 1) % suggestions.count

                withAnimation(.easeInOut(duration: 1.0)) {
                    isVisible = true
                }
            }
        }
    }
}
