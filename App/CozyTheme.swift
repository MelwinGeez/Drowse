//  CozyTheme.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-07.

import SwiftUI

enum CozyTheme {
    static let background = Color(
        red: 38.0 / 255.0,
        green: 29.0 / 255.0,
        blue: 27.0 / 255.0
    )

    static let surface = Color(
        red: 57.0 / 255.0,
        green: 42.0 / 255.0,
        blue: 37.0 / 255.0
    )

    static let elevatedSurface = Color(
        red: 89.0 / 255.0,
        green: 64.0 / 255.0,
        blue: 52.0 / 255.0
    )

    static let warmAccent = Color(
        red: 217.0 / 255.0,
        green: 154.0 / 255.0,
        blue: 112.0 / 255.0
    )

    static let secondaryAccent = Color(
        red: 185.0 / 255.0,
        green: 130.0 / 255.0,
        blue: 120.0 / 255.0
    )

    static let textPrimary = Color(
        red: 243.0 / 255.0,
        green: 231.0 / 255.0,
        blue: 217.0 / 255.0
    )

    static let textSecondary = Color(
        red: 201.0 / 255.0,
        green: 182.0 / 255.0,
        blue: 168.0 / 255.0
    )

    static let border = secondaryAccent.opacity(0.25)

    static var backgroundGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(
                    color: Color(
                        red: 75.0 / 255.0,
                        green: 48.0 / 255.0,
                        blue: 39.0 / 255.0
                    ),
                    location: 0.0
                ),
                .init(color: background, location: 0.43),
                .init(
                    color: Color(
                        red: 17.0 / 255.0,
                        green: 13.0 / 255.0,
                        blue: 13.0 / 255.0
                    ),
                    location: 1.0
                )
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }

    static var ambientGlow: RadialGradient {
        RadialGradient(
            colors: [
                warmAccent.opacity(0.15),
                secondaryAccent.opacity(0.055),
                .clear
            ],
            center: .topLeading,
            startRadius: 5,
            endRadius: 430
        )
    }
}
