//  MiniYouTubePlayer.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-08.

import SwiftUI

private enum MiniPlayerCorner {
    case topLeading
    case topTrailing
    case bottomLeading
    case bottomTrailing
}

private enum MiniPlayerHiddenCorner {
    case topLeading
    case topTrailing
    case bottomLeading
    case bottomTrailing
}

struct MiniPlayerView: View {

    let video: SleepVideo

    @ObservedObject var store: DrowseStore
    @Binding var isBottomNavigationVisible: Bool

    // MARK: - Player state

    @State private var isCompact = false
    @State private var corner: MiniPlayerCorner = .bottomTrailing
    @State private var hiddenCorner: MiniPlayerHiddenCorner?

    @State private var center: CGPoint?
    @State private var dragOrigin: CGPoint?
    @State private var dragOffset: CGSize = .zero

    @State private var hasEntered = false
    @State private var hasUserPositionedPlayer = false

    private let edgeHideThreshold: CGFloat = 48
    private let sideInset: CGFloat = 22
    private let verticalInset: CGFloat = 12

    private var controlHeight: CGFloat {
        isCompact ? 40 : 50
    }

    private var videoAspectRatio: CGFloat {
        16.0 / 9.0
    }

    // MARK: - Layout

    var body: some View {
        GeometryReader { geometry in

            let size = geometry.size
            let playerWidth = width(for: size)
            let videoHeight = playerWidth / videoAspectRatio
            let playerHeight = videoHeight + controlHeight

            let initialCenter = defaultCenter(
                in: size,
                height: playerHeight
            )

            let restingCenter = center ?? initialCenter
            let dragBaseCenter = dragOrigin ?? restingCenter

            let visibleCenter = CGPoint(
                x: dragBaseCenter.x + dragOffset.width,
                y: dragBaseCenter.y + dragOffset.height
            )

            let displayedCenter: CGPoint = {
                guard let hiddenCorner else {
                    return visibleCenter
                }

                let hiddenX: CGFloat
                let hiddenY: CGFloat

                switch hiddenCorner {
                case .topLeading, .bottomLeading:
                    hiddenX = -(playerWidth / 2) + 12

                case .topTrailing, .bottomTrailing:
                    hiddenX = size.width + (playerWidth / 2) - 12
                }

                switch hiddenCorner {
                case .topLeading, .topTrailing:
                    hiddenY = -(playerHeight / 2) + 12

                case .bottomLeading, .bottomTrailing:
                    hiddenY = size.height + (playerHeight / 2) - 12
                }

                return CGPoint(x: hiddenX, y: hiddenY)
            }()

            ZStack {
                playerContent(
                    width: playerWidth,
                    videoHeight: videoHeight,
                    playerHeight: playerHeight,
                    canvasSize: size
                )
                .frame(
                    width: playerWidth,
                    height: playerHeight
                )
                .position(displayedCenter)
                .opacity(
                    hiddenCorner == nil
                        ? (hasEntered ? 1 : 0)
                        : 0.01
                )
                .scaleEffect(hasEntered ? 1 : 0.96)
                .allowsHitTesting(hiddenCorner == nil)
                .zIndex(1)
                .simultaneousGesture(
                    dragGesture(
                        in: size,
                        width: playerWidth,
                        height: playerHeight,
                        currentCenter: visibleCenter
                    )
                )

                // Restore handle when the player is hidden in any corner.
                if let hiddenCorner {
                    Button {
                        restorePlayer(
                            in: size,
                            width: playerWidth,
                            height: playerHeight
                        )
                    } label: {
                        Image(systemName: {
                            switch hiddenCorner {
                            case .topLeading:
                                return "arrow.down.right"
                            case .topTrailing:
                                return "arrow.down.left"
                            case .bottomLeading:
                                return "arrow.up.right"
                            case .bottomTrailing:
                                return "arrow.up.left"
                            }
                        }())
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(CozyTheme.textPrimary)
                        .frame(width: 46, height: 46)
                        .background(
                            Circle()
                                .fill(CozyTheme.surface.opacity(0.97))
                        )
                        .overlay {
                            Circle()
                                .strokeBorder(
                                    CozyTheme.warmAccent.opacity(0.4),
                                    lineWidth: 0.9
                                )
                        }
                    }
                    .buttonStyle(.plain)
                    .position(
                        x: {
                            switch hiddenCorner {
                            case .topLeading, .bottomLeading:
                                return 25
                            case .topTrailing, .bottomTrailing:
                                return size.width - 25
                            }
                        }(),
                        y: {
                            switch hiddenCorner {
                            case .topLeading, .topTrailing:
                                return 28
                            case .bottomLeading, .bottomTrailing:
                                return size.height - 28
                            }
                        }()
                    )
                    .transition(.scale.combined(with: .opacity))
                    .zIndex(2)
                    .accessibilityLabel("Show mini-player")
                }
            }
            .frame(width: size.width, height: size.height)
            .coordinateSpace(name: "MiniPlayerCanvas")
            .onAppear {
                if center == nil {
                    center = initialCenter
                }

                withAnimation(.easeOut(duration: 0.4)) {
                    hasEntered = true
                }
            }
            .onChange(of: isBottomNavigationVisible) { _, _ in
                guard hiddenCorner == nil else { return }

                switch corner {
                case .bottomLeading, .bottomTrailing:
                    let newWidth = width(for: size)
                    let newHeight = newWidth / videoAspectRatio + controlHeight

                    withAnimation(
                        .spring(response: 0.48, dampingFraction: 0.84)
                    ) {
                        center = centerForCorner(
                            corner,
                            in: size,
                            width: newWidth,
                            height: newHeight
                        )
                    }

                case .topLeading, .topTrailing:
                    break
                }
            }
            .onChange(of: size) { _, newSize in
                guard hiddenCorner == nil else { return }

                let newWidth = width(for: newSize)
                let newHeight = newWidth / videoAspectRatio + controlHeight

                if hasUserPositionedPlayer {
                    center = centerForCorner(
                        corner,
                        in: newSize,
                        width: newWidth,
                        height: newHeight
                    )
                } else {
                    center = defaultCenter(
                        in: newSize,
                        height: newHeight
                    )
                }
            }
        }
        .allowsHitTesting(true)
    }


