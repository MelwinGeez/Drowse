//  NotesView.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.


import SwiftUI

struct ContentView: View {
    @ObservedObject var store: DrowseStore

    var body: some View {
        ZStack {
            // Full-screen base colour.
            CozyTheme.background
                .ignoresSafeArea()

            // Full-screen ambient lighting.
            DrowseAmbientBackground()
                .ignoresSafeArea()

            // Full-screen fireflies and soft header glow.
            DrowseAmbientHeader()
                .ignoresSafeArea()

            Group {
                switch store.selectedTab {
                case .home:
                    HomeFeedView(store: store)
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
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            BottomNavigationBar(
                selectedTab: store.selectedTab,
                transparency: store.liquidGlassTransparency,
                onSelect: { tab in
                    store.selectedTab = tab
                }
            )
        }
        .preferredColorScheme(.dark)
        .animation(
            .easeInOut(duration: 2.5),
            value: store.isScreenBlackedOut
        )
        .fullScreenCover(
            isPresented: Binding(
                get: { store.activeVideo != nil },
                set: { isPresented in
                    if !isPresented {
                        store.closeVideo()
                    }
                }
            )
        ) {
            if let video = store.activeVideo {
                VideoPlayerSheet(video: video, store: store)
            }
        }
    }
}

