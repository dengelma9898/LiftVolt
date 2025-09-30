//
//  ActiveWorkoutView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

import SwiftUI

/// iOS 26-konforme aktive Workout-Ansicht mit Liquid Glass Effects und modernen UI-Komponenten
struct ActiveWorkoutView: View {
    @State private var viewModel = WorkoutSessionViewModel()
    @Environment(\.dismiss) private var dismiss
    @Namespace private var glassNamespace
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Status Bar mit Glass Effect
                statusBar
                
                ScrollView {
                    // iOS 26: GlassEffectContainer für morphende Metriken
                    GlassEffectContainer(spacing: 24.0) {
                        VStack(spacing: 24) {
                            // Primary Metrics mit prominentem Glass Effect
                            primaryMetricsSection
                            
                            // Secondary Metrics Grid
                            secondaryMetricsSection
                            
                            // Control Buttons mit Glass Styles
                            controlButtonsSection
                            
                            // Connection Status mit Glass Effect
                            connectionStatusSection
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $viewModel.showStopConfirmation) {
                StopConfirmationSheet(viewModel: viewModel)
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
    private var statusBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "chevron.left")
                    .font(.title3)
                    .foregroundStyle(.tint)
                    .symbolRenderingMode(.hierarchical)
            }
            // iOS 26: Glass Button für Navigation
            .buttonStyle(.glass(.clear))
            
            Spacer()
            
            if let session = viewModel.currentSession {
                VStack(spacing: 2) {
                    Text(session.activityTypeEnum.localizedDisplayName)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Text(session.statusEnum.localizedDisplayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            // Live indicator mit Glass Effect
            liveIndicator
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        // iOS 26: Glass Effect für Status Bar
        .glassEffect(.clear, in: .rect(cornerRadius: 0))
    }

    @ViewBuilder
    private var liveIndicator: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(viewModel.sessionStatus == .active ? .red : .orange)
                .frame(width: 8, height: 8)
                .opacity(viewModel.sessionStatus == .active ? 1 : 0.6)
                .symbolEffect(.pulse, isActive: viewModel.sessionStatus == .active)
            
            Text(viewModel.sessionStatus == .active ? "LIVE" : "PAUSE")
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(viewModel.sessionStatus == .active ? .red : .orange)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial, in: Capsule())
        // iOS 26: Glass Effect für Live-Indikator
        .glassEffect(.clear, in: .capsule)
        .glassEffectID("live-indicator", in: glassNamespace)
    }

    @ViewBuilder
    private var primaryMetricsSection: some View {
        if let metrics = viewModel.liveMetrics {
            VStack(spacing: 20) {
                // Zeit - Hauptmetrik mit prominentem Glass Effect
                VStack(spacing: 8) {
                    Text("ZEIT")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    
                    Text(formatDuration(metrics.currentDuration))
                        .font(.system(size: 48, weight: .light, design: .monospaced))
                        .foregroundStyle(.primary)
                }
                .glassEffectID("main-timer", in: glassNamespace)
                
                // Distanz & Pace Grid
                HStack(spacing: 20) {
                    primaryMetricCard(
                        title: "DISTANZ",
                        value: formatDistance(metrics.currentDistance),
                        color: .blue,
                        id: "distance-primary"
                    )
                    
                    primaryMetricCard(
                        title: "PACE",
                        value: formatPace(metrics.currentPace ?? 0),
                        color: .green,
                        id: "pace-primary"
                    )
                }
            }
            .padding(.vertical, 24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            // iOS 26: Interactive Glass Effect für primäre Metriken
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
            .glassEffectID("primary-metrics", in: glassNamespace)
        } else {
            // Placeholder mit Glass Effect
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.2)
                    .tint(.accentColor)
                
                Text("Metriken werden geladen...")
                    .font(.body)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 160)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            // iOS 26: Glass Effect für Loading-State
            .glassEffect(.clear, in: .rect(cornerRadius: 16))
            .glassEffectID("metrics-loading", in: glassNamespace)
        }
    }

