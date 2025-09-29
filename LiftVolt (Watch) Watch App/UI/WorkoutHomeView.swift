//
//  WorkoutHomeView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Refactored for watchOS HIG compliance.
//

import SwiftUI

/// HIG-konforme Startansicht der watchOS-App - Wrapper für SimpleWorkoutHomeView
/// Diese Datei existiert für Kompatibilität und nutzt die HIG-optimierte Implementierung
struct WorkoutHomeView: View {
    var body: some View {
        SimpleWorkoutHomeView()
    }
}

#Preview {
    WorkoutHomeView()
}