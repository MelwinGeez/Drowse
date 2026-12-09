//  NotesView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import SwiftUI

struct ContentView: View {
    @ObservedObject var store: DrowseStore

    @State private var showFloatingCategories = false
    @State private var isBottomNavigationVisible = true

    private let navigationAnimationDuration: Double = 0.3

    var body: some View {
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
                    .opacity(store.selectedTab == .home ? 1 : 0)
                    .allowsHitTesting(store.selectedTab == .home)
                }
                .zIndex(5)
            }
        }
        
        .safeAreaInset(edge: .bottom, spacing: 0) {

            BottomNavigationBar(
                selectedTab: store.selectedTab,
                onSelect: { tab in
                    withAnimation(
                        .easeInOut(duration: navigationAnimationDuration)
                    ) {
                        store.selectedTab = tab
                    }
                }
            )
            .offset(
                y: isBottomNavigationVisible ? 0 : 360
            )
            .opacity(isBottomNavigationVisible ? 1 : 0)
            .allowsHitTesting(isBottomNavigationVisible)
            .accessibilityHidden(!isBottomNavigationVisible)
            .zIndex(1)
            .animation(
                .easeInOut(duration: navigationAnimationDuration),
                value: isBottomNavigationVisible
            )
        }

        .onChange(of: store.selectedTab) { _, _ in
            withAnimation(.easeInOut(duration: 0.3)) {
                showFloatingCategories = false
                isBottomNavigationVisible = true
            }
        }
        .preferredColorScheme(.dark)
        .animation(
            .easeInOut(duration: 2.5),
            value: store.isScreenBlackedOut
        )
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
                // Wait until the full-screen player has finished dismissing
                // before moving the persistent WKWebView into the mini-player.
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