    @ViewBuilder
    private func primaryMetricCard(title: String, value: String, color: Color, id: String) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            
            Text(value)
                .font(.title)
                .fontWeight(.semibold)
                .foregroundStyle(color)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Glass Effect für Metrik-Karten
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID(id, in: glassNamespace)
    }

    @ViewBuilder
    private var secondaryMetricsSection: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            // Herzfrequenz
            MetricCard(
                title: "HERZFREQUENZ",
                value: formatHeartRate(viewModel.liveMetrics?.liveHeartRate),
                icon: "heart.fill",
                color: .red,
                id: "heartrate-card",
                namespace: glassNamespace
            )
            
            // Kalorien
            MetricCard(
                title: "KALORIEN",
                value: formatCalories(viewModel.liveMetrics?.caloriesBurned),
                icon: "flame.fill",
                color: .orange,
                id: "calories-card",
                namespace: glassNamespace
            )
            
            // Durchschnittsherzfrequenz (Placeholder)
            MetricCard(
                title: "⌀ HERZFREQUENZ",
                value: "—", // Nicht verfügbar in LiveWorkoutMetrics
                icon: "heart.circle.fill",
                color: .pink,
                id: "avg-heartrate-card",
                namespace: glassNamespace
            )
            
            // Geschwindigkeit (berechnet aus Pace)
            MetricCard(
                title: "GESCHWINDIGKEIT",
                value: formatSpeed(viewModel.liveMetrics?.currentPace),
                icon: "speedometer",
                color: .cyan,
                id: "speed-card",
                namespace: glassNamespace
            )
        }
    }

    @ViewBuilder
    private var controlButtonsSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                if viewModel.sessionStatus == .active {
                    // Pause Button
                    ControlButton(
                        title: "Pause",
                        icon: "pause.fill",
                        color: .orange,
                        isLoading: viewModel.isLoading,
                        id: "pause-control",
                        namespace: glassNamespace
                    ) {
                        Task {
                            await viewModel.pauseWorkout()
                        }
                    }
                } else if viewModel.sessionStatus == .paused {
                    // Resume Button
                    ControlButton(
                        title: "Fortsetzen",
                        icon: "play.fill",
                        color: .green,
                        isLoading: viewModel.isLoading,
                        id: "resume-control",
                        namespace: glassNamespace
                    ) {
                        Task {
                            await viewModel.resumeWorkout()
                        }
                    }
                }
                
                // Stop Button
                ControlButton(
                    title: "Stoppen",
                    icon: "stop.fill",
                    color: .red,
                    isLoading: viewModel.isLoading,
                    id: "stop-control",
                    namespace: glassNamespace
                ) {
                    Task {
                        await viewModel.requestStopWorkout()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var connectionStatusSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: viewModel.isConnected ? "applewatch" : "applewatch.slash")
                    .font(.title3)
                    .foregroundStyle(viewModel.isConnected ? .green : .orange)
                    .symbolRenderingMode(.hierarchical)
                
                Text(viewModel.isConnected ? "Mit Apple Watch verbunden" : "Verbindung zur Apple Watch getrennt")
                    .font(.body)
                    .foregroundStyle(viewModel.isConnected ? .green : .orange)
            }
            
            if !viewModel.isConnected {
                Text("Das Workout läuft weiter. Daten werden synchronisiert, sobald die Verbindung wiederhergestellt ist.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Glass Effect für Verbindungsstatus
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID("connection-status", in: glassNamespace)
    }
    
    // MARK: - Helper Methods
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60
        
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
    
    private func formatDistance(_ distance: Double) -> String {
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.2f km", distance / 1000)
        }
    }
    
    private func formatPace(_ pace: Double) -> String {
        let minutes = Int(pace) / 60
        let seconds = Int(pace) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func formatHeartRate(_ heartRate: Double?) -> String {
        guard let heartRate = heartRate else { return "—" }
        return String(format: "%.0f BPM", heartRate)
    }
    
    private func formatCalories(_ calories: Double?) -> String {
        guard let calories = calories else { return "—" }
        return String(format: "%.0f kcal", calories)
    }
    
    private func formatSpeed(_ pace: Double?) -> String {
        guard let pace = pace, pace > 0 else { return "—" }
        // Pace ist in Sekunden pro Meter, konvertiere zu km/h
        let speedMeterPerSecond = 1.0 / pace
        let speedKmPerHour = speedMeterPerSecond * 3.6
        return String(format: "%.1f km/h", speedKmPerHour)
    }
}

// MARK: - iOS 26 Metric Card Component

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let id: String
    let namespace: Namespace.ID
    
    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                    .symbolRenderingMode(.hierarchical)
                
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                
                Spacer()
            }
            
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Glass Effect für Metrik-Karten
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID(id, in: namespace)
    }
}

// MARK: - iOS 26 Control Button Component

struct ControlButton: View {
    let title: String
    let icon: String
    let color: Color
    let isLoading: Bool
    let id: String
    let namespace: Namespace.ID
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.white)
                } else {
                    Image(systemName: icon)
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                }
                
                Text(title)
                    .font(.headline)
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 56)
            .foregroundStyle(.white)
        }
        // iOS 26: Glass Button Style für Steuerung
        .buttonStyle(.glass(.regular.tint(color)))
        .disabled(isLoading)
        // iOS 26: Glass Effect für Buttons
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
        .glassEffectID(id, in: namespace)
    }
}

// MARK: - Private Extensions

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
    ActiveWorkoutView()
}