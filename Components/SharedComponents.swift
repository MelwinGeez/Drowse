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
    @State private var touchStartLocation: CGPoint?
    @State private var gestureStartedAt: TimeInterval?
    @State private var didLogFirstMovement = false
    @State private var pendingLensTask: Task<Void, Never>?

    private let lensWidth: CGFloat = 108
    private let lensHeight: CGFloat = 68
    private let lensZoom: CGFloat = 1.2
    private let barHeight: CGFloat = 56

    var body: some View {
        GeometryReader { geometry in
            let barWidth = geometry.size.width
            let tabWidth = barWidth / CGFloat(AppTab.allCases.count)

            ZStack {
                // Original navigation icons remain visible.
                HStack(spacing: 0) {
                    ForEach(AppTab.allCases) { tab in
                        Button {
                            withAnimation(.easeInOut(duration: 0.32)) {
                                onSelect(tab)
                            }
                        } label: {
                            tabContent(
                                tab,
                                isMagnified: false
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: barHeight)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(isMagnifying)
                    }
                }

                // The lens floats above the finger.
                if let point = dragLocation, isMagnifying {
                    magnifierLens(
                        barWidth: barWidth,
                        tabWidth: tabWidth,
                        point: point
                    )
                    .transition(
                        .scale(scale: 0.9)
                            .combined(with: .opacity)
                    )
                    .onAppear {
                        guard let startTime = gestureStartedAt else { return }

                        let elapsed = (
                            ProcessInfo.processInfo.systemUptime - startTime
                        ) * 1000

                        print(
                            "[LG] Lens appeared \(String(format: "%.2f", elapsed)) ms after callback"
                        )
                    }
                    .position(
                        x: min(
                            max(point.x, lensWidth / 2),
                            barWidth - lensWidth / 2
                        ),
                        y: barHeight / 2 - lensHeight / 2 - 12
                    )
                    .allowsHitTesting(false)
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
            // Important: don't clip the whole ZStack.
            // The magnifier needs to extend above the bar.
            .highPriorityGesture(
                magnifierDragGesture(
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
        isMagnified: Bool
    ) -> some View {
        VStack(spacing: 3) {
            Image(systemName: tab.icon)
                .font(
                    .system(
                        size: isMagnified ? 20 : 18,
                        weight: .medium
                    )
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
            // Enlarged copy of the navigation bar.
            HStack(spacing: 0) {
                ForEach(AppTab.allCases) { tab in
                    tabContent(
                        tab,
                        isMagnified: true
                    )
                    .frame(width: tabWidth, height: barHeight)
                }
            }
            .frame(width: barWidth, height: barHeight)
            .scaleEffect(lensZoom)
            .offset(
                x: (barWidth / 2 - point.x) * lensZoom
            )
            .frame(width: lensWidth, height: lensHeight)
            .clipped()

            Capsule()
                .fill(.ultraThinMaterial.opacity(0.18))

            Capsule()
                .strokeBorder(
                    CozyTheme.warmAccent.opacity(0.65),
                    lineWidth: 1.2
                )
        }
        .frame(width: lensWidth, height: lensHeight)
        .clipShape(Capsule())
        .applyMagnifierGlass()
        .shadow(
            color: .black.opacity(0.25),
            radius: 12,
            y: 7
        )
    }

    // MARK: - Magnifier gestures

    private func magnifierDragGesture(
        totalWidth: CGFloat,
        tabWidth: CGFloat
    ) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { value in
                let now = ProcessInfo.processInfo.systemUptime

                let location = CGPoint(
                    x: min(max(value.location.x, 0), totalWidth),
                    y: barHeight / 2
                )

                let isFirstTouch = touchStartLocation == nil

                if isFirstTouch {
                    gestureStartedAt = now
                    didLogFirstMovement = false
                    touchStartLocation = location

                    let eventTime = value.time.timeIntervalSinceReferenceDate
                    let callbackDelay = (now - eventTime) * 1000

                    print("[LG] First gesture callback received")
                    print(
                        "[LG] Touch-to-callback delay: \(String(format: "%.2f", callbackDelay)) ms"
                    )
                }

                dragLocation = location

                if isFirstTouch {
                    // A stationary tap should not flash the lens immediately.
                    // If the finger stays down, reveal it after a short hold.
                    pendingLensTask?.cancel()
                    pendingLensTask = Task {
                        try? await Task.sleep(for: .milliseconds(170))
                        guard !Task.isCancelled,
                              touchStartLocation != nil,
                              !didLogFirstMovement else { return }
                        activateMagnifier(
                            at: location,
                            tabWidth: tabWidth
                        )
                    }
                }

                // A real drag still activates the lens immediately.
                if let start = touchStartLocation {
                    let distance = hypot(
                        location.x - start.x,
                        location.y - start.y
                    )

                    if distance > 5 {
                        pendingLensTask?.cancel()
                        pendingLensTask = nil

                        if !didLogFirstMovement {
                            didLogFirstMovement = true

                            if let startTime = gestureStartedAt {
                                let elapsed = (now - startTime) * 1000
                                print(
                                    "[LG] First movement: \(String(format: "%.1f", elapsed)) ms after callback"
                                )
                            }
                        }

                        activateMagnifier(
                            at: location,
                            tabWidth: tabWidth
                        )
                    }
                }

                if isMagnifying {
                    let index = min(
                        AppTab.allCases.count - 1,
                        max(0, Int(location.x / tabWidth))
                    )

                    magnifiedTab = AppTab.allCases[index]
                }
            }
            .onEnded { value in
                pendingLensTask?.cancel()
                pendingLensTask = nil

                if !isMagnifying {
                    let index = min(
                        AppTab.allCases.count - 1,
                        max(0, Int(value.location.x / tabWidth))
                    )

                    withAnimation(.easeInOut(duration: 0.32)) {
                        onSelect(AppTab.allCases[index])
                    }

                    // A quick tap gets a deliberate, longer lens reveal
                    // after the finger lifts instead of a one-frame flash.
                    activateMagnifier(
                        at: CGPoint(
                            x: min(max(value.location.x, 0), totalWidth),
                            y: barHeight / 2
                        ),
                        tabWidth: tabWidth
                    )

                    pendingLensTask = Task {
                        try? await Task.sleep(for: .milliseconds(420))
                        guard !Task.isCancelled else { return }
                        resetMagnifier()
                    }
                    return
                }

                if let startTime = gestureStartedAt {
                    let elapsed = (
                        ProcessInfo.processInfo.systemUptime - startTime
                    ) * 1000

                    print(
                        "[LG] Gesture ended after \(String(format: "%.1f", elapsed)) ms"
                    )
                }

                finishMagnifier()
            }
    }
    
    private func finishMagnifier() {
        let destination = magnifiedTab
        let shouldSelect = isMagnifying

        if shouldSelect, let destination {
            withAnimation(.easeInOut(duration: 0.32)) {
                onSelect(destination)
            }
        }

        resetMagnifier()
    }

    private func activateMagnifier(
        at location: CGPoint,
        tabWidth: CGFloat
    ) {
        guard !isMagnifying else { return }

        let index = min(
            AppTab.allCases.count - 1,
            max(0, Int(location.x / tabWidth))
        )

        withAnimation(.spring(response: 0.22, dampingFraction: 0.75)) {
            isMagnifying = true
            magnifiedTab = AppTab.allCases[index]
        }
    }

    private func resetMagnifier() {
        pendingLensTask?.cancel()
        pendingLensTask = nil
        withAnimation(.easeOut(duration: 0.18)) {
            isMagnifying = false
            magnifiedTab = nil
            dragLocation = nil
            touchStartLocation = nil

            gestureStartedAt = nil
            didLogFirstMovement = false
        }
    }
}

private extension View {
    @ViewBuilder
    func applyMagnifierGlass() -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(
                .regular.interactive(),
                in: Capsule()
            )
        } else {
            self
        }
    }
}

