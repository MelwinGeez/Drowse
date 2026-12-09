//  SharedComponents.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct BottomNavigationBar: View {
    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void

    @State private var isMagnifying = false
    @State private var magnifiedTab: AppTab?
    @State private var dragLocation: CGPoint?
    @State private var hoveredIconTab: AppTab?

    private let lensWidth: CGFloat = 88
    private let lensZoom: CGFloat = 1.2
    private let barHeight: CGFloat = 56
    
    var body: some View {
        GeometryReader { geometry in
            let barWidth = geometry.size.width
            let tabWidth = barWidth / CGFloat(AppTab.allCases.count)

            ZStack {
                // The normal navigation buttons.
                HStack(spacing: 0) {
                    ForEach(AppTab.allCases) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.32)) {
                                onSelect(tab)
                            }
                        } label: {
                            tabContent(
                                tab,
                                isMagnified: false,
                                hideOriginalIcon: hoveredIconTab == tab
                            )
                                .frame(maxWidth: .infinity)
                                .frame(height: barHeight)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isMagnifying)
                    }
                }

                // A moving lens that magnifies the content underneath it.
                if let point = dragLocation, isMagnifying {
                    magnifierLens(
                        barWidth: barWidth,
                        tabWidth: tabWidth,
                        point: point
                    )
                    .position(
                        x: min(
                            max(point.x, lensWidth / 2),
                            barWidth - lensWidth / 2
                        ),
                        y: barHeight / 2
                    )
                    .allowsHitTesting(false)
                    .transition(.scale(scale: 0.85).combined(with: .opacity))
                }
            }
            .frame(width: barWidth, height: barHeight)
            .background {
                if #available(iOS 26.0, *) {
                    Capsule()
                        .fill(CozyTheme.background.opacity(0.38))
                        .glassEffect(
                            .regular.tint(
                                CozyTheme.warmAccent.opacity(0.22)
                            ),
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
                        CozyTheme.warmAccent.opacity(0.24),
                        lineWidth: 0.8
                    )
            }
            .clipShape(Capsule())
            .contentShape(Capsule())
            .simultaneousGesture(
                scrubGesture(
                    totalWidth: barWidth,
                    tabWidth: tabWidth
                )
            )
        }
        .frame(height: barHeight)
        .padding(.horizontal, 22)
        .padding(.top, 4)
        .padding(.bottom, 5)
    }

    // MARK: - Tab appearance

    private func tabContent(
        _ tab: AppTab,
        isMagnified: Bool,
        hideOriginalIcon: Bool = false
    ) -> some View {
        VStack(spacing: 3) {
            Image(systemName: tab.icon)
                .font(
                    .system(
                        size: isMagnified ? 20 : 18,
                        weight: .medium
                    )
                )
                .opacity(hideOriginalIcon ? 0 : 1)
                .blur(radius: hideOriginalIcon ? 7 : 0)
                .animation(
                    .easeInOut(duration: 0.18),
                    value: hideOriginalIcon
                )

            Text(tab.rawValue)
                .font(
                    .system(
                        size: isMagnified ? 10 : 9,
                        weight: .semibold
                    )
                )

            Capsule()
                .fill(
                    selectedTab == tab
                        ? CozyTheme.warmAccent
                        : .clear
                )
                .frame(width: 17, height: 2)
        }
        .foregroundStyle(
            selectedTab == tab || magnifiedTab == tab
                ? CozyTheme.warmAccent
                : CozyTheme.textPrimary
        )
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Magnifier

    private func magnifierLens(
        barWidth: CGFloat,
        tabWidth: CGFloat,
        point: CGPoint
    ) -> some View {
        ZStack {
            // Enlarged copy of the navigation content.
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    tabContent(
                        tab,
                        isMagnified: true,
                        hideOriginalIcon: false
                    )
                        .frame(width: tabWidth, height: barHeight)
                }
            }
            .frame(width: barWidth, height: barHeight)
            .scaleEffect(lensZoom)
            .offset(
                x: (barWidth / 2 - point.x) * lensZoom
            )
            .frame(width: lensWidth, height: barHeight)
            .clipped()

            // Subtle glass finish, not another navigation bar.
            Capsule()
                .fill(.ultraThinMaterial.opacity(0.16))

            Capsule()
                .strokeBorder(
                    CozyTheme.warmAccent.opacity(0.65),
                    lineWidth: 1.2
                )
        }
        .frame(width: lensWidth, height: barHeight)
        .clipShape(Capsule())
        .shadow(
            color: .black.opacity(0.25),
            radius: 10,
            y: 4
        )
    }

    // MARK: - Gesture

    private func scrubGesture(
        totalWidth: CGFloat,
        tabWidth: CGFloat
    ) -> some Gesture {
        LongPressGesture(minimumDuration: 0.225)
            .sequenced(
                before: DragGesture(minimumDistance: 0)
            )
            .onChanged { value in
                guard case .second(true, let drag?) = value else {
                    return
                }

                let location = CGPoint(
                    x: min(max(drag.location.x, 0), totalWidth),
                    y: drag.location.y
                )

                let index = min(
                    AppTab.allCases.count - 1,
                    max(0, Int(location.x / tabWidth))
                )

                // Update directly so the lens stays under the finger.
                var transaction = Transaction()
                transaction.disablesAnimations = true

                withTransaction(transaction) {
                    isMagnifying = true
                    dragLocation = location
                    magnifiedTab = AppTab.allCases[index]
                }
                withAnimation(.easeInOut(duration: 0.18)) {
                    hoveredIconTab = AppTab.allCases[index]
                }
            }
            .onEnded { value in
                guard
                    case .second(true, let drag?) = value,
                    isMagnifying
                else {
                    resetMagnifier()
                    return
                }

                let location = min(
                    max(drag.location.x, 0),
                    totalWidth
                )

                let index = min(
                    AppTab.allCases.count - 1,
                    max(0, Int(location / tabWidth))
                )

                let destination = AppTab.allCases[index]

                withAnimation(.easeInOut(duration: 0.32)) {
                    onSelect(destination)
                    resetMagnifier()
                }
            }
    }

    private func resetMagnifier() {
        isMagnifying = false
        magnifiedTab = nil
        dragLocation = nil

        withAnimation(.easeInOut(duration: 0.18)) {
            hoveredIconTab = nil
        }
    }
}
