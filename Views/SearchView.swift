//  SearchView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-08.

import SwiftUI

struct SearchView: View {
    @ObservedObject var store: DrowseStore

    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var results: [SleepVideo] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var selectedScope = SearchScope.videos

    private let youtubeService = YouTubeService()

    private enum SearchScope: String, CaseIterable {
        case videos = "Videos"
        case channels = "Channels"
        case audio = "Audio"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 17) {
                searchField

                Picker("Search type", selection: $selectedScope) {
                    ForEach(SearchScope.allCases, id: \.self) { scope in
                        Text(scope.rawValue).tag(scope)
                    }
                }
                .pickerStyle(.segmented)
                .tint(CozyTheme.warmAccent)
                .padding(.horizontal, 18)

                if selectedScope == .videos {
                    videoResults
                } else {
                    comingSoon
                }
            }
            .background(CozyTheme.background)
            .navigationTitle("Search")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(CozyTheme.warmAccent)
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private var searchField: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(CozyTheme.textSecondary)

            TextField(
                "Search videos...",
                text: $searchText
            )
            .foregroundStyle(CozyTheme.textPrimary)
            .submitLabel(.search)
            .onSubmit {
                Task {
                    await performSearch()
                }
            }

            if !searchText.isEmpty {
                Button {
                    searchText = ""
                    results = []
                    errorMessage = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(CozyTheme.textSecondary)
                }
            }

            Button {
                Task {
                    await performSearch()
                }
            } label: {
                Image(systemName: "arrow.right")
                    .foregroundStyle(CozyTheme.warmAccent)
            }
            .disabled(
                searchText.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty || isSearching
            )
        }
        .padding(13)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 13))
        .padding(.horizontal, 18)
        .padding(.top, 12)
    }

    @ViewBuilder
    private var videoResults: some View {
        if isSearching {
            ProgressView("Searching...")
                .tint(CozyTheme.warmAccent)
                .foregroundStyle(CozyTheme.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

        } else if let errorMessage {
            ContentUnavailableView(
                "Search failed",
                systemImage: "wifi.exclamationmark",
                description: Text(errorMessage)
            )

        } else if results.isEmpty {
            ContentUnavailableView(
                "Find something peaceful",
                systemImage: "magnifyingglass",
                description: Text(
                    "Search for videos, creators or relaxing sounds."
                )
            )

        } else {
            ScrollView {
                LazyVStack(spacing: 14) {
                    ForEach(results) { video in
                        Button {
                            dismiss()
                            store.openVideo(video)
                        } label: {
                            searchResultRow(video)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(18)
            }
        }
    }

    private func searchResultRow(_ video: SleepVideo) -> some View {
        HStack(spacing: 12) {
            AsyncImage(url: video.thumbnailURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                CozyTheme.elevatedSurface
            }
            .frame(width: 125, height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 9))

            VStack(alignment: .leading, spacing: 5) {
                Text(video.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .lineLimit(2)

                Text(video.channel)
                    .font(.caption)
                    .foregroundStyle(CozyTheme.textSecondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
    }

    private var comingSoon: some View {
        VStack(spacing: 12) {
            Image(
                systemName: selectedScope == .channels
                    ? "person.2"
                    : "waveform"
            )
            .font(.system(size: 34))
            .foregroundStyle(CozyTheme.warmAccent)

            Text(
                selectedScope == .channels
                    ? "Channel search is coming soon"
                    : "Drowse Audio is coming soon"
            )
            .font(.headline)
            .foregroundStyle(CozyTheme.textPrimary)

            Text(
                selectedScope == .channels
                    ? "Find and follow your favourite creators."
                    : "Discover audio made for winding down."
            )
            .font(.subheadline)
            .foregroundStyle(CozyTheme.textSecondary)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(25)
    }

    @MainActor
    private func performSearch() async {
        let query = searchText.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !query.isEmpty else { return }

        guard selectedScope == .videos else { return }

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
                    description: item.snippet.description ?? "",
                    customThumbnailURL: thumbnail.flatMap {
                        URL(string: $0.url)
                    },
                    badgeText: "Search"
                )
            }

        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
