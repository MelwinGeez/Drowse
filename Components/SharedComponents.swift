//  SharedComponents.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct BottomNavigationBar: View {
    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void

    @State private var magnifiedTab: AppTab?

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.22)) {
                        onSelect(tab)
                    }
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 18, weight: .medium))

                        Text(tab.rawValue)
                            .font(.system(size: 9, weight: .semibold))

                        Capsule()
                            .fill(
                                selectedTab == tab
                                ? CozyTheme.warmAccent
                                : .clear
                            )
                            .frame(width: 17, height: 2)
                    }
                    .foregroundStyle(
                        selectedTab == tab
                        ? CozyTheme.warmAccent
                        : CozyTheme.textPrimary.opacity(0.95)
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .contentShape(Rectangle())
                    .overlay(alignment: .top) {
                        if magnifiedTab == tab {
                            magnifierBubble(for: tab)
                                .offset(y: -43)
                                .transition(
                                    .scale(scale: 0.65)
                                    .combined(with: .opacity)
                                )
                                .zIndex(5)
                        }
                    }
                    .onLongPressGesture(
                        minimumDuration: 0.35,
                        pressing: { pressing in
                            withAnimation(
                                .spring(
                                    response: 0.28,
                                    dampingFraction: 0.72
                                )
                            ) {
                                magnifiedTab = pressing ? tab : nil
                            }
                        },
                        perform: {}
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 3)
        .background {
            if #available(iOS 26.0, *) {
                Capsule()
                    .fill(CozyTheme.background.opacity(0.38))
                    .glassEffect(
                        .regular.tint(
                            CozyTheme.warmAccent.opacity(0.32)
                        ),
                        in: Capsule()
                    )
            } else {
                Capsule()
                    .fill(CozyTheme.background.opacity(0.78))
                    .background(.ultraThinMaterial, in: Capsule())
            }
        }
        .overlay {
            Capsule()
                .strokeBorder(
                    CozyTheme.warmAccent.opacity(0.24),
                    lineWidth: 0.8
                )
        }
        .padding(.horizontal, 22)
        .padding(.top, 4)
        .padding(.bottom, 5)
    }

    private func magnifierBubble(for tab: AppTab) -> some View {
        Image(systemName: tab.icon)
            .font(.system(size: 27, weight: .semibold))
            .foregroundStyle(CozyTheme.warmAccent)
            .frame(width: 62, height: 62)
            .background {
                if #available(iOS 26.0, *) {
                    Circle()
                        .fill(CozyTheme.background.opacity(0.35))
                        .glassEffect(
                            .regular.tint(
                                CozyTheme.warmAccent.opacity(0.3)
                            ),
                            in: Circle()
                        )
                } else {
                    Circle()
                        .fill(.ultraThinMaterial)
                }
            }
            .overlay {
                Circle()
                    .strokeBorder(
                        CozyTheme.warmAccent.opacity(0.4),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.25), radius: 12, y: 5)
    }
}
