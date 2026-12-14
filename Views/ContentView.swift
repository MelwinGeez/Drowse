//  NotesView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.


//  ContentView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import SwiftUI
import OSLog

struct ContentView: View {
    @ObservedObject var store: DrowseStore

    @State private var showFloatingCategories = false
    @State private var isBottomNavigationVisible = true
    @State private var isSearchPresented = false
    @State private var isSearchResultsPresented = false
    @State private var searchQuery = ""
    @State private var searchResults: [SleepVideo] = []
    @State private var searchNextPageToken: String?
    @State private var hasSearchResultsPage = false
    @State private var searchSessionID = UUID()

    private let searchLogger = Logger(
        subsystem: Bundle.main.bundleIdentifier ?? "Drowse",
        category: "SearchTransition"
    )

    // MARK: - Search and navigation state

    private var isSearchLandingVisible: Bool {
        isSearchPresented && !isSearchResultsPresented
    }

    private var isBottomNavigationAllowed: Bool {
        !isSearchPresented || isSearchResultsPresented
    }

    private struct PageBlurFade: ViewModifier {
        let blur: CGFloat
        let opacity: Double

        func body(content: Content) -> some View {
            content
                .blur(radius: blur)
                .opacity(opacity)
        }
    }

    var body: some View {
        ZStack {
            // MARK: - Main app interface
            ZStack {
                CozyTheme.background
                    .ignoresSafeArea()

                DrowseAmbientBackground()
                    .ignoresSafeArea()

                DrowseAmbientHeader()
                    .ignoresSafeArea()

                Group {
                    switch store.selectedTab {
                    case .home:
                        HomeFeedView(
                            store: store,
                            isSearchPresented: $isSearchPresented,
                            showFloatingCategories: $showFloatingCategories,
                            isBottomNavigationVisible: $isBottomNavigationVisible
                        )

                    case .playlists:
                        PlaylistsView(store: store)

                    case .history:
                        HistoryView(store: store)

                    case .you:
                        YouView(store: store)
                    }
                }
                .id(store.selectedTab)
                .transition(
                    .modifier(
                        active: PageBlurFade(blur: 9, opacity: 0),
                        identity: PageBlurFade(blur: 0, opacity: 1)
                    )
                )
                .animation(
                    .easeInOut(duration: 0.32),
                    value: store.selectedTab
                )

                // MARK: - Fade to Black
                if store.isFadingToBlack || store.isScreenBlackedOut {
                    Color.black
                        .ignoresSafeArea()
                        .opacity(store.isScreenBlackedOut ? 1 : 0.95)
                        .onTapGesture {
                            store.wakeScreen()
                        }
                        .zIndex(10)
                }

                // MARK: - Independent floating mini-player
                if store.isMiniPlayerVisible,
                   let video = store.activeVideo {
                    GeometryReader { geometry in
                        MiniPlayerView(
                            video: video,
                            store: store,
                            isBottomNavigationVisible: $isBottomNavigationVisible
                        )
                        .frame(
                            width: geometry.size.width,
                            height: geometry.size.height
                        )
                        .transition(
                            .asymmetric(
                                insertion: .scale(scale: 0.94)
                                    .combined(with: .opacity),
                                removal: .move(edge: .bottom)
                                    .combined(with: .scale(scale: 0.88))
                                    .combined(with: .opacity)
                            )
                        )
                    }
                    .zIndex(isSearchResultsPresented ? 25 : 5)
                }
            }
            // Blur the app behind the Search landing page only.
            .blur(radius: isSearchLandingVisible ? 14 : 0)
            .opacity(isSearchLandingVisible ? 0.72 : 1)
            .allowsHitTesting(!isSearchLandingVisible)
            .animation(
                .easeInOut(duration: 0.8),
                value: isSearchLandingVisible
            )

            // MARK: - Search landing page
            if isSearchLandingVisible {
                SearchView(
                    store: store,
                    searchText: $searchQuery,
                    onDismiss: {
                        searchLogger.debug("Search dismissed")

                        withAnimation(.easeInOut(duration: 0.55)) {
                            isSearchPresented = false
                            isSearchResultsPresented = false
                        }
                    },
                    onSearchResults: { results, query, nextPageToken in
                        searchQuery = query
                        searchResults = results
                        searchNextPageToken = nextPageToken
                        searchSessionID = UUID()
                        hasSearchResultsPage = true

                        withAnimation(.easeInOut(duration: 0.55)) {
                            isSearchResultsPresented = true
                        }
                    }
                )
                .ignoresSafeArea(.keyboard, edges: .all)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(CozyTheme.background.ignoresSafeArea())
                .transition(.opacity)
                .zIndex(20)
            }

            // MARK: - Independent search results page
            if hasSearchResultsPage {
                SearchResultsView(
                    store: store,
                    query: searchQuery,
                    results: searchResults,
                    nextPageToken: searchNextPageToken,
                    onBack: {
                        withAnimation(.easeInOut(duration: 0.55)) {
                            isSearchResultsPresented = false
                            isSearchPresented = true
                        }
                    },
                    onSelectTab: { tab in
                        withAnimation(.easeInOut(duration: 0.32)) {
                            isSearchResultsPresented = false
                            isSearchPresented = false

                            store.selectedTab = tab
                            store.collapsePlayer()
                        }
                    }
                )
                .id(searchSessionID)
                .opacity(isSearchResultsPresented ? 1 : 0)
                .allowsHitTesting(isSearchResultsPresented)
                .accessibilityHidden(!isSearchResultsPresented)
                .transition(.opacity)
                .zIndex(isSearchResultsPresented ? 20 : 0)
            }
        }

        // MARK: - Bottom navigation
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomNavigationBar(
                selectedTab: store.selectedTab,
                onSelect: { tab in
                    withAnimation(.easeInOut(duration: 0.32)) {
                        isSearchResultsPresented = false
                        isSearchPresented = false

                        store.selectedTab = tab
                        store.collapsePlayer()
                    }
                }
            )
            .zIndex(1)
            .offset(
                y: isBottomNavigationVisible && isBottomNavigationAllowed ? 0 : 90
            )
            .opacity(
                isBottomNavigationVisible && isBottomNavigationAllowed ? 1 : 0
            )
            .blur(
                radius: isBottomNavigationVisible && isBottomNavigationAllowed ? 0 : 9
            )
            .allowsHitTesting(
                isBottomNavigationVisible && isBottomNavigationAllowed
            )
            .animation(
                .easeInOut(duration: 0.3),
                value: isBottomNavigationVisible
            )
        }

        // MARK: - State changes
        .onChange(of: isSearchPresented) { _, isPresented in
            guard isPresented, !searchResults.isEmpty else {
                return
            }

            withAnimation(.easeInOut(duration: 0.45)) {
                isSearchResultsPresented = true
            }
        }
        .preferredColorScheme(.dark)
        .animation(
            .easeInOut(duration: 2.5),
            value: store.isScreenBlackedOut
        )

        // MARK: - Full-screen video player
        .fullScreenCover(
            isPresented: Binding(
                get: { store.isPlayerExpanded },
                set: { isPresented in
                    if !isPresented {
                        store.collapsePlayer()
                    }
                }
            ),
            onDismiss: {
                store.showMiniPlayerIfNeeded()
            }
        ) {
            if let video = store.activeVideo {
                VideoPlayerSheet(
                    video: video,
                    store: store
                )
            }
        }
    }
}
