//
//  CubisApp.swift
//  Cubis
//
//  Created by Atakan Akkapulu on 15.04.2026.
//

import SwiftUI

@main
struct CubisApp: App {
    @StateObject private var lang = LanguageManager.shared
    @StateObject private var session = SessionStore.shared
    @StateObject private var deepLinks = DeepLinkManager.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        GradeBackgroundRefreshManager.shared.register()
        GradeBackgroundRefreshManager.shared.scheduleIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(lang)
                .environmentObject(session)
                .environmentObject(deepLinks)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background {
                GradeBackgroundRefreshManager.shared.scheduleIfNeeded()
            }
        }
    }
}
