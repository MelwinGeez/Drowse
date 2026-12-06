import SwiftUI
import Combine
import WebKit
import MediaPlayer
import AVFoundation

// MARK: - Cozy Dark-Grey Theme

private enum CozyTheme {
    static let background = Color(red: 0.08, green: 0.085, blue: 0.10)      // #141518
    static let surface = Color(red: 0.125, green: 0.132, blue: 0.155)        // #202227
    static let elevatedSurface = Color(red: 0.165, green: 0.175, blue: 0.20) // #2A2C33
    static let border = Color.white.opacity(0.09)
    static let warmAccent = Color(red: 0.95, green: 0.78, blue: 0.44)
    static let textPrimary = Color(red: 0.95, green: 0.95, blue: 0.96)
    static let textSecondary = Color(red: 0.68, green: 0.70, blue: 0.74)
}

// MARK: - Models

enum SleepCategory: String, CaseIterable, Identifiable {
    case forYou = "For you"
    case gaming = "Gaming"
    case rain = "Rain"
    case ocean = "Ocean"
    case fireplace = "Fireplace"
    case nature = "Nature"
    case whiteNoise = "White noise"
    case asmr = "ASMR"
    case sleepMusic = "Sleep music"
    case lofi = "Lo-fi"
    case stories = "Stories"
    case space = "Space"
    case cozyRooms = "Cozy rooms"

    var id: String { rawValue }
}

enum AppTab: String, CaseIterable {
    case home = "Home"
    case history = "History"
    case you = "You"

    var icon: String {
        switch self {
        case .home: return "house"
        case .history: return "clock.arrow.circlepath"
        case .you: return "person.crop.circle"
        }
    }
}

struct SleepVideo: Identifiable, Hashable {
    let id: String
    let youtubeID: String
    let title: String
    let channel: String
    let category: SleepCategory
    let duration: String
    let viewsText: String
    let accentSymbol: String
    let description: String

    var thumbnailURL: URL? {
        URL(string: "https://img.youtube.com/vi/\(youtubeID)/hqdefault.jpg")
    }
}

struct VideoComment: Identifiable {
    let id = UUID()
    let author: String
    let timeAgo: String
    let text: String
}

// MARK: - YouTube IFrame Player WebView (Swap with YouTubePlayerKit's YouTubePlayerView anytime)

struct YouTubeIFrameWebView: UIViewRepresentable {
    let videoID: String
    @Binding var isPlaying: Bool

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.scrollView.isScrollEnabled = false
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        if context.coordinator.loadedVideoID != videoID {
            context.coordinator.loadedVideoID = videoID
            let html = """
            <!DOCTYPE html>
            <html>
            <head>
              <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
              <style>
                html, body, #player {
                  margin: 0; padding: 0; width: 100%; height: 100%;
                  background-color: #000; overflow: hidden;
                }
              </style>
            </head>
            <body>
              <div id="player"></div>
              <script src="https://www.youtube.com/iframe_api"></script>
              <script>
                var player;
                function onYouTubeIframeAPIReady() {
                  player = new YT.Player('player', {
                    videoId: '\(videoID)',
                    playerVars: {
                      playsinline: 1,
                      rel: 0,
                      modestbranding: 1
                    },
                    events: {
                      'onReady': function(event) {
                        if (\(isPlaying ? "true" : "false")) {
                          event.target.playVideo();
                        }
                      }
                    }
                  });
                }
                function setPlayback(play) {
                  if (!player || typeof player.playVideo !== 'function') return;
                  if (play) { player.playVideo(); } else { player.pauseVideo(); }
                }
              </script>
            </body>
            </html>
            """
            webView.loadHTMLString(html, baseURL: URL(string: "https://www.youtube.com"))
        } else {
            let js = "setPlayback(\(isPlaying ? "true" : "false"));"
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    final class Coordinator {
        var loadedVideoID: String?
    }
}

// MARK: - App State & Sleep/Audio Store

@MainActor
final class DrowseStore: ObservableObject {
    @Published var selectedTab: AppTab = .home
    @Published var selectedCategory: SleepCategory = .forYou
    @Published var homeVideos: [SleepVideo] = []
    @Published var historyVideos: [SleepVideo] = []
    @Published var savedVideoIDs: Set<String> = []
    @Published var followedChannels: Set<String> = ["Sleepy Longplays"]
    @Published var likedVideoIDs: Set<String> = []
    @Published var dislikedVideoIDs: Set<String> = []

