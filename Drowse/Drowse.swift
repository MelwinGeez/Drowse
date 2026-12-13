//  Drowse.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import SwiftUI
import UIKit

@MainActor
final class DrowseAppDelegate: NSObject, UIApplicationDelegate {
    static var orientationMask: UIInterfaceOrientationMask = .portrait

    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        Self.orientationMask
    }

    static func setOrientationMask(
        _ mask: UIInterfaceOrientationMask
    ) {
        orientationMask = mask

        guard let scene = UIApplication.shared.connectedScenes
            .first(where: {
                $0.activationState == .foregroundActive
            }) as? UIWindowScene else {
            return
        }

        scene.requestGeometryUpdate(
            .iOS(interfaceOrientations: mask)
        ) { error in
            print(
                "[Drowse Orientation] Could not update orientation: \(error)"
            )
        }
    }
}

@main
struct Drowse: App {
    @UIApplicationDelegateAdaptor(DrowseAppDelegate.self)
    private var appDelegate

    @StateObject private var store = DrowseStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
                .onChange(
                    of: store.isPlayerExpanded,
                    initial: true
                ) { _, isExpanded in
                    DrowseAppDelegate.setOrientationMask(
                        isExpanded
                            ? [.portrait, .landscapeLeft, .landscapeRight]
                            : .portrait
                    )
                }
        }
    }
}
