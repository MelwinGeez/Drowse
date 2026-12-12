//  SearchResultsView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-12.
import SwiftUI

struct SearchResultsView: View {
    @ObservedObject var store: DrowseStore
    
    let query: String
    let results: [SleepVideo]
    let onBack: () -> Void
    let onSelectTab: (AppTab) -> Void
    
    @State private var showingFilters = false
    @State private var selectedDuration: ResultDurationFilter = .any
    @State private var selectedUploadDate: ResultDateFilter = .any
    @State private var selectedSort: ResultSortFilter = .relevance
    
    var body: some View {
        ZStack {
            CozyTheme.background
                .ignoresSafeArea()
            
            DrowseAmbientBackground()
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                header
                
                if filteredResults.isEmpty {
                    emptyResults
                } else {
                    resultsFeed
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .sheet(isPresented: $showingFilters) {
            SearchFiltersSheet(
                duration: $selectedDuration,
                uploadDate: $selectedUploadDate,
                sort: $selectedSort,
                onReset: {
                    selectedDuration = .any
                    selectedUploadDate = .any
                    selectedSort = .relevance
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .preferredColorScheme(.dark)
        }
    }
    
    // MARK: - Header
    
    private var header: some View {
        HStack {
            Button(action: onBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)
                    .frame(width: 42, height: 42)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Back to search")
            
            Spacer()
            
            Button {
                showingFilters = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                    
                    Text("Filters")
                        .font(.system(size: 13, weight: .semibold))
                    
                    if hasActiveFilters {
                        Circle()
                            .fill(CozyTheme.warmAccent)
                            .frame(width: 6, height: 6)
                    }
                }
                .foregroundStyle(
                    hasActiveFilters
                    ? CozyTheme.warmAccent
                    : CozyTheme.textPrimary
                )
                .padding(.horizontal, 15)
                .frame(height: 40)
                .background {
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.22, green: 0.16, blue: 0.12),
                                    Color(red: 0.15, green: 0.115, blue: 0.09)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                }
                .overlay {
                    Capsule()
                        .strokeBorder(
                            CozyTheme.warmAccent.opacity(0.20),
                            lineWidth: 0.8
                        )
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search filters")
        }
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .padding(.bottom, 4)
    }
    
    private var hasActiveFilters: Bool {
        selectedDuration != .any
        || selectedUploadDate != .any
        || selectedSort != .relevance
    }
    
    private var filteredResults: [SleepVideo] {
        var filtered = results.filter { video in
            let matchesDuration: Bool
            
            switch selectedDuration {
            case .any:
                matchesDuration = true

            case .short:
                matchesDuration = (video.durationSeconds ?? Int.max) < 240

            case .medium:
                if let duration = video.durationSeconds {
                    matchesDuration = duration >= 240 && duration <= 1200
                } else {
                    matchesDuration = false
                }

            case .long:
                matchesDuration = (video.durationSeconds ?? 0) > 1200
            }
            
            let matchesDate: Bool
            
            if let cutoff = selectedUploadDate.cutoffDate {
                matchesDate = (video.publishedAt ?? .distantPast) >= cutoff
            } else {
                matchesDate = true
            }
            
            return matchesDuration && matchesDate
        }
        
        switch selectedSort {
        case .relevance:
            break
            
        case .newest:
            filtered.sort {
                ($0.publishedAt ?? .distantPast)
                > ($1.publishedAt ?? .distantPast)
            }
            
        case .longest:
            filtered.sort {
                ($0.durationSeconds ?? 0) > ($1.durationSeconds ?? 0)
            }
            
        case .shortest:
            filtered.sort {
                ($0.durationSeconds ?? Int.max)
                < ($1.durationSeconds ?? Int.max)
            }
        }
        
        return filtered
    }
    
    // MARK: - Results feed
    
    private var resultsFeed: some View {
        ScrollView {
            LazyVStack(spacing: 19) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("SEARCH")
                        .font(.system(size: 10, weight: .semibold))
                        .tracking(2)
                        .foregroundStyle(CozyTheme.warmAccent)
                    
                    Text(query)
                        .font(.system(size: 21, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .lineLimit(2)
                    
                    Text("Videos matching your search")
                        .font(.system(size: 12))
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.bottom, 2)
                
                ForEach(filteredResults) { video in
                    SearchResultVideoCard(
                        video: video,
                        onSelectTab: onSelectTab,
                        store: store
                    )
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 5)
            .padding(.bottom, 30)
            .frame(maxWidth: 700)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
    }
    
    // MARK: - Empty results
    
    private var emptyResults: some View {
        VStack(spacing: 13) {
            Image(systemName: "moon.zzz")
                .font(.system(size: 42))
                .foregroundStyle(CozyTheme.warmAccent)
            
            Text(
                results.isEmpty
                ? "Try searching for something else."
                : "Try changing or clearing your filters."
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
    
    // MARK: - Search result video card
    
    private struct SearchResultVideoCard: View {
        let video: SleepVideo
        let onSelectTab: (AppTab) -> Void
        
        @ObservedObject var store: DrowseStore
        
        private let thumbnailCornerRadius: CGFloat = 15
        
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    store.openVideo(video)
                } label: {
                    thumbnailPreview
                }
                .buttonStyle(.plain)
                
                HStack(alignment: .center, spacing: 11) {
                    channelAvatar
                        .frame(width: 36, height: 36)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(video.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(CozyTheme.textPrimary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        
                        Text(video.channel)
                            .font(.system(size: 12))
                            .foregroundStyle(CozyTheme.textSecondary)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    videoOptions
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contextMenu {
                playlistContextMenu
            }
        }
        
        // MARK: - Thumbnail
        
        private var thumbnailPreview: some View {
            GeometryReader { geometry in
                thumbnail
                    .frame(
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                    .clipped()
            }
            .aspectRatio(16.0 / 9.0, contentMode: .fit)
            .clipShape(
                RoundedRectangle(cornerRadius: thumbnailCornerRadius)
            )
            .overlay(alignment: .bottomTrailing) {
                if let duration = video.durationText {
                    Text(duration)
                        .font(.system(size: 11, weight: .semibold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 4)
                        .background(
                            Color.black.opacity(0.55),
                            in: RoundedRectangle(cornerRadius: 4)
                        )
                        .padding(9)
                }
            }
            .contentShape(
                RoundedRectangle(cornerRadius: thumbnailCornerRadius)
            )
        }
        
        @ViewBuilder
        private var thumbnail: some View {
            if let url = video.thumbnailURL {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                        
                    case .failure:
                        thumbnailPlaceholder
                        
                    case .empty:
                        thumbnailPlaceholder
                            .overlay {
                                ProgressView()
                                    .tint(CozyTheme.warmAccent)
                            }
                        
                    @unknown default:
                        thumbnailPlaceholder
                    }
                }
            } else {
                thumbnailPlaceholder
            }
        }
        
        private var thumbnailPlaceholder: some View {
            Rectangle()
                .fill(CozyTheme.elevatedSurface)
                .overlay {
                    Image(systemName: "moon.stars")
                        .font(.system(size: 35))
                        .foregroundStyle(CozyTheme.warmAccent)
                }
        }
        
        // MARK: - Channel avatar
        
        private var channelAvatar: some View {
            AsyncImage(url: video.channelThumbnailURL) { image in
                image
                    .resizable()
                    .scaledToFill()
            } placeholder: {
                Circle()
                    .fill(CozyTheme.elevatedSurface)
                    .overlay {
                        Text(
                            String(video.channel.prefix(1)).uppercased()
                        )
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                    }
            }
            .frame(width: 36, height: 36)
            .clipShape(Circle())
            .overlay {
                Circle()
                    .strokeBorder(
                        Color.white.opacity(0.13),
                        lineWidth: 0.8
                    )
            }
        }
        
        // MARK: - Video options
        
        private var videoOptions: some View {
            Menu {
                Button {
                    store.toggleWatchLater(video)
                } label: {
                    Label(
                        store.isInWatchLater(video)
                        ? "Remove from Watch Later"
                        : "Watch Later",
                        systemImage: store.isInWatchLater(video)
                        ? "clock.badge.xmark"
                        : "clock"
                    )
                }
                
                Divider()
                
                if store.playlists.isEmpty {
                    Button {
                        onSelectTab(.playlists)
                    } label: {
                        Label(
                            "Create a playlist",
                            systemImage: "plus.rectangle.on.rectangle"
                        )
                    }
                } else {
                    ForEach(store.playlists) { playlist in
                        Button {
                            store.addToPlaylist(
                                video,
                                playlistID: playlist.id
                            )
                        } label: {
                            Label(
                                playlist.name,
                                systemImage: "rectangle.stack"
                            )
                        }
                    }
                }
            } label: {
                Image(systemName: "ellipsis.vertical")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(CozyTheme.textSecondary)
                    .frame(width: 36, height: 42, alignment: .trailing)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Video options")
        }
        
        @ViewBuilder
        private var playlistContextMenu: some View {
            if store.playlists.isEmpty {
                Button {
                    onSelectTab(.playlists)
                } label: {
                    Label(
                        "Create your first playlist",
                        systemImage: "plus.circle"
                    )
                }
            } else {
                ForEach(store.playlists) { playlist in
                    Button {
                        store.addToPlaylist(
                            video,
                            playlistID: playlist.id
                        )
                    } label: {
                        Label(
                            playlist.name,
                            systemImage: "rectangle.stack"
                        )
                    }
                }
            }
        }
    }
    
    private enum ResultDurationFilter: String, CaseIterable, Identifiable {
        case any = "Any length"
        case short = "Under 4 minutes"
        case medium = "4–20 minutes"
        case long = "Over 20 minutes"
        
        var id: String { rawValue }
    }
    
    private enum ResultDateFilter: String, CaseIterable, Identifiable {
        case any = "Any time"
        case today = "Today"
        case week = "This week"
        case month = "This month"
        case year = "This year"
        
        var id: String { rawValue }
        
        var cutoffDate: Date? {
            let calendar = Calendar.current
            let now = Date()
            
            switch self {
            case .any:
                return nil
            case .today:
                return calendar.startOfDay(for: now)
            case .week:
                return calendar.date(byAdding: .day, value: -7, to: now)
            case .month:
                return calendar.date(byAdding: .month, value: -1, to: now)
            case .year:
                return calendar.date(byAdding: .year, value: -1, to: now)
            }
        }
    }
    
    private enum ResultSortFilter: String, CaseIterable, Identifiable {
        case relevance = "Relevance"
        case newest = "Newest first"
        case longest = "Longest first"
        case shortest = "Shortest first"
        
        var id: String { rawValue }
    }
    
    private struct SearchFiltersSheet: View {
        @Binding var duration: ResultDurationFilter
        @Binding var uploadDate: ResultDateFilter
        @Binding var sort: ResultSortFilter
        
        @Environment(\.dismiss) private var dismiss
        
        let onReset: () -> Void
        
        var body: some View {
            NavigationStack {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(red: 0.16, green: 0.115, blue: 0.09),
                            CozyTheme.background,
                            Color(red: 0.11, green: 0.085, blue: 0.07)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()
                    
                    Form {
                        Section {
                            Picker("Duration", selection: $duration) {
                                ForEach(ResultDurationFilter.allCases) { option in
                                    Text(option.rawValue).tag(option)
                                }
                            }
                            
                            Picker("Upload date", selection: $uploadDate) {
                                ForEach(ResultDateFilter.allCases) { option in
                                    Text(option.rawValue).tag(option)
                                }
                            }
                            
                            Picker("Sort by", selection: $sort) {
                                ForEach(ResultSortFilter.allCases) { option in
                                    Text(option.rawValue).tag(option)
                                }
                            }
                        } header: {
                            Text("Refine your search")
                                .foregroundStyle(CozyTheme.warmAccent)
                        } footer: {
                            Text("These filters apply to the results currently loaded.")
                                .foregroundStyle(CozyTheme.textSecondary)
                        }
                        
                        Section {
                            Button("Reset all filters", action: onReset)
                                .foregroundStyle(CozyTheme.warmAccent)
                        }
                    }
                    .scrollContentBackground(.hidden)
                }
                .navigationTitle("Filters")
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
        }
    }
}
