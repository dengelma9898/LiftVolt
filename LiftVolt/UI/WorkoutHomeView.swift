//
//  WorkoutHomeView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

import SwiftUI
import Observation

/// iOS 26-konforme Startansicht mit Liquid Glass Effects und modernen UI-Komponenten
struct WorkoutHomeView: View {
    @State private var viewModel = WorkoutSessionViewModel()
    @State private var showActivitySelection = false
    @State private var showAuthorizationSheet = false
    @Environment(HealthKitAuthorizationService.self) private var authService
    @Namespace private var glassNamespace
    
    var body: some View {
        NavigationStack {
            // iOS 26: GlassEffectContainer für morphende UI-Elemente
            GlassEffectContainer(spacing: 24.0) {
                VStack(spacing: 24) {
                    // Header Section mit Glass Effect
                    headerSection
                    
                    // Current Workout Section
                    if let session = viewModel.currentSession {
                        currentWorkoutSection(session)
                    } else {
                        // Start Workout Section mit prominentem Glass Effect
                        startWorkoutSection
                    }
                    
                    // Quick Stats Section (nur wenn keine aktive Session)
                    if viewModel.currentSession == nil {
                        quickStatsSection
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .navigationTitle("LiftVolt")
            .navigationBarTitleDisplayMode(.large)
            
            // iOS 26: Moderne Toolbar mit Glass-Effekten
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Verlauf", systemImage: "clock.arrow.circlepath") {
                        // Future: Historie anzeigen
                    }
                    .buttonStyle(.glass(.clear))
                }
            }
            .sheet(isPresented: $showActivitySelection) {
                ActivitySelectionView(viewModel: viewModel)
            }
            .sheet(isPresented: $showAuthorizationSheet) {
                HealthKitAuthorizationSheet(
                    authService: authService,
                    onComplete: {
                        showAuthorizationSheet = false
                        showActivitySelection = true
                    },
                    onCancel: {
                        showAuthorizationSheet = false
                    }
                )
            }
            .alert("HealthKit-Berechtigung", isPresented: $viewModel.showAuthorizationPrompt) {
                Button("Einstellungen") {
                    if #available(iOS 18.0, *) {
                        Task {
                            try await authService.requestFullAuthorization()
                        }
                    } else {
                        showAuthorizationSheet = true
                    }
                }
                Button("Abbrechen", role: .cancel) {
                    viewModel.dismissAuthorizationPrompt()
                }
            } message: {
                Text("Für Workouts benötigt LiftVolt Zugriff auf HealthKit-Daten (Herzfrequenz, Distanz, Kalorien).")
            }
            .alert("Fehler", isPresented: $viewModel.showErrorAlert) {
                Button("OK", role: .cancel) {
                    viewModel.dismissError()
                }
            } message: {
                if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                }
            }
        }
    }
    
    // MARK: - iOS 26 View Components

    @ViewBuilder
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "figure.run")
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(.tint)
                .symbolRenderingMode(.hierarchical)
                // iOS 26: Subtiler Glass Effect für Header-Icon
                .glassEffect(.clear, in: .circle)
                .glassEffectID("header-icon", in: glassNamespace)
            
            Text("Bereit für dein Workout?")
                .font(.title2)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 20)
    }

    @ViewBuilder
    private var startWorkoutSection: some View {
        VStack(spacing: 16) {
            Button(action: {
                if authService.authorizationStatus == .authorized {
                    showActivitySelection = true
                } else {
                    showAuthorizationSheet = true
                }
            }) {
                HStack {
                    Image(systemName: "play.fill")
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                    Text("Workout starten")
                        .font(.headline)
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .foregroundStyle(.white)
            }
            // iOS 26: Glass Button Style für primäre Aktion
            .buttonStyle(.glass(.regular.tint(Color.accentColor)))
            .disabled(viewModel.isLoading)
            // iOS 26: Prominenter Glass Effect für CTA
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
            .glassEffectID("main-cta", in: glassNamespace)
            
            if viewModel.isLoading {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.accentColor)
                    Text("Wird vorbereitet...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(12)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                // iOS 26: Glass Effect für Ladeindikator
                .glassEffect(.clear, in: .rect(cornerRadius: 12))
                .glassEffectID("loading", in: glassNamespace)
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func currentWorkoutSection(_ session: WorkoutSession) -> some View {
        VStack(spacing: 16) {
            // Workout Status Card mit Glass Effect
            VStack(spacing: 12) {
                HStack {
                    Image(systemName: workoutIconName(for: session.activityTypeEnum))
                        .font(.title2)
                        .foregroundStyle(.tint)
                        .symbolRenderingMode(.hierarchical)
                    
                    VStack(alignment: .leading) {
                        Text(session.activityTypeEnum.localizedDisplayName)
                            .font(.headline)
                        Text(session.statusEnum.localizedDisplayName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    // Connection Status mit Glass Effect
                    connectionStatusIcon
                }
                
                // Live Metrics (wenn verfügbar)
                if let metrics = viewModel.liveMetrics {
                    liveMetricsView(metrics)
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            // iOS 26: Interactive Glass Effect für aktive Session
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
            .glassEffectID("active-session", in: glassNamespace)
            
            // Action Buttons mit Glass Effects
            workoutActionButtons
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func liveMetricsView(_ metrics: LiveWorkoutMetrics) -> some View {
        HStack(spacing: 20) {
            metricCard(
                title: "Zeit",
                value: formatDuration(metrics.currentDuration),
                id: "time-metric"
            )
            
            metricCard(
                title: "Distanz", 
                value: formatDistance(metrics.currentDistance),
                id: "distance-metric"
            )
            
            if let heartRate = metrics.liveHeartRate {
                metricCard(
                    title: "❤️ BPM",
                    value: "\(Int(heartRate))",
                    id: "heartrate-metric"
                )
            }
        }
    }

    @ViewBuilder
    private func metricCard(title: String, value: String, id: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .monospacedDigit()
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        // iOS 26: Subtile Glass Effects für Metriken
        .glassEffect(.clear, in: .rect(cornerRadius: 8))
        .glassEffectID(id, in: glassNamespace)
    }

    @ViewBuilder
    private var workoutActionButtons: some View {
        HStack(spacing: 12) {
            if viewModel.sessionStatus == .active {
                // Pause Button
                Button(action: {
                    Task {
                        await viewModel.pauseWorkout()
                    }
                }) {
                    HStack {
                        Image(systemName: "pause.fill")
                        Text("Pause")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .foregroundStyle(.orange)
                }
                // iOS 26: Glass Button für Pause
                .buttonStyle(.glass(.regular.tint(.orange)))
                .glassEffectID("pause-btn", in: glassNamespace)
            } else if viewModel.sessionStatus == .paused {
                // Resume Button
                Button(action: {
                    Task {
                        await viewModel.resumeWorkout()
                    }
                }) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("Fortsetzen")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .foregroundStyle(.green)
                }
                // iOS 26: Glass Button für Resume
                .buttonStyle(.glass(.regular.tint(.green)))
                .glassEffectID("resume-btn", in: glassNamespace)
            }
            
            // Stop Button
            Button(action: {
                Task {
                    await viewModel.requestStopWorkout()
                }
            }) {
                HStack {
                    Image(systemName: "stop.fill")
                    Text("Stoppen")
                }
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .foregroundStyle(.red)
            }
            // iOS 26: Glass Button für Stop (kritische Aktion)
            .buttonStyle(.glass(.regular.tint(.red)))
            .glassEffectID("stop-btn", in: glassNamespace)
        }
        .disabled(viewModel.isLoading)
    }

    @ViewBuilder
    private var connectionStatusIcon: some View {
        VStack(spacing: 2) {
            Image(systemName: viewModel.isConnected ? "applewatch" : "applewatch.slash")
                .font(.title3)
                .foregroundStyle(viewModel.isConnected ? .green : .orange)
                .symbolRenderingMode(.hierarchical)
            
            Text(viewModel.isConnected ? "Verbunden" : "Getrennt")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        // iOS 26: Glass Effect für Verbindungsstatus
        .glassEffect(.clear, in: .rect(cornerRadius: 8))
        .glassEffectID("connection-status", in: glassNamespace)
    }

    @ViewBuilder
    private var quickStatsSection: some View {
        VStack(spacing: 12) {
            Text("Letzte Workouts")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Placeholder für Historie mit Glass Effect
            VStack(spacing: 8) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.title2)
                    .foregroundStyle(.tertiary)
                    .symbolRenderingMode(.hierarchical)
                
                Text("Keine Workouts gefunden")
                    .font(.body)
                    .foregroundStyle(.secondary)
                Text("Starte dein erstes Workout!")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 100)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            // iOS 26: Glass Effect für Historie-Platzhalter
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("history-placeholder", in: glassNamespace)
        }
        .padding(.horizontal)
    }
    
    // MARK: - Helper Methods
    
    private func workoutIconName(for activityType: WorkoutActivityType) -> String {
        switch activityType {
        case .running:
            return "figure.run"
        case .cycling:
            return "figure.outdoor.cycle"
        case .hiking:
            return "figure.hiking"
        case .walking:
            return "figure.walk"
        case .strength:
            return "dumbbell"
        case .yoga:
            return "figure.yoga"
        case .swimming:
            return "figure.pool.swim"
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
    
    private func formatDistance(_ distance: Double) -> String {
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.2f km", distance / 1000)
        }
    }
}

// MARK: - Private Extensions for Display Names

private extension WorkoutActivityType {
    var localizedDisplayName: String {
        switch self {
        case .running:
            return "Laufen"
        case .cycling:
            return "Radfahren"
        case .hiking:
            return "Wandern"
        case .walking:
            return "Gehen"
        case .strength:
            return "Krafttraining"
        case .yoga:
            return "Yoga"
        case .swimming:
            return "Schwimmen"
        }
    }
}

private extension WorkoutStatus {
    var localizedDisplayName: String {
        switch self {
        case .planned:
            return "Geplant"
        case .active:
            return "Aktiv"
        case .paused:
            return "Pausiert"
        case .completed:
            return "Abgeschlossen"
        case .cancelled:
            return "Abgebrochen"
        }
    }
}

#Preview {
    WorkoutHomeView()
}