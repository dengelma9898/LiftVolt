//
//  LiftVoltApp.swift
//  LiftVolt
//
//  Created by Dominik Engelmann on 28.09.25.
//

import SwiftUI
import CoreData
import HealthKit
import Observation
import SwiftUI

@main
struct LiftVoltApp: App {
    let persistenceController = PersistenceController.shared
    
    @State private var healthKitAuthorizationService = HealthKitAuthorizationService.shared
    @State private var workoutSyncService = WorkoutSyncService.shared
    @State private var workoutCoordinator = WorkoutCoordinator.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
                .environment(healthKitAuthorizationService)
                .onAppear {
                    Task {
                        // Überprüfe HealthKit-Status beim App-Start
                        _ = await healthKitAuthorizationService.checkAuthorizationStatus()
                        
                        // Initialisiere WatchConnectivity-Sync
                        await workoutSyncService.performFullSync()
                        await workoutSyncService.requestLiveSnapshot()
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
                    Task {
                        await workoutSyncService.performFullSync()
                        await workoutSyncService.requestLiveSnapshot()
                    }
                }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task {
                            await workoutSyncService.performFullSync()
                            await workoutSyncService.requestLiveSnapshot()
                        }
                    }
                }
        }
    }
}
