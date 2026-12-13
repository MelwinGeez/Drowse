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
    @State private var selectedFeedLength: ResultFeedLengthFilter = .thirtyMinutes
    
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
        .onAppear {
            selectedFeedLength = .from(
                seconds: store.maximumFeedDurationSeconds
            )
        }
        .sheet(isPresented: $showingFilters) {
            SearchFiltersSheet(
                duration: selectedDuration,
                uploadDate: selectedUploadDate,
                sort: selectedSort,
                feedLength: selectedFeedLength,
                onApply: { duration, uploadDate, sort, feedLength in
                    selectedDuration = duration
                    selectedUploadDate = uploadDate
                    selectedSort = sort
                    selectedFeedLength = feedLength

                    store.maximumFeedDurationSeconds = feedLength.seconds
                }
            )
            .presentationDetents([.large])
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
    
    private var filtersButton: some View {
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
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background {
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.34, green: 0.25, blue: 0.19)
                                    .opacity(0.52),
                                Color(red: 0.25, green: 0.19, blue: 0.15)
                                    .opacity(0.38)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .overlay {
                Capsule()
                    .strokeBorder(
                        CozyTheme.warmAccent.opacity(
                            hasActiveFilters ? 0.34 : 0.15
                        ),
                        lineWidth: 0.8
                    )
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Search filters")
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

                HStack {
                    Spacer()
                    filtersButton
                }
                .padding(.top, -7)
                .padding(.bottom, -7)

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
    
    private enum ResultFeedLengthFilter: String, CaseIterable, Identifiable {
        case fifteenMinutes = "15 minutes"
        case thirtyMinutes = "30 minutes"
        case fortyFiveMinutes = "45 minutes"
        case oneHour = "1 hour"
        case twoHours = "2 hours"
        case fourHours = "4 hours"
        case eightHours = "8 hours"
        case unlimited = "Unlimited"

        var id: String { rawValue }

        var seconds: Int {
            switch self {
            case .fifteenMinutes: return 15 * 60
            case .thirtyMinutes: return 30 * 60
            case .fortyFiveMinutes: return 45 * 60
            case .oneHour: return 60 * 60
            case .twoHours: return 2 * 60 * 60
            case .fourHours: return 4 * 60 * 60
            case .eightHours: return 8 * 60 * 60
            case .unlimited: return 0
            }
        }

        static func from(seconds: Int) -> Self {
            switch seconds {
            case 15 * 60: return .fifteenMinutes
            case 45 * 60: return .fortyFiveMinutes
            case 60 * 60: return .oneHour
            case 2 * 60 * 60: return .twoHours
            case 4 * 60 * 60: return .fourHours
            case 8 * 60 * 60: return .eightHours
            case 0: return .unlimited
            default: return .thirtyMinutes
            }
        }
    }
    
    private struct SearchFiltersSheet: View {
        @Environment(\.dismiss) private var dismiss

        @State private var feedLength: ResultFeedLengthFilter
        @State private var duration: ResultDurationFilter
        @State private var uploadDate: ResultDateFilter
        @State private var sort: ResultSortFilter
        @State private var expandedFilter: FilterField? = nil

        private enum FilterField: Hashable {
            case duration
            case uploadDate
            case sort
            case feedLength
        }

        let onApply: (
            ResultDurationFilter,
            ResultDateFilter,
            ResultSortFilter,
            ResultFeedLengthFilter
        ) -> Void

        init(
            duration: ResultDurationFilter,
            uploadDate: ResultDateFilter,
            sort: ResultSortFilter,
            feedLength: ResultFeedLengthFilter,
            onApply: @escaping (
                ResultDurationFilter,
                ResultDateFilter,
                ResultSortFilter,
                ResultFeedLengthFilter
            ) -> Void
        ) {
            _duration = State(initialValue: duration)
            _uploadDate = State(initialValue: uploadDate)
            _sort = State(initialValue: sort)
            _feedLength = State(initialValue: feedLength)
            self.onApply = onApply
        }

        var body: some View {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.17, green: 0.12, blue: 0.095),
                        CozyTheme.background,
                        Color(red: 0.115, green: 0.09, blue: 0.075)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                VStack(spacing: 0) {
                    header

                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            filterRow(
                                title: "Duration",
                                selection: $duration,
                                options: ResultDurationFilter.allCases,
                                field: .duration
                            )

                            filterDivider

                            filterRow(
                                title: "Upload date",
                                selection: $uploadDate,
                                options: ResultDateFilter.allCases,
                                field: .uploadDate
                            )

                            filterDivider

                            filterRow(
                                title: "Sort by",
                                selection: $sort,
                                options: ResultSortFilter.allCases,
                                field: .sort
                            )
                            
                            filterRow(
                                title: "Feed length",
                                selection: $feedLength,
                                options: ResultFeedLengthFilter.allCases,
                                field: .feedLength
                            )

                            Button {
                                var transaction = Transaction()
                                transaction.animation = nil

                                withTransaction(transaction) {
                                    duration = .any
                                    uploadDate = .any
                                    sort = .relevance
                                    expandedFilter = nil
                                }
                            } label: {
                                Text("Reset filters")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(CozyTheme.warmAccent)
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 24)

                            Text("Filters apply to the results currently loaded.")
                                .font(.system(size: 11))
                                .foregroundStyle(
                                    CozyTheme.textSecondary.opacity(0.75)
                                )
                                .padding(.top, 12)
                        }
                        .padding(.horizontal, 23)
                        .padding(.top, 16)
                        .padding(.bottom, 30)
                    }
                    .scrollIndicators(.hidden)
                }
            }
            .presentationBackground(.clear)
            .preferredColorScheme(.dark)
        }

        private var header: some View {
            HStack {
                Text("Filters")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(CozyTheme.textPrimary)

                Spacer()

                Button {
                    onApply(duration, uploadDate, sort, feedLength)
                    feedLength = .thirtyMinutes
                    dismiss()
                } label: {
                    Text("Apply")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(minWidth: 96, minHeight: 38)
                        .background {
                            RoundedRectangle(cornerRadius: 11)
                                .fill(
                                    Color(
                                        red: 0.46,
                                        green: 0.31,
                                        blue: 0.22
                                    )
                                    .opacity(0.92)
                                )
                        }
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 23)
            .padding(.top, 17)
            .padding(.bottom, 10)
        }

        private var filterDivider: some View {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
                .padding(.vertical, 3)
        }

        private func filterRow<Option: RawRepresentable & CaseIterable & Identifiable>(
            title: String,
            selection: Binding<Option>,
            options: Option.AllCases,
            field: FilterField
        ) -> some View
        where
            Option.RawValue == String,
            Option.AllCases: RandomAccessCollection,
            Option.AllCases.Element == Option {

            let isExpanded = expandedFilter == field

            return VStack(spacing: 0) {
                // Main row: title, selected value and arrow.
                Button {
                    withAnimation(.easeInOut(duration: 0.28)) {
                        expandedFilter = isExpanded ? nil : field
                    }
                } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 5) {
                            Text(title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(CozyTheme.textPrimary)

                            Text(selection.wrappedValue.rawValue)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(CozyTheme.warmAccent)
                        }

                        Spacer(minLength: 12)

                        Image(systemName: "chevron.down")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(CozyTheme.textSecondary.opacity(0.8))
                            .rotationEffect(.degrees(isExpanded ? 180 : 0))
                    }
                    .padding(.vertical, 17)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                // Dropdown options.
                if isExpanded {
                    VStack(spacing: 0) {
                        ForEach(options) { option in
                            Button {
                                selection.wrappedValue = option

                                withAnimation(.easeInOut(duration: 0.28)) {
                                    expandedFilter = nil
                                }
                            } label: {
                                HStack {
                                    Text(option.rawValue)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(
                                            selection.wrappedValue.id == option.id
                                                ? CozyTheme.warmAccent
                                                : CozyTheme.textPrimary
                                        )

                                    Spacer()

                                    if selection.wrappedValue.id == option.id {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(CozyTheme.warmAccent)
                                    }
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background {
                        RoundedRectangle(cornerRadius: 11)
                            .fill(
                                LinearGradient(
                                    colors: [
                                        Color(red: 0.57, green: 0.38, blue: 0.26),
                                        Color(red: 0.39, green: 0.25, blue: 0.18)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay {
                                RoundedRectangle(cornerRadius: 11)
                                    .strokeBorder(
                                        CozyTheme.warmAccent.opacity(0.24),
                                        lineWidth: 0.8
                                    )
                            }
                    }
                    .overlay {
                        RoundedRectangle(cornerRadius: 13)
                            .strokeBorder(
                                CozyTheme.warmAccent.opacity(0.13),
                                lineWidth: 0.8
                            )
                    }
                    .transition(
                        .move(edge: .top).combined(with: .opacity)
                    )
                }
            }
        }
    }
}
