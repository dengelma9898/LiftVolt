//
//  LiftVoltApp.swift
//  LiftVolt
//
//  Created by Dominik Engelmann on 28.09.25.
//

import SwiftUI
import CoreData

@main
struct LiftVoltApp: App {
    let persistenceController = PersistenceController.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.managedObjectContext, persistenceController.container.viewContext)
        }
    }
}
