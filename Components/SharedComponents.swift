//  SharedComponents.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct BottomNavigationBar: View {
    let selectedTab: AppTab
    let transparency: Double
    let onSelect: (AppTab) -> Void

    private var tintStrength: Double {
        1.0 - transparency
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                Button {
                    onSelect(tab)
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.system(size: 19, weight: .medium))

                        Text(tab.rawValue)
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(
                        selectedTab == tab
                        ? CozyTheme.warmAccent
                        : CozyTheme.textPrimary.opacity(0.95)
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: 58)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        
        .background {
            if #available(iOS 26.0, *) {
                Capsule()
                    .fill(.clear)
                    .glassEffect(
                        .regular.tint(Color.white.opacity(0.12)),
                        in: Capsule()
                    )
            } else {
                Capsule()
                    .fill(.ultraThinMaterial)
            }
        }
        .overlay {
            Capsule()
                .strokeBorder(
                    CozyTheme.textPrimary.opacity(0.10),
                    lineWidth: 0.8
                )
        }

        .overlay {
            Capsule()
                .strokeBorder(
                    CozyTheme.textPrimary.opacity(0.10),
                    lineWidth: 0.8
                )
        }
        .padding(.horizontal, 22)
        .padding(.top, 5)
        .padding(.bottom, 6)
    }
}