    // Active video & live sleep/audio controls
    @Published var activeVideo: SleepVideo?
    @Published var isPlaying: Bool = true
    @Published var sleepMinutesRemaining: Int? = 30
    @Published var fadeOutSeconds: Int = 60
    @Published var blackoutWhenTimerEnds: Bool = true
    @Published var isScreenBlackedOut: Bool = false
    @Published var maxVolumeCap: Double = 0.45
    @Published var softTrebleEnabled: Bool = true
    @Published var trebleWarmth: Double = 0.65

    private var timerTask: Task<Void, Never>?
    private var poolCursor: Int = 0

    // Replace these youtubeID values with real embeddable YouTube video IDs from your catalog/API
    private let catalog: [SleepVideo] = [
        SleepVideo(
            id: "vid-1",
            youtubeID: "jfKfPfyJRdk",
            title: "Stardew Valley 1.6 No Commentary Longplay • Cozy Gameplay for Sleep",
            channel: "Billy's Cozy Quest",
            category: .gaming,
            duration: "10:10:13",
            viewsText: "18.7K views • 10 months ago",
            accentSymbol: "gamecontroller.fill",
            description: "Calm, unhurried farming and town life with no commentary, gentle sound effects, and steady pacing designed for winding down."
        ),
        SleepVideo(
            id: "vid-2",
            youtubeID: "nMfP62gi2block",
            title: "White Noise 3 Hour Long",
            channel: "White Noise • Topic",
            category: .whiteNoise,
            duration: "3:00:29",
            viewsText: "12.8M views • 8 years ago",
            accentSymbol: "waveform",
            description: "Consistent broadband soundscape to mask sudden room or street noises while resting."
        ),
        SleepVideo(
            id: "vid-3",
            youtubeID: "mPZkdNFkNps",
            title: "Rainy Night in a Secret Attic Bedroom | Rain & Thunder Sounds for Sleep",
            channel: "Cozy Rain",
            category: .rain,
            duration: "8:02:00",
            viewsText: "37.4K views • 7 months ago",
            accentSymbol: "cloud.rain.fill",
            description: "Soft steady rainfall against an attic window with distant, low-rumble thunder."
        ),
        SleepVideo(
            id: "vid-4",
            youtubeID: "4xDzrJKXOOY",
            title: "Quiet Hufflepuff Herbology Year | Hogwarts Legacy 100% Longplay | No Commentary",
            channel: "Sleepy Longplays",
            category: .gaming,
            duration: "1:16:13:26",
            viewsText: "43.6K views",
            accentSymbol: "sparkles",
            description: "Slow-paced exploration and greenhouse ambience with zero voiceover or loud combat spikes."
        ),
        SleepVideo(
            id: "vid-5",
            youtubeID: "5qap5aO4i9A",
            title: "Deep Sleep Story: Bedtime Stories For Grown Ups",
            channel: "Jason Stephenson - Guided Sleep Meditation",
            category: .stories,
            duration: "3:00:06",
            viewsText: "419K views",
            accentSymbol: "moon.stars.fill",
            description: "Slow, soothing narration intended to help quiet racing thoughts at bedtime."
        )
    ]

    init() {
        loadInitialFeed()
        startSleepTimerLoop()
    }

    deinit {
        timerTask?.cancel()
    }

    func loadInitialFeed() {
        homeVideos = filteredCatalog()
    }

    func selectCategory(_ category: SleepCategory) {
        selectedCategory = category
        homeVideos = filteredCatalog()
    }

    func refreshFeed() async {
        try? await Task.sleep(for: .milliseconds(350))
        poolCursor = (poolCursor + 1) % max(1, catalog.count)
        let base = filteredCatalog()
        if base.count > 1 {
            let shift = poolCursor % base.count
            homeVideos = Array(base[shift...]) + Array(base[..<shift])
        } else {
            homeVideos = base
        }
    }

    func appendMoreVideos() {
        let extras = filteredCatalog().map { item in
            SleepVideo(
                id: "\(item.id)-page-\(homeVideos.count)",
                youtubeID: item.youtubeID,
                title: item.title,
                channel: item.channel,
                category: item.category,
                duration: item.duration,
                viewsText: item.viewsText,
                accentSymbol: item.accentSymbol,
                description: item.description
            )
        }
        homeVideos.append(contentsOf: extras)
    }

