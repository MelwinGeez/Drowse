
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

    private let suggestions = [
        "Cozy gaming",
        "Rain sounds",
        "ASMR",
        "Fireplace",
        "Sleep stories"
    ]

    var body: some View {
        ZStack {
            searchBackground

            VStack(spacing: 0) {
                header

                searchField
                    .padding(.horizontal, 22)
                    .padding(.top, 22)

                if searchText.isEmpty {
                    suggestionsView
                } else {
                    resultsView
                }

                Spacer(minLength: 0)
            }
            .padding(.top, 12)
        }
        .ignoresSafeArea(.keyboard, edges: .bottom)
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
            CozyTheme.backgroundGradient

            DrowseAmbientBackground()
                .blur(radius: 35)
                .opacity(0.65)

            DrowseAmbientHeader()
                .blur(radius: 30)
                .opacity(0.7)

            CozyTheme.background
                .opacity(0.28)
        }
        .ignoresSafeArea()
    }

    // MARK: - Header

    private var header: some View {
        HStack {
            HStack(spacing: 9) {
                Image(systemName: "moon.stars.fill")
                    .foregroundStyle(CozyTheme.warmAccent)

                Text("Search")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
            }

            Spacer()

            Button(action: onDismiss) {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(CozyTheme.textSecondary)
                    .frame(width: 38, height: 38)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close search")
        }
        .padding(.horizontal, 24)
        .padding(.top, 8)
    }

    // MARK: - Search field

    private var searchField: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(CozyTheme.warmAccent)

            TextField(
                "Videos, creators, sounds...",
                text: $searchText
            )
            .font(.system(size: 17))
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
                    searchTask?.cancel()
                    results = []
                    errorMessage = nil
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 17)
        .frame(height: 58)
        .background {
            RoundedRectangle(cornerRadius: 19)
                .fill(.ultraThinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: 19)
                        .fill(CozyTheme.surface.opacity(0.55))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 19)
                        .strokeBorder(
                            CozyTheme.warmAccent.opacity(0.22),
                            lineWidth: 1
                        )
                }
        }
        .shadow(
            color: .black.opacity(0.16),
            radius: 22,
            y: 8
        )
    }

    // MARK: - Suggestions

    private var suggestionsView: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text("EXPLORE")
                .font(.system(size: 11, weight: .semibold))
                .tracking(2)
                .foregroundStyle(CozyTheme.textSecondary.opacity(0.8))

            VStack(spacing: 0) {
                ForEach(suggestions, id: \.self) { suggestion in
                    Button {
                        searchText = suggestion
                        startSearch()
                    } label: {
                        HStack(spacing: 13) {
                            Image(systemName: "sparkle")
                                .foregroundStyle(CozyTheme.warmAccent)
                                .frame(width: 22)

                            Text(suggestion)
                                .foregroundStyle(CozyTheme.textPrimary)

                            Spacer()

                            Image(systemName: "arrow.up.left")
                                .font(.system(size: 12))
                                .foregroundStyle(
                                    CozyTheme.textSecondary.opacity(0.6)
                                )
                        }
                        .padding(.vertical, 15)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if suggestion != suggestions.last {
                        Divider()
                            .overlay(CozyTheme.border)
                    }
                }
            }
        }
        .padding(.horizontal, 27)
        .padding(.top, 34)
    }

    // MARK: - Results

    @ViewBuilder
    private var resultsView: some View {
        if isSearching {
            VStack(spacing: 13) {
                ProgressView()
                    .tint(CozyTheme.warmAccent)
                    .scaleEffect(1.15)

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
            .padding(.top, 45)

        } else if results.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "sparkle.magnifyingglass")
                    .font(.system(size: 32))
                    .foregroundStyle(CozyTheme.warmAccent)

                Text("Ready when you are")
                    .font(.headline)
                    .foregroundStyle(CozyTheme.textPrimary)

                Text("Press Search to discover something new.")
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
                .padding(.top, 25)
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
