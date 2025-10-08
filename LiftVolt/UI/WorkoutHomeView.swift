//
//  WorkoutHomeView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

import SwiftUI
import Observation
import Combine

/// iOS 26-konforme Startansicht mit Liquid Glass Effects und modernen UI-Komponenten
struct WorkoutHomeView: View {
    @State private var viewModel = WorkoutSessionViewModel()
    @State private var showActivitySelection = false
    @State private var navigateToActiveView = false
    @State private var showAuthorizationSheet = false
    @State private var showSummary = false
    @State private var selectedHistorySession: WorkoutSession?
    @Environment(HealthKitAuthorizationService.self) private var authService
    @Namespace private var glassNamespace
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    headerSection
                    
                    if let session = viewModel.currentSession,
                       session.statusEnum == .active || session.statusEnum == .paused {
                        currentWorkoutSection(session)
                    } else {
                        startWorkoutSection
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 32)
                .padding(.bottom, 48)
            }
            .background(HomeBackgroundView().ignoresSafeArea())
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            
            // iOS 26: Moderne Toolbar mit Glass-Effekten
            .toolbar {
                ToolbarItem(placement: .principal) {
                    TitleView()
                }
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink(destination: SettingsView()) {
                        Image(systemName: "gearshape")
                    }
                    .buttonStyle(.glass(.clear))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink(destination: WorkoutHistoryView()) {
                        Label("Verlauf", systemImage: "clock.arrow.circlepath")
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
            // Workout-Zusammenfassung nach Abschluss
            .sheet(isPresented: $showSummary, onDismiss: { selectedHistorySession = nil }) {
                if let session = (selectedHistorySession ?? viewModel.lastCompletedSession) {
                    WorkoutSummaryView(session: session)
                }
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
            // Navigation in aktive Ansicht, sobald eine Session aktiv ist
            .navigationDestination(isPresented: $navigateToActiveView) {
                ActiveWorkoutView(viewModel: viewModel)
            }
            .onAppear {
                if let session = viewModel.currentSession,
                   (session.statusEnum == .active || session.statusEnum == .paused) {
                    navigateToActiveView = true
                }
            }
            // Reagiere auf neue/aktualisierte Session und navigiere in die aktive Ansicht
            .onChange(of: viewModel.currentSession) { _, newSession in
                if let session = newSession {
                    if session.statusEnum == .active || session.statusEnum == .paused {
                        navigateToActiveView = true
                    }
                }
                // Wenn keine Session mehr vorhanden ist, zur Startansicht zurück
                if newSession == nil {
                    navigateToActiveView = false
                }
            }
            // Reagiere auf Statuswechsel und zeige bei Abschluss die Zusammenfassung
            .onChange(of: viewModel.sessionStatus) { _, newStatus in
                if newStatus == .completed {
                    navigateToActiveView = false
                    selectedHistorySession = nil
                    showSummary = true
                } else if newStatus == .cancelled {
                    navigateToActiveView = false
                    showSummary = false
                }
            }
        }
    }
    
    // MARK: - iOS 26 View Components

    @ViewBuilder
    private var headerSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.thinMaterial)
                    .frame(width: 72, height: 72)
                    .glassEffect(.clear, in: .circle)
                    .glassEffectID("header-icon", in: glassNamespace)
                Image(systemName: "figure.run")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(.tint)
                    .symbolRenderingMode(.hierarchical)
            }
            
            VStack(spacing: 6) {
                Text("Bereit für dein Workout?")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                Text("Starte ein Training oder sieh dir den Verlauf über die Toolbar an.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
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
                Label("Workout starten", systemImage: "play.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .foregroundStyle(.white)
            }
            .buttonStyle(.glass(.regular.tint(Color.accentColor)))
            .disabled(viewModel.isLoading)
            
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
        .padding(.horizontal, 4)
        .onChange(of: viewModel.sessionStatus) { _, newStatus in
            if newStatus == .active {
                navigateToActiveView = true
            }
        }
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

// MARK: - Animated Background

private struct HomeBackgroundView: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color.black.opacity(0.92),
                Color.black.opacity(0.86)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(
            RadialGradient(
                colors: [Color.accentColor.opacity(0.35), .clear],
                center: .topLeading,
                startRadius: 0,
                endRadius: 280
            )
        )
        .overlay(
            RadialGradient(
                colors: [Color.purple.opacity(0.28), .clear],
                center: .bottomTrailing,
                startRadius: 0,
                endRadius: 320
            )
        )
    }
}

private struct TitleView: View {
    var body: some View {
        Text("LiftVolt")
            .font(.system(size: 32, weight: .heavy, design: .rounded))
            .foregroundStyle(
                AngularGradient(
                    colors: [Color.accentColor, Color.purple, Color.accentColor.opacity(0.8)],
                    center: .center
                )
            )
            .shadow(color: Color.accentColor.opacity(0.25), radius: 6, x: 0, y: 3)
            .blendMode(.plusLighter)
            .accessibilityAddTraits(.isHeader)
    }
}