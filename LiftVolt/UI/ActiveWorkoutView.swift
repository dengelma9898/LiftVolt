//
//  ActiveWorkoutView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

#if os(iOS)
import CoreLocation
#endif
import SwiftUI
import Observation

/// iOS 26-konforme aktive Workout-Ansicht mit Liquid Glass Effects und modernen UI-Komponenten
struct ActiveWorkoutView: View {
    @Bindable var viewModel: WorkoutSessionViewModel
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
                            primaryMetricsContent
                            
                            // Secondary Metrics Grid
                            secondaryMetricsContent
                            
                            // Control Buttons mit Glass Styles
                            controlButtonsSection
                            
                            // Connection Status mit Glass Effect
                            if shouldShowConnectionStatus {
                                connectionStatusSection
                            }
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
            // Auto-Dismiss nach Abschluss/Abbruch
            .onChange(of: viewModel.sessionStatus) { _, newStatus in
                if newStatus == .completed || newStatus == .cancelled {
                    dismiss()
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
            
            gpsIndicator
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        // iOS 26: Glass Effect für Status Bar
        .glassEffect(.clear, in: .rect(cornerRadius: 0))
    }

    private var gpsIndicator: some View {
#if os(iOS)
        let status = gpsStatus
        return HStack(spacing: 6) {
            Image(systemName: status.icon)
                .font(.caption)
                .foregroundStyle(status.color)
            Text(status.text)
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(status.color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .glassEffect(.clear, in: .capsule)
        .glassEffectID("gps-indicator", in: glassNamespace)
#else
        EmptyView()
#endif
    }
    
    private var gpsStatus: (text: String, icon: String, color: Color) {
        guard viewModel.isLocationTrackingActive else {
            return ("GPS aus", "location.slash", .gray)
        }
        guard let accuracy = viewModel.locationAccuracy else {
            return ("GPS sucht", "location.slash", .orange)
        }
        switch accuracy {
        case ..<15:
            return ("GPS Stark", "location.fill", .green)
        case 15..<35:
            return ("GPS OK", "location", .yellow)
        default:
            return ("GPS Schwach", "location.slash", .orange)
        }
    }

    private var primaryMetricsContent: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Text("ZEIT")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Text(formatDuration(viewModel.liveMetrics?.currentDuration ?? 0))
                    .font(.system(size: 48, weight: .light, design: .monospaced))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
            .glassEffectID("main-timer", in: glassNamespace)
            
            HStack(spacing: 16) {
                MetricCard(
                    title: "DISTANZ",
                    value: formatDistance(viewModel.liveMetrics?.currentDistance ?? 0),
                    icon: "location.fill",
                    color: .blue,
                    id: "distance-primary",
                    namespace: glassNamespace
                )
                MetricCard(
                    title: "PACE",
                    value: formatPace(viewModel.liveMetrics?.currentPace),
                    icon: "speedometer",
                    color: .green,
                    id: "pace-primary",
                    namespace: glassNamespace
                )
            }
        }
    }
    
    private var secondaryMetricsContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Live-Daten")
                .font(.headline)
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    MetricCard(
                        title: "HERZFREQUENZ",
                        value: formatHeartRate(viewModel.liveMetrics?.liveHeartRate),
                        icon: "heart.fill",
                        color: .red,
                        id: "heartrate-card",
                        namespace: glassNamespace
                    )
                    MetricCard(
                        title: "KALORIEN",
                        value: formatCalories(viewModel.liveMetrics?.caloriesBurned),
                        icon: "flame.fill",
                        color: .orange,
                        id: "calories-card",
                        namespace: glassNamespace
                    )
                }
                HStack(spacing: 16) {
                    MetricCard(
                        title: "⌀ HERZFREQUENZ",
                        value: "—",
                        icon: "heart.circle.fill",
                        color: .pink,
                        id: "avg-heartrate-card",
                        namespace: glassNamespace
                    )
                    MetricCard(
                    title: "GESCHWINDIGKEIT",
                    value: formatSpeed(viewModel.liveMetrics?.currentPace),
                        icon: "gauge.with.dots.needle.67percent",
                        color: .cyan,
                        id: "speed-card",
                        namespace: glassNamespace
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var controlButtonsSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 16) {
                if viewModel.sessionStatus == .active {
                    ControlButton(
                        title: "Pause",
                        icon: "pause.fill",
                        color: .orange,
                        isLoading: viewModel.isLoading,
                        id: "pause-control",
                        namespace: glassNamespace
                    ) {
                        Task { await viewModel.pauseWorkout() }
                    }
                } else if viewModel.sessionStatus == .paused {
                    ControlButton(
                        title: "Fortsetzen",
                        icon: "play.fill",
                        color: .green,
                        isLoading: viewModel.isLoading,
                        id: "resume-control",
                        namespace: glassNamespace
                    ) {
                        Task { await viewModel.resumeWorkout() }
                    }
                }
                
                if viewModel.currentSession?.originDeviceEnum != .watch {
                    ControlButton(
                        title: "Stoppen",
                        icon: "stop.fill",
                        color: .red,
                        isLoading: viewModel.isLoading,
                        id: "stop-control",
                        namespace: glassNamespace
                    ) {
                        Task { await viewModel.requestStopWorkout() }
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var connectionStatusSection: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: connectionStatusSymbol)
                    .font(.title3)
                    .foregroundStyle(connectionStatusColor)
                    .symbolRenderingMode(.hierarchical)
                Text(connectionStatusTitle)
                    .font(.body)
                    .foregroundStyle(connectionStatusColor)
            }
            
            connectionStatusDetails
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID("connection-status", in: glassNamespace)
    }
    
    private var connectionStatusSymbol: String {
        if viewModel.isConnectedToOtherDevice { return "applewatch" }
        return "applewatch.slash"
    }
    
    private var connectionStatusTitle: String {
#if os(iOS)
        if viewModel.didFallbackToSignificantChanges {
            return "GPS im Fallback-Modus (gröbere Updates)"
        }
        if !viewModel.isWatchConnectivitySupported {
            return "Apple Watch wird auf diesem Gerät nicht unterstützt"
        }
        if !viewModel.isWatchPaired {
            return "Keine Apple Watch gekoppelt"
        }
        if !viewModel.isWatchAppInstalled {
            return "LiftVolt Watch-App nicht installiert"
        }
        if viewModel.isConnectedToOtherDevice {
            return "Mit Apple Watch verbunden"
        }
        return "Apple Watch nicht verbunden"
#else
        return ""
#endif
    }
    
    private var connectionStatusColor: Color {
        if viewModel.isConnectedToOtherDevice { return .green }
#if os(iOS)
        if viewModel.didFallbackToSignificantChanges { return .yellow }
        if !viewModel.isWatchConnectivitySupported { return .orange }
        if !viewModel.isWatchPaired { return .orange }
        if !viewModel.isWatchAppInstalled { return .orange }
#endif
        return .orange
    }
    
    private var connectionStatusDetails: some View {
        Group {
            if viewModel.isConnectedToOtherDevice {
                Text("Herzfrequenz, Kalorien und Kontrollbefehle werden in Echtzeit synchronisiert.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else {
#if os(iOS)
                if !viewModel.isWatchConnectivitySupported {
                    Text("Dieses iPhone unterstützt keine WatchConnectivity. Für Live-Herzfrequenz benötigst du eine gekoppelte Apple Watch.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else if !viewModel.isWatchPaired {
                    Text("Kopple eine Apple Watch, um Herzfrequenz und Steuerung direkt am Handgelenk zu nutzen.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else if !viewModel.isWatchAppInstalled {
                    Text("Installiere die LiftVolt Watch-App, um Herzfrequenz, Kalorien und Steuerung direkt auf der Uhr zu aktivieren.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else if viewModel.didFallbackToSignificantChanges {
                    Text("Aktuell sind nur gröbere Standort-Updates verfügbar. Bleib in Bewegung – GPS wechselt zurück, sobald präzise Daten vorliegen.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Das Workout läuft weiter. Daten werden synchronisiert, sobald die Verbindung wiederhergestellt ist.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
#else
                Text("Die Verbindung zur iPhone-App wird automatisch erneuert, sobald beide Geräte erreichbar sind.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
#endif
            }
        }
    }
    
    private var shouldShowConnectionStatus: Bool {
#if os(iOS)
        if viewModel.didFallbackToSignificantChanges { return true }
        if !viewModel.isWatchConnectivitySupported { return false }
        if viewModel.isConnectedToOtherDevice { return true }
        if viewModel.isWatchPaired || viewModel.isWatchAppInstalled { return true }
        return false
#else
        return false
#endif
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
        return String(format: "%.2f km", distance / 1000)
    }
    
    private func formatPace(_ pace: Double?) -> String {
        guard let pace = pace, pace > 0 else { return "--:-- min/km" }
        let pacePerKm = pace * 1000.0
        let minutes = Int(pacePerKm) / 60
        let seconds = Int(pacePerKm) % 60
        return String(format: "%d:%02d min/km", minutes, seconds)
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
        // pace ist s/m → Geschwindigkeit = 1/pace m/s → km/h
        let mPerSec = 1.0 / pace
        let kmPerHour = mPerSec * 3.6
        if kmPerHour < 0.1 { return "0.0 km/h" }
        return String(format: "%.1f km/h", kmPerHour)
    }
}

struct MetricCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let id: String
    let namespace: Namespace.ID
    
    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                    .symbolRenderingMode(.hierarchical)
                Text(title)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            Text(value)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .frame(maxWidth: .infinity)
        .frame(height: 128)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID(id, in: namespace)
    }
}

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
            Label(title, systemImage: isLoading ? "hourglass" : icon)
                .labelStyle(.titleAndIcon)
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .tint(color)
        .controlSize(.large)
        .disabled(isLoading)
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
    ActiveWorkoutView(viewModel: WorkoutSessionViewModel())
}