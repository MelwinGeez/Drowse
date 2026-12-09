//  NotesView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import SwiftUI

struct ContentView: View {
    @ObservedObject var store: DrowseStore

    @State private var showFloatingCategories = false
    @State private var isBottomNavigationVisible = true

    private let navigationAnimationDuration: Double = 0.3
    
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
                            insertion: .scale(scale: 0.94).combined(with: .opacity),
                            removal: .move(edge: .bottom)
                                .combined(with: .scale(scale: 0.88))
                                .combined(with: .opacity)
                        )
                    )
                }
                .zIndex(5)
            }
        }
        
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomNavigationBar(
                selectedTab: store.selectedTab,
                onSelect: { tab in
                    withAnimation(.easeInOut(duration: 0.32)) {
                        store.selectedTab = tab
                        store.collapsePlayer()
                    }
                }
            )
            .zIndex(1)
            .offset(y: isBottomNavigationVisible ? 0 : 90)
            .opacity(isBottomNavigationVisible ? 1 : 0)
            .blur(radius: isBottomNavigationVisible ? 0 : 9)
            .allowsHitTesting(isBottomNavigationVisible)
            .animation(
                .easeInOut(duration: 0.3),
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
