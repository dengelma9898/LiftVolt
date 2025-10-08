//
//  WorkoutHomeView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for watchOS 26 Liquid Glass and Toolbar APIs.
//

import SwiftUI
import Combine
import WatchKit

/// watchOS 26-konforme Startansicht mit Liquid Glass und modernen Toolbar APIs
struct WorkoutHomeView: View {
    @State private var showActivitySelection = false
    @State private var showAuthorizationAlert = false
    @State private var showSettings = false
    @State private var showActiveWorkout = false
    @State private var isLoading = false
    @State private var authService = HealthKitAuthorizationService.shared
    @State private var workoutViewModel = WorkoutSessionViewModel()
    @State private var hasActiveiPhoneWorkout = false
    @State private var cancellables = Set<AnyCancellable>()
    @Environment(\.deviceMetrics) private var metrics

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                VStack(spacing: 0) {
                    // Flexible content area - takes available space
                    VStack(spacing: metrics.defaultSpacing) {
                        Spacer(minLength: metrics.isSmallWatch ? 16 : 20)
                        
                        Text("LiftVolt")
                            .font(.system(size: metrics.scaledFont(28), weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        
                        Text("Los geht's! 💪")
                            .font(.system(size: metrics.scaledFont(16), weight: .medium))
                            .foregroundStyle(.secondary)
                        
                        Spacer(minLength: metrics.halfSpacing)
                    }
                    .frame(maxWidth: .infinity)
                    .layoutPriority(1) // Give this flex priority
                    
                    // Fixed bottom area for buttons - responsive spacing
                    HStack(spacing: metrics.isSmallWatch ? 16 : 24) {
                        // History button (left)
                        Button(action: {
                            // Future: Navigate to workout history
                        }) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: metrics.scaledFont(20)))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.glass(.clear))
                        .frame(width: metrics.buttonHeight - 6, height: metrics.buttonHeight - 6)
                        .clipShape(Circle())
                        
                        // Workout Start button (center) - primary action, larger size
                        Button(action: {
                            if hasActiveiPhoneWorkout {
                                // Zeige aktives iPhone-Workout
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    showActiveWorkout = true
                                }
                            } else if authService.authorizationStatus == .authorized {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    showActivitySelection = true
                                }
                            } else {
                                showAuthorizationAlert = true
                            }
                        }) {
                            Image(systemName: hasActiveiPhoneWorkout ? "iphone" : "play.circle.fill")
                                .font(.system(size: metrics.scaledFont(24)))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.glass(.regular.tint(hasActiveiPhoneWorkout ? .blue : .green)))
                        .frame(width: metrics.buttonHeight + 4, height: metrics.buttonHeight + 4) // Slightly larger primary button
                        .clipShape(Circle())
                        .disabled(isLoading)
                        
                        // Settings button (right)
                        Button(action: {
                            showSettings = true
                        }) {
                            Image(systemName: "gearshape")
                                .font(.system(size: metrics.scaledFont(20)))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.glass(.clear))
                        .frame(width: metrics.buttonHeight - 6, height: metrics.buttonHeight - 6)
                        .clipShape(Circle())
                    }
                    .padding(.horizontal, metrics.cardPadding)
                    .padding(.bottom, metrics.halfSpacing)
                }
            }
            .navigationBarHidden(true)
            .ignoresSafeArea(.container, edges: .bottom)
            .sheet(isPresented: $showActivitySelection) {
                ActivitySelectionView()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .sheet(isPresented: $showActiveWorkout) {
                ActiveWorkoutView(viewModel: workoutViewModel)
            }
            .alert("HealthKit-Berechtigung", isPresented: $showAuthorizationAlert) {
                Button("Berechtigung erteilen") {
                    Task {
                        isLoading = true
                        do {
                            try await authService.requestFullAuthorization()
                            showActivitySelection = true
                        } catch {
                            // Error wird im AuthService gehandelt
                        }
                        isLoading = false
                    }
                }
                Button("Abbrechen", role: .cancel) {
                    showAuthorizationAlert = false
                }
            } message: {
                Text("LiftVolt benötigt Zugriff auf HealthKit für Herzfrequenz, Distanz und Workout-Daten.")
            }
            .onAppear {
                setupiPhoneWorkoutSync()
            }
            .onReceive(NotificationCenter.default.publisher(for: .watchActiveWorkoutFromiPhone)) { notification in
                handleiPhoneWorkoutUpdate(notification)
            }
        }
    }
    
    // MARK: - iPhone Workout Sync Methods
    
    private func setupiPhoneWorkoutSync() {
        // Prüfe beim App-Start ob iPhone-Workout aktiv ist
        if WatchSyncService.shared.hasActiveWorkoutFromiPhone {
            hasActiveiPhoneWorkout = true
            workoutViewModel.loadActiveiPhoneWorkout()
        }
        
        // Subscribiere auf WatchSyncService Änderungen
        WatchSyncService.shared.$hasActiveWorkoutFromiPhone
            .receive(on: DispatchQueue.main)
            .sink { [self] hasActive in
                hasActiveiPhoneWorkout = hasActive
                if hasActive {
                    workoutViewModel.loadActiveiPhoneWorkout()
                } else {
                    // Reset ViewModel wenn iPhone-Workout beendet
                    workoutViewModel = WorkoutSessionViewModel()
                }
            }
            .store(in: &cancellables)
    }
    
    private func handleiPhoneWorkoutUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo else { return }
        
           if let status = userInfo["status"] as? String {
               if status == "completed" {
                   hasActiveiPhoneWorkout = false
                   workoutViewModel = WorkoutSessionViewModel()
               } else if status == "inactive" {
                hasActiveiPhoneWorkout = false
                workoutViewModel = WorkoutSessionViewModel()
            } else if let workoutId = userInfo["workoutId"] as? UUID,
                      let activity = userInfo["activity"] as? WorkoutActivityType {
                hasActiveiPhoneWorkout = true
                workoutViewModel.startiPhoneWorkoutControl(workoutId: workoutId, activity: activity)
                
                // Setze Pause-Status wird automatisch durch loadActiveiPhoneWorkout gesetzt
            }
        }
    }
    
}


#Preview {
    WorkoutHomeView()
}