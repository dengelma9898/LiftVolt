//
//  LiftVolt__Watch_App.swift
//  LiftVolt (Watch) Watch App
//
//  Created by Dominik Engelmann on 28.09.25.
//

import SwiftUI
import Observation

@main
struct LiftVolt__Watch__Watch_AppApp: App {
    @State private var watchSync = WatchSyncService.shared
    var body: some Scene {
        WindowGroup {
            ContentView()
                .onAppear {
                    _ = watchSync
                }
        }
    }
}
