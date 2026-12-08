//  Drowse.swift
//  Drowse
//  Created by Melwin Gustafsson on 2026-12-06.

import SwiftUI

@main
struct Drowse: App {
    @StateObject private var store = DrowseStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
        }
    }
}