    func openVideo(_ video: SleepVideo) {
        activeVideo = video
        isPlaying = true
        isScreenBlackedOut = false
        recordHistory(video)
    }

    func recordHistory(_ video: SleepVideo) {
        historyVideos.removeAll { $0.id == video.id }
        historyVideos.insert(video, at: 0)
    }

    private func filteredCatalog() -> [SleepVideo] {
        guard selectedCategory != .forYou else { return catalog }
        let matching = catalog.filter { $0.category == selectedCategory }
        return matching.isEmpty ? catalog : matching
    }

    private func startSleepTimerLoop() {
        timerTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(60))
                guard let self else { return }
                if let remaining = self.sleepMinutesRemaining, self.isPlaying {
                    if remaining > 1 {
                        self.sleepMinutesRemaining = remaining - 1
                    } else {
                        self.sleepMinutesRemaining = nil
                        self.isPlaying = false
                        if self.blackoutWhenTimerEnds {
                            withAnimation(.easeInOut(duration: 0.8)) {
                                self.isScreenBlackedOut = true
                            }
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Root View

struct ContentView: View {
    @StateObject private var store = DrowseStore()

    private var isPresentingPlayer: Binding<Bool> {
        Binding(
            get: { store.activeVideo != nil },
            set: { if !$0 { store.activeVideo = nil } }
        )
    }

    var body: some View {
        ZStack {
            CozyTheme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                TopBrandBar(onResetHome: {
                    store.selectedTab = .home
                    store.selectCategory(.forYou)
                })

                Group {
                    switch store.selectedTab {
                    case .home:
                        HomeFeedView(store: store)
                    case .history:
                        HistoryView(store: store)
                    case .you:
                        YouView(store: store)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                BottomNavBar(selectedTab: $store.selectedTab)
            }

            if store.isScreenBlackedOut {
                ZStack {
                    Color.black.ignoresSafeArea()
                    VStack(spacing: 12) {
                        Image(systemName: "moon.zzz.fill")
                            .font(.title2)
                            .foregroundStyle(.white.opacity(0.28))
                        Text("Tap anywhere to wake screen")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.28))
                    }
                }
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.3)) {
                        store.isScreenBlackedOut = false
                    }
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .preferredColorScheme(.dark)
        .fullScreenCover(isPresented: isPresentingPlayer) {
            if let video = store.activeVideo {
                VideoPlayerSheet(store: store, video: video)
            }
        }
    }
}

// MARK: - Top & Bottom Chrome

struct TopBrandBar: View {
    let onResetHome: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Button(action: onResetHome) {
                HStack(spacing: 10) {
                    ZStack {
                        Circle()
                            .fill(CozyTheme.warmAccent)
                            .frame(width: 30, height: 30)
                        Image(systemName: "moon.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(CozyTheme.background)
                    }
                    Text("Drowse")
                        .font(.title3.bold())
                        .foregroundStyle(CozyTheme.textPrimary)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            Image(systemName: "sparkles")
                .font(.subheadline)
                .foregroundStyle(CozyTheme.warmAccent.opacity(0.85))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(CozyTheme.surface)
        .overlay(Divider().opacity(CozyTheme.border), alignment: .bottom)
    }
}

struct BottomNavBar: View {
    @Binding var selectedTab: AppTab

    var body: some View {
        HStack {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Button {
                    selectedTab = tab
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: selectedTab == tab ? .semibold : .regular))
                        Text(tab.rawValue)
                            .font(.caption2.weight(selectedTab == tab ? .semibold : .regular))
                    }
                    .foregroundStyle(selectedTab == tab ? CozyTheme.warmAccent : CozyTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
                .buttonStyle(.plain)
            }
        }
        .background(CozyTheme.surface)
        .overlay(Divider().opacity(CozyTheme.border), alignment: .top)
    }
}

// MARK: - Home Feed

struct HomeFeedView: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(SleepCategory.allCases) { category in
                            let isSelected = store.selectedCategory == category
                            Button {
                                store.selectCategory(category)
                            } label: {
                                Text(category.rawValue)
                                    .font(.footnote.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 8)
                                    .background(
                                        isSelected
                                            ? CozyTheme.warmAccent
                                            : CozyTheme.elevatedSurface
                                    )
                                    .foregroundStyle(
                                        isSelected
                                            ? CozyTheme.background
                                            : CozyTheme.textPrimary
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Can’t find the right video to fall asleep to?")
                        .font(.title2.bold())
                        .foregroundStyle(CozyTheme.textPrimary)
                    Text("Pull down for a fresh set, or pick a topic above.")
                        .font(.footnote)
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .padding(.horizontal, 16)

                LazyVStack(spacing: 18) {
                    ForEach(store.homeVideos) { video in
                        VideoCardRow(video: video) {
                            store.openVideo(video)
                        }
                        .padding(.horizontal, 16)
                    }

                    Button {
                        store.appendMoreVideos()
                    } label: {
                        Text("Load more calm videos")
                            .font(.footnote.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(CozyTheme.elevatedSurface)
                            .foregroundStyle(CozyTheme.textPrimary)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .padding(.horizontal, 16)
                    .padding(.top, 4)
                }
                .padding(.bottom, 24)
            }
            .padding(.top, 8)
        }
        .refreshable {
            await store.refreshFeed()
        }
    }
}

struct VideoCardRow: View {
    let video: SleepVideo
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack(alignment: .bottomTrailing) {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(CozyTheme.surface)
                        .frame(height: 200)
                        .overlay {
                            AsyncImage(url: video.thumbnailURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                case .failure, .empty:
                                    VStack(spacing: 8) {
                                        Image(systemName: video.accentSymbol)
                                            .font(.system(size: 28))
                                            .foregroundStyle(CozyTheme.warmAccent.opacity(0.85))
                                        Text(video.category.rawValue.uppercased())
                                            .font(.caption2.weight(.semibold))
                                            .tracking(1.1)
                                            .foregroundStyle(CozyTheme.textSecondary)
                                    }
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(CozyTheme.border, lineWidth: 1)
                        )

                    Text(video.duration)
                        .font(.caption2.monospacedDigit().weight(.semibold))
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(CozyTheme.background.opacity(0.88))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .padding(10)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(video.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Text("\(video.channel) • \(video.viewsText)")
                        .font(.caption)
                        .foregroundStyle(CozyTheme.textSecondary)
                        .lineLimit(1)
                }
            }
            .padding(10)
            .background(CozyTheme.surface.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - History & You Tabs

struct HistoryView: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Watch history")
                    .font(.title2.bold())
                    .foregroundStyle(CozyTheme.textPrimary)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                if store.historyVideos.isEmpty {
                    Text("Videos you open will appear here.")
                        .font(.subheadline)
                        .foregroundStyle(CozyTheme.textSecondary)
                        .padding(.horizontal, 16)
                } else {
                    ForEach(store.historyVideos) { video in
                        HStack(spacing: 12) {
                            AsyncImage(url: video.thumbnailURL) { phase in
                                switch phase {
                                case .success(let image):
                                    image.resizable().scaledToFill()
                                default:
                                    CozyTheme.elevatedSurface
                                        .overlay {
                                            Image(systemName: video.accentSymbol)
                                                .foregroundStyle(CozyTheme.warmAccent)
                                        }
                                }
                            }
                            .frame(width: 112, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 10))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(video.title)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(CozyTheme.textPrimary)
                                    .lineLimit(2)
                                Text(video.channel)
                                    .font(.caption)
                                    .foregroundStyle(CozyTheme.textSecondary)
                            }
                            Spacer()
                        }
                        .padding(10)
                        .background(CozyTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 16)
                        .onTapGesture {
                            store.openVideo(video)
                        }
                    }
                }
            }
            .padding(.bottom, 24)
        }
    }
}

struct YouView: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        List {
            Section("Sleep & Sound Defaults") {
                Picker("Sleep Timer", selection: $store.sleepMinutesRemaining) {
                    Text("Off").tag(Optional<Int>.none)
                    Text("15 min").tag(Optional(15))
                    Text("30 min").tag(Optional(30))
                    Text("60 min").tag(Optional(60))
                }

                Toggle("Blackout screen when timer ends", isOn: $store.blackoutWhenTimerEnds)
                Toggle("Softer treble (less harshness)", isOn: $store.softTrebleEnabled)

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Max Volume Ceiling")
                        Spacer()
                        Text("\(Int(store.maxVolumeCap * 100))%")
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $store.maxVolumeCap, in: 0.1...1.0)
                }
            }

