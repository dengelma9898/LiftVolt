//
//  ContentView.swift
//  LiftVolt
//
//  Created by Dominik Engelmann on 28.09.25.
//

import SwiftUI
import CoreData

struct ContentView: View {
    var body: some View {
        WorkoutHomeView()
    }
}

#Preview {
    ContentView()
        .environment(\.managedObjectContext, PersistenceController.preview.container.viewContext)
}