    // MARK: - Player content

    private func playerContent(
        width: CGFloat,
        videoHeight: CGFloat,
        playerHeight: CGFloat,
        canvasSize: CGSize
    ) -> some View {

        VStack(spacing: 0) {

            // Keep the existing YouTube player instance alive.
            YouTubePlayer(
                controller: store.youtubePlayerController,
                videoID: video.youtubeID,
                isPlaying: Binding(
                    get: { store.isPlaying },
                    set: { store.setPlaying($0) }
                )
            )
            .frame(width: width, height: videoHeight)
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 12,
                    bottomLeadingRadius: 0,
                    bottomTrailingRadius: 0,
                    topTrailingRadius: 12
                )
            )

            // Control strip directly underneath the video.
            HStack(spacing: isCompact ? 5 : 9) {

                HStack(spacing: isCompact ? 5 : 9) {
                    Image(systemName: "line.3.horizontal")
                        .font(
                            .system(
                                size: isCompact ? 15 : 12,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(CozyTheme.textSecondary)
                        .frame(
                            width: isCompact ? 25 : 38,
                            height: controlHeight
                        )
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(video.title)
                            .font(
                                .system(
                                    size: isCompact ? 13 : 12,
                                    weight: .semibold
                                )
                            )
                            .foregroundStyle(CozyTheme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        if !isCompact {
                            Text(video.channel)
                                .font(.system(size: 10))
                                .foregroundStyle(CozyTheme.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
                .gesture(
                    TapGesture(count: 2)
                        .exclusively(before: TapGesture(count: 1))
                        .onEnded { result in
                            switch result {
                            case .first:
                                toggleCompactMode(in: canvasSize)

                            case .second:
                                withAnimation(
                                    .spring(
                                        response: 0.48,
                                        dampingFraction: 0.88
                                    )
                                ) {
                                    store.expandPlayer()
                                }
                            }
                        }
                )
                .accessibilityHint(
                    "Tap to open the full player. Double-tap to resize."
                )

                Button {
                    store.closeVideo()
                } label: {
                    Image(systemName: "xmark")
                        .font(
                            .system(
                                size: isCompact ? 11 : 13,
                                weight: .semibold
                            )
                        )
                        .foregroundStyle(CozyTheme.textSecondary)
                        .frame(
                            width: isCompact ? 25 : 30,
                            height: controlHeight
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close mini-player")
            }
            .padding(.horizontal, isCompact ? 7 : 9)
            .frame(height: controlHeight)

            .background {
                LinearGradient(
                    colors: [
                        Color(
                            red: 91 / 255,
                            green: 57 / 255,
                            blue: 45 / 255
                        ),
                        CozyTheme.surface,
                        Color(
                            red: 39 / 255,
                            green: 27 / 255,
                            blue: 25 / 255
                        )
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            }
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(CozyTheme.warmAccent.opacity(0.16))
                    .frame(height: 0.7)
            }
            .clipShape(
                UnevenRoundedRectangle(
                    topLeadingRadius: 0,
                    bottomLeadingRadius: 10,
                    bottomTrailingRadius: 10,
                    topTrailingRadius: 0
                )
            )

            // Single tap expands. Double tap changes size.
            .gesture(
                TapGesture(count: 2)
                    .exclusively(before: TapGesture(count: 1))
                    .onEnded { result in
                        switch result {
                        case .first:
                            toggleCompactMode(in: canvasSize)

                        case .second:
                            withAnimation(
                                .spring(
                                    response: 0.48,
                                    dampingFraction: 0.88
                                )
                            ) {
                                store.expandPlayer()
                            }
                        }
                    }
            )
            .accessibilityHint(
                "Tap to open the full player. Double-tap to resize. Drag anywhere to move."
            )
        }
        .shadow(
            color: .black.opacity(0.28),
            radius: 12,
            y: 5
        )
    }

    // MARK: - Sizing

    private func width(for size: CGSize) -> CGFloat {
        if isCompact {
            return min(size.width * 0.52, 210)
        }

        // BottomNavigationBar has 22-point horizontal outer insets.
        // Match its width so the expanded mini-player aligns with it.
        return max(0, size.width - 44)
    }

    private func defaultCenter(
        in size: CGSize,
        height: CGFloat
    ) -> CGPoint {
        CGPoint(
            x: size.width / 2,
            y: size.height
                - height / 2
                - 6
                + (isBottomNavigationVisible ? 0 : 63)
        )
    }

    private func centerForCorner(
        _ corner: MiniPlayerCorner,
        in size: CGSize,
        width: CGFloat,
        height: CGFloat
    ) -> CGPoint {

        let halfWidth = width / 2
        let halfHeight = height / 2

        let left = sideInset + halfWidth
        let right = size.width - sideInset - halfWidth
        let top = verticalInset + halfHeight

        // When the lower glass bar disappears, allow the player
        // to move down into the space it previously occupied.
        let bottomOffset: CGFloat = isBottomNavigationVisible ? 0 : 63

        let bottom = size.height
            - verticalInset
            - halfHeight
            + bottomOffset

        switch corner {
        case .topLeading:
            return CGPoint(x: left, y: top)

        case .topTrailing:
            return CGPoint(x: right, y: top)

        case .bottomLeading:
            return CGPoint(x: left, y: bottom)

        case .bottomTrailing:
            return CGPoint(x: right, y: bottom)
        }
    }

    // MARK: - Dragging and snapping

    private func dragGesture(
        in size: CGSize,
        width: CGFloat,
        height: CGFloat,
        currentCenter: CGPoint
    ) -> some Gesture {

        DragGesture(
            minimumDistance: 8,
            coordinateSpace: .named("MiniPlayerCanvas")
        )
        .onChanged { value in

            // Only begin moving if the touch started inside the player.
            // Touches elsewhere remain available to the feed.
            if dragOrigin == nil {

                guard hiddenCorner == nil else { return }

                let playerRect = CGRect(
                    x: currentCenter.x - width / 2,
                    y: currentCenter.y - height / 2,
                    width: width,
                    height: height
                )

                guard playerRect.contains(value.startLocation) else {
                    return
                }

                dragOrigin = center ?? defaultCenter(
                    in: size,
                    height: height
                )
            }

            // Update position without implicit animation on every frame.
            var transaction = Transaction()
            transaction.disablesAnimations = true

            withTransaction(transaction) {
                dragOffset = value.translation
            }
        }
        .onEnded { value in

            guard let origin = dragOrigin else {
                dragOffset = .zero
                return
            }

            let releasedCenter = CGPoint(
                x: origin.x + value.translation.width,
                y: origin.y + value.translation.height
            )

            // Commit the finger's final position without animation first.
            var transaction = Transaction()
            transaction.disablesAnimations = true

            withTransaction(transaction) {
                center = releasedCenter
                dragOffset = .zero
                dragOrigin = nil
            }

            hasUserPositionedPlayer = true

            // Only hide when the player has been deliberately dragged
            // substantially beyond the screen edge.
            // Detect whether the player has been dragged into a screen edge.
            let edgeThreshold: CGFloat = 54

            let reachedLeft = releasedCenter.x <= edgeThreshold
            let reachedRight = releasedCenter.x >= size.width - edgeThreshold
            let reachedTop = releasedCenter.y <= edgeThreshold
            let reachedBottom = releasedCenter.y >= size.height - edgeThreshold

            // Determine which vertical corner to use.
            let hideAtTop: Bool

            if reachedTop {
                hideAtTop = true
            } else if reachedBottom {
                hideAtTop = false
            } else {
                switch corner {
                case .topLeading, .topTrailing:
                    hideAtTop = true
                case .bottomLeading, .bottomTrailing:
                    hideAtTop = false
                }
            }

            // Determine which horizontal corner to use.
            let hideAtLeft: Bool

            if reachedLeft {
                hideAtLeft = true
            } else if reachedRight {
                hideAtLeft = false
            } else {
                hideAtLeft = releasedCenter.x < size.width / 2
            }

            // Hide when the player reaches any wall.
            // Diagonal drags naturally select the nearest corner.
            if reachedLeft || reachedRight || reachedTop || reachedBottom {
                let destination: MiniPlayerHiddenCorner

                switch (hideAtTop, hideAtLeft) {
                case (true, true):
                    destination = .topLeading
                case (true, false):
                    destination = .topTrailing
                case (false, true):
                    destination = .bottomLeading
                case (false, false):
                    destination = .bottomTrailing
                }

                corner = {
                    switch destination {
                    case .topLeading: return .topLeading
                    case .topTrailing: return .topTrailing
                    case .bottomLeading: return .bottomLeading
                    case .bottomTrailing: return .bottomTrailing
                    }
                }()

                withAnimation(
                    .spring(response: 0.48, dampingFraction: 0.82)
                ) {
                    hiddenCorner = destination
                }

                return
            }

            // Snap into one of four screen quadrants.
            // The top and bottom zones each occupy 25% of the screen.
            // In the middle 50%, preserve the previous vertical side.
            let destination = cornerForRelease(
                releasedCenter,
                translation: value.translation,
                in: size
            )

            corner = destination

            withAnimation(
                .spring(
                    response: 0.52,
                    dampingFraction: 0.82,
                    blendDuration: 0.1
                )
            ) {
                center = centerForCorner(
                    destination,
                    in: size,
                    width: width,
                    height: height
                )
            }
        }
    }

    private func cornerForRelease(
        _ point: CGPoint,
        translation: CGSize,
        in size: CGSize
    ) -> MiniPlayerCorner {

        // A 15% vertical drag is enough to switch between top and bottom.
        let verticalThreshold = size.height * 0.15

        let dockTop: Bool

        if translation.height <= -verticalThreshold {
            dockTop = true
        } else if translation.height >= verticalThreshold {
            dockTop = false
        } else {
            // Shorter drags use the release position.
            // The middle 70% preserves the previous vertical zone.
            let topThreshold = size.height * 0.15
            let bottomThreshold = size.height * 0.85

            if point.y <= topThreshold {
                dockTop = true
            } else if point.y >= bottomThreshold {
                dockTop = false
            } else {
                switch corner {
                case .topLeading, .topTrailing:
                    dockTop = true
                case .bottomLeading, .bottomTrailing:
                    dockTop = false
                }
            }
        }

        // Horizontal position continues to determine left or right.
        let dockLeft = point.x < size.width / 2

        switch (dockTop, dockLeft) {
        case (true, true):
            return .topLeading
        case (true, false):
            return .topTrailing
        case (false, true):
            return .bottomLeading
        case (false, false):
            return .bottomTrailing
        }
    }

    // MARK: - Compact mode

    private func toggleCompactMode(in size: CGSize) {
        let becomingCompact = !isCompact

        // Calculate the dimensions of the destination size.
        let newWidth: CGFloat = becomingCompact
            ? min(size.width * 0.52, 210)
            : max(0, size.width - 44)

        let newControlHeight: CGFloat = becomingCompact ? 40 : 50
        let newHeight = newWidth / videoAspectRatio + newControlHeight

        withAnimation(
            .spring(response: 0.48, dampingFraction: 0.84)
        ) {
            isCompact = becomingCompact

            // Both sizes return to the bottom-right docking position.
            corner = .bottomTrailing
            hasUserPositionedPlayer = true

            center = centerForCorner(
                .bottomTrailing,
                in: size,
                width: newWidth,
                height: newHeight
            )
        }
    }

    // MARK: - Hide and restore

    private func restorePlayer(
        in size: CGSize,
        width: CGFloat,
        height: CGFloat
    ) {
        withAnimation(
            .spring(response: 0.48, dampingFraction: 0.84)
        ) {
            hiddenCorner = nil

            center = centerForCorner(
                corner,
                in: size,
                width: width,
                height: height
            )
        }
    }
}