            Section("Saved & Followed") {
                Text("Saved videos: \(store.savedVideoIDs.count)")
                Text("Followed channels: \(store.followedChannels.count)")
            }
        }
        .scrollContentBackground(.hidden)
    }
}

// MARK: - Video Player & Live Inline Sleep/Sound Controls

struct VideoPlayerSheet: View {
    @ObservedObject var store: DrowseStore
    let video: SleepVideo
    @Environment(\.dismiss) private var dismiss

    @State private var showInlineSoundDrawer = true
    @State private var reported = false
    @State private var newCommentText = ""
    @State private var comments: [VideoComment] = [
        VideoComment(author: "Nora", timeAgo: "2d ago", text: "Made it through the first 25 minutes before drifting off."),
        VideoComment(author: "Liam", timeAgo: "5d ago", text: "Super calm pacing, no sudden loud moments.")
    ]

    private var isFollowing: Bool { store.followedChannels.contains(video.channel) }
    private var isSaved: Bool { store.savedVideoIDs.contains(video.id) }
    private var isLiked: Bool { store.likedVideoIDs.contains(video.id) }
    private var isDisliked: Bool { store.dislikedVideoIDs.contains(video.id) }

    var body: some View {
        ZStack {
            CozyTheme.background
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Label("Close", systemImage: "chevron.down")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(CozyTheme.textPrimary)
                    }

                    Spacer()

                    if let mins = store.sleepMinutesRemaining {
                        Label("\(mins)m left", systemImage: "moon.fill")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(CozyTheme.elevatedSurface)
                            .foregroundStyle(CozyTheme.warmAccent)
                            .clipShape(Capsule())
                    }

                    Button {
                        withAnimation(.snappy) {
                            showInlineSoundDrawer.toggle()
                        }
                    } label: {
                        Label("Sound & Timer", systemImage: "slider.horizontal.3")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(showInlineSoundDrawer ? CozyTheme.warmAccent.opacity(0.2) : CozyTheme.elevatedSurface)
                            .foregroundStyle(showInlineSoundDrawer ? CozyTheme.warmAccent : CozyTheme.textPrimary)
                            .clipShape(Capsule())
                    }
                    .padding(.leading, 8)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(CozyTheme.surface)

                // Live YouTube IFrame Player
                YouTubeIFrameWebView(videoID: video.youtubeID, isPlaying: $store.isPlaying)
                    .frame(height: 225)
                    .background(Color.black)

                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        // Inline Sleep & Sound controls right below the video without leaving the page
                        if showInlineSoundDrawer {
                            InlineSleepSoundCard(store: store)
                        }

                        Text(video.title)
                            .font(.headline)
                            .foregroundStyle(CozyTheme.textPrimary)

                        Text(video.viewsText)
                            .font(.caption)
                            .foregroundStyle(CozyTheme.textSecondary)

                        HStack {
                            Circle()
                                .fill(CozyTheme.elevatedSurface)
                                .frame(width: 36, height: 36)
                                .overlay {
                                    Text(String(video.channel.prefix(1)))
                                        .font(.subheadline.bold())
                                        .foregroundStyle(CozyTheme.textPrimary)
                                }

                            Text(video.channel)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CozyTheme.textPrimary)

                            Spacer()

                            Button {
                                if isFollowing {
                                    store.followedChannels.remove(video.channel)
                                } else {
                                    store.followedChannels.insert(video.channel)
                                }
                            } label: {
                                Text(isFollowing ? "Following" : "Follow")
                                    .font(.caption.weight(.semibold))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(isFollowing ? CozyTheme.elevatedSurface : CozyTheme.warmAccent)
                                    .foregroundStyle(isFollowing ? CozyTheme.textPrimary : CozyTheme.background)
                                    .clipShape(Capsule())
                            }
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ActionChip(title: "Like", icon: isLiked ? "hand.thumbsup.fill" : "hand.thumbsup", active: isLiked) {
                                    store.dislikedVideoIDs.remove(video.id)
                                    if isLiked { store.likedVideoIDs.remove(video.id) } else { store.likedVideoIDs.insert(video.id) }
                                }

                                ActionChip(title: "Dislike", icon: isDisliked ? "hand.thumbsdown.fill" : "hand.thumbsdown", active: isDisliked) {
                                    store.likedVideoIDs.remove(video.id)
                                    if isDisliked { store.dislikedVideoIDs.remove(video.id) } else { store.dislikedVideoIDs.insert(video.id) }
                                }

                                ActionChip(title: isSaved ? "Saved" : "Save", icon: isSaved ? "bookmark.fill" : "bookmark", active: isSaved) {
                                    if isSaved { store.savedVideoIDs.remove(video.id) } else { store.savedVideoIDs.insert(video.id) }
                                }

                                ShareLink(item: video.title) {
                                    Label("Share", systemImage: "square.and.arrow.up")
                                        .font(.caption.weight(.semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(CozyTheme.elevatedSurface)
                                        .foregroundStyle(CozyTheme.textPrimary)
                                        .clipShape(Capsule())
                                }

                                ActionChip(title: reported ? "Reported" : "Report", icon: "flag", active: reported) {
                                    reported = true
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("Description")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CozyTheme.textPrimary)
                            Text(video.description)
                                .font(.footnote)
                                .foregroundStyle(CozyTheme.textSecondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(CozyTheme.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Comments (\(comments.count))")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(CozyTheme.textPrimary)

                            HStack(spacing: 8) {
                                TextField("Add a calm note...", text: $newCommentText)
                                    .textFieldStyle(.plain)
                                    .padding(10)
                                    .background(CozyTheme.surface)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))

                                Button("Post") {
                                    let trimmed = newCommentText.trimmingCharacters(in: .whitespacesAndNewlines)
                                    guard !trimmed.isEmpty else { return }
                                    comments.insert(VideoComment(author: "You", timeAgo: "Just now", text: trimmed), at: 0)
                                    newCommentText = ""
                                }
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(CozyTheme.warmAccent)
                            }

                            ForEach(comments) { comment in
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("\(comment.author) • \(comment.timeAgo)")
                                        .font(.caption2)
                                        .foregroundStyle(CozyTheme.textSecondary)
                                    Text(comment.text)
                                        .font(.footnote)
                                        .foregroundStyle(CozyTheme.textPrimary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                    .padding(16)
                }

                BottomNavBar(selectedTab: Binding(
                    get: { store.selectedTab },
                    set: { tab in
                        store.selectedTab = tab
                        dismiss()
                    }
                ))
            }

            if store.isScreenBlackedOut {
                Color.black
                    .ignoresSafeArea()
                    .onTapGesture {
                        store.isScreenBlackedOut = false
                    }
            }
        }
    }
}

struct InlineSleepSoundCard: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Sleep & Audio Controls", systemImage: "moon.zzz")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(CozyTheme.warmAccent)
                Spacer()
                Button("Blackout Now") {
                    store.isScreenBlackedOut = true
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(CozyTheme.textPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(CozyTheme.elevatedSurface)
                .clipShape(Capsule())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([nil, 15, 30, 45, 60], id: \.self) { mins in
                        let selected = store.sleepMinutesRemaining == mins
                        Button {
                            store.sleepMinutesRemaining = mins
                        } label: {
                            Text(mins.map { "\($0)m" } ?? "Off")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(selected ? CozyTheme.warmAccent : CozyTheme.elevatedSurface)
                                .foregroundStyle(selected ? CozyTheme.background : CozyTheme.textPrimary)
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            Toggle("Blackout screen when timer ends", isOn: $store.blackoutWhenTimerEnds)
                .font(.footnote)
                .foregroundStyle(CozyTheme.textPrimary)

            Toggle("Softer treble (less harshness)", isOn: $store.softTrebleEnabled)
                .font(.footnote)
                .foregroundStyle(CozyTheme.textPrimary)

            if store.softTrebleEnabled {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Treble Warmth")
                        Spacer()
                        Text("\(Int(store.trebleWarmth * 100))%")
                            .foregroundStyle(CozyTheme.textSecondary)
                    }
                    .font(.caption)
                    Slider(value: $store.trebleWarmth, in: 0.1...1.0)
                        .tint(CozyTheme.warmAccent)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Max Volume Ceiling")
                    Spacer()
                    Text("\(Int(store.maxVolumeCap * 100))%")
                        .foregroundStyle(CozyTheme.textSecondary)
                }
                .font(.caption)
                Slider(value: $store.maxVolumeCap, in: 0.1...1.0)
                    .tint(CozyTheme.warmAccent)
            }
        }
        .padding(14)
        .background(CozyTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(CozyTheme.border, lineWidth: 1)
        )
    }
}

struct ActionChip: View {
    let title: String
    let icon: String
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(active ? CozyTheme.warmAccent.opacity(0.22) : CozyTheme.elevatedSurface)
                .foregroundStyle(active ? CozyTheme.warmAccent : CozyTheme.textPrimary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
