//  AmbientBackground.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-08.


import SwiftUI

struct DrowseAmbientBackground: View {
    @Environment(\.accessibilityReduceMotion)
    private var reduceMotion

    @State private var firstDrift = false
    @State private var secondDrift = false
    @State private var thirdDrift = false

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                CozyTheme.backgroundGradient
                CozyTheme.ambientGlow

                // First warm light
                glowOrb(
                    color: CozyTheme.warmAccent,
                    size: 430,
                    opacity: 0.30
                )
                .position(
                    x: geometry.size.width * (firstDrift ? 0.34 : 0.12),
                    y: geometry.size.height * (firstDrift ? 0.32 : 0.12)
                )
                .scaleEffect(firstDrift ? 1.12 : 0.88)

                // Second, softer light
                glowOrb(
                    color: CozyTheme.secondaryAccent,
                    size: 390,
                    opacity: 0.25
                )
                .position(
                    x: geometry.size.width * (secondDrift ? 0.66 : 0.88),
                    y: geometry.size.height * (secondDrift ? 0.68 : 0.28)
                )
                .scaleEffect(secondDrift ? 0.88 : 1.12)

                // Third light
                glowOrb(
                    color: CozyTheme.warmAccent,
                    size: 450,
                    opacity: 0.20
                )
                .position(
                    x: geometry.size.width * (thirdDrift ? 0.28 : 0.72),
                    y: geometry.size.height * (thirdDrift ? 0.78 : 0.55)
                )
                .scaleEffect(thirdDrift ? 1.10 : 0.90)
            }
            .frame(
                width: geometry.size.width,
                height: geometry.size.height
            )
            .clipped()
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }

            withAnimation(
                .easeInOut(duration: 42)
                    .repeatForever(autoreverses: true)
            ) {
                firstDrift = true
            }

            withAnimation(
                .easeInOut(duration: 55)
                    .repeatForever(autoreverses: true)
                    .delay(4)
            ) {
                secondDrift = true
            }

            withAnimation(
                .easeInOut(duration: 49)
                    .repeatForever(autoreverses: true)
                    .delay(9)
            ) {
                thirdDrift = true
            }
        }
    }

    private func glowOrb(
        color: Color,
        size: CGFloat,
        opacity: Double
    ) -> some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [
                        color.opacity(opacity),
                        color.opacity(opacity * 0.65),
                        color.opacity(opacity * 0.20),
                        .clear
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: size * 0.5
                )
            )
            .frame(width: size, height: size)
            .blur(radius: 42)
    }
}

struct DrowseAmbientHeader: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: Double = 0

    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size

            ZStack {
                // Gentle warmth behind the Drowse header.
                Circle()
                    .fill(CozyTheme.warmAccent.opacity(0.19))
                    .frame(width: 210, height: 150)
                    .blur(radius: 55)
                    .position(
                        x: size.width * 0.22,
                        y: size.height * 0.35
                    )

                Circle()
                    .fill(CozyTheme.secondaryAccent.opacity(0.17))
                    .frame(width: 190, height: 150)
                    .blur(radius: 55)
                    .position(
                        x: size.width * 0.83,
                        y: size.height * 0.50
                    )

                // Small drifting lights.
                firefly(
                    in: size,
                    x: 0.12, y: 0.12,
                    diameter: 22,
                    offset: 0.0,
                    color: CozyTheme.warmAccent
                )

                firefly(
                    in: size,
                    x: 0.34, y: 0.22,
                    diameter: 19,
                    offset: 1.4,
                    color: CozyTheme.secondaryAccent
                )

                firefly(
                    in: size,
                    x: 0.57, y: 0.38,
                    diameter: 24,
                    offset: 2.7,
                    color: CozyTheme.warmAccent
                )

                firefly(
                    in: size,
                    x: 0.78, y: 0.18,
                    diameter: 21,
                    offset: 4.0,
                    color: CozyTheme.secondaryAccent
                )

                firefly(
                    in: size,
                    x: 0.91, y: 0.40,
                    diameter: 18,
                    offset: 5.2,
                    color: CozyTheme.warmAccent
                )
            }
            .frame(width: size.width, height: size.height)
            .clipped()
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }

            withAnimation(
                .linear(duration: 52)
                    .repeatForever(autoreverses: false)
            ) {
                phase = .pi * 2
            }
        }
    }

    private func firefly(
        in canvasSize: CGSize,
        x: CGFloat,
        y: CGFloat,
        diameter: CGFloat,
        offset: Double,
        color: Color
    ) -> some View {
        let angle = phase + offset

        let driftX = CGFloat(sin(angle)) * 65
        let driftY = CGFloat(cos(angle * 0.73)) * 30
        
        return Circle()
            .fill(
                RadialGradient(
                    colors: [
                        color.opacity(0.38),
                        color.opacity(0.22),
                        color.opacity(0.07),
                        .clear
                    ],
                    center: .center,
                    startRadius: 0,
                    endRadius: diameter * 3.5
                )
            )
            .frame(
                width: diameter * 11,
                height: diameter * 11
            )
            .blur(radius: diameter * 2.4)
            .position(
                x: canvasSize.width * x + driftX,
                y: canvasSize.height * y + driftY
            )
    }
}
