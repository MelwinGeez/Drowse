//  SharedComponents.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

struct BottomNavigationBar: View {
    let selectedTab: AppTab
    let onSelect: (AppTab) -> Void

    @State private var isMagnifying = false
    @State private var magnifiedTab: AppTab?
    @State private var dragX: CGFloat = 0
    @State private var dragStartX: CGFloat = 0

    var body: some View {
        GeometryReader { geometry in
            let barWidth = geometry.size.width
            let tabWidth = barWidth / CGFloat(AppTab.allCases.count)

            ZStack {
                HStack(spacing: 0) {
                    ForEach(AppTab.allCases) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.32)) {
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
                                selectedTab == tab || magnifiedTab == tab
                                    ? CozyTheme.warmAccent
                                    : CozyTheme.textPrimary
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }

                // The glass stretches behind the finger while dragging.
                if isMagnifying {
                    let bubbleWidth = max(
                        66,
                        abs(dragX - dragStartX) + 66
                    )

                    if #available(iOS 26.0, *) {
                        Capsule()
                            .fill(CozyTheme.background.opacity(0.35))
                            .frame(width: bubbleWidth, height: 56)
                            .glassEffect(
                                .regular.tint(
                                    CozyTheme.warmAccent.opacity(0.32)
                                ),
                                in: Capsule()
                            )
                            .overlay {
                                Capsule()
                                    .strokeBorder(
                                        CozyTheme.warmAccent.opacity(0.4),
                                        lineWidth: 0.8
                                    )
                            }
                            .overlay(alignment: .trailing) {
                                if let magnifiedTab {
                                    Image(systemName: magnifiedTab.icon)
                                        .font(
                                            .system(
                                                size: 25,
                                                weight: .semibold
                                            )
                                        )
                                        .foregroundStyle(CozyTheme.warmAccent)
                                        .padding(.trailing, 17)
                                }
                            }
                            .shadow(
                                color: .black.opacity(0.25),
                                radius: 12,
                                y: 5
                            )
                            .position(
                                x: max(
                                    bubbleWidth / 2,
                                    min(
                                        barWidth - bubbleWidth / 2,
                                        dragX - bubbleWidth / 2
                                    )
                                ),
                                y: geometry.size.height / 2
                            )
                            .allowsHitTesting(false)
                            .transition(
                                .scale(scale: 0.8)
                                .combined(with: .opacity)
                            )
                            .animation(
                                .interactiveSpring(
                                    response: 0.22,
                                    dampingFraction: 0.75
                                ),
                                value: dragX
                            )
                    } else {
                        // Fallback on earlier versions
                    }
                }
            }
            .frame(width: barWidth, height: geometry.size.height)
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
                    // Fallback on earlier versions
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
            .highPriorityGesture(
                scrubGesture(
                    totalWidth: barWidth,
                    tabWidth: tabWidth
                )
            )
        }
        .frame(height: 56)
        .padding(.horizontal, 22)
        .padding(.top, 4)
        .padding(.bottom, 5)
    }

    private func scrubGesture(
        totalWidth: CGFloat,
        tabWidth: CGFloat
    ) -> some Gesture {
        LongPressGesture(minimumDuration: 0.45)
            .sequenced(
                before: DragGesture(minimumDistance: 0)
            )
            .onChanged { value in
                guard case .second(true, let drag?) = value else {
                    return
                }

                let location = min(
                    max(drag.location.x, 0),
                    totalWidth
                )

                if !isMagnifying {
                    dragStartX = location
                }

                withAnimation(
                    .interactiveSpring(
                        response: 0.22,
                        dampingFraction: 0.75
                    )
                ) {
                    isMagnifying = true
                    dragX = location

                    let index = min(
                        AppTab.allCases.count - 1,
                        max(0, Int(location / tabWidth))
                    )

                    magnifiedTab = AppTab.allCases[index]
                }
            }
            .onEnded { value in
                guard case .second(true, let drag?) = value else {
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
        dragX = 0
        dragStartX = 0
    }
}
