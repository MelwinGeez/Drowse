//  SharedComponents.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct BottomNavigationBar: View {
    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void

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
}
