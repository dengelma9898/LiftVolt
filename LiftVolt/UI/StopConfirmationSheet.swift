//
//  StopConfirmationSheet.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

import SwiftUI

/// iOS 26-konforme Bestätigungs-Sheet mit Liquid Glass Effects und modernen UI-Komponenten
struct StopConfirmationSheet: View {
    let viewModel: WorkoutSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @Namespace private var glassNamespace
    
    var body: some View {
        NavigationStack {
            // iOS 26: GlassEffectContainer für morphende UI-Elemente
            GlassEffectContainer(spacing: 24.0) {
                VStack(spacing: 24) {
                    // Header Icon mit Glass Effect
                    headerSection
                    
                    // Current Workout Info
                    if let session = viewModel.currentSession {
                        workoutInfoSection(session)
                    }
                    
                    // Device Control Logic
                    deviceControlSection
                    
                    // Action Buttons mit Glass Styles
                    actionButtonsSection
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .navigationTitle("Workout beenden")
            .navigationBarTitleDisplayMode(.inline)
            
            // iOS 26: Moderne Toolbar mit Glass-Effekten
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Abbrechen") {
                        viewModel.cancelStopWorkout()
                        dismiss()
                    }
                    .buttonStyle(.glass(.clear))
                }
            }
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
        }
        .interactiveDismissDisabled(viewModel.isLoading)
    }
    
    // MARK: - iOS 26 View Components

    @ViewBuilder
    private var headerSection: some View {
        VStack(spacing: 12) {
            Image(systemName: "stop.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.red)
                .symbolRenderingMode(.hierarchical)
                .background(.ultraThinMaterial, in: Circle())
                // iOS 26: Prominenter Glass Effect für Stop-Icon
                .glassEffect(.regular, in: .circle)
                .glassEffectID("stop-icon", in: glassNamespace)
            
            Text("Workout beenden?")
                .font(.title2)
                .fontWeight(.semibold)
        }
    }

    @ViewBuilder
    private func workoutInfoSection(_ session: WorkoutSession) -> some View {
        VStack(spacing: 12) {
            // Activity Type mit Glass Effect
            HStack {
                Image(systemName: iconName(for: session.activityTypeEnum))
                    .font(.title3)
                    .foregroundStyle(colorForActivity(session.activityTypeEnum))
                    .symbolRenderingMode(.hierarchical)
                    .frame(width: 40, height: 40)
                    .background(.ultraThinMaterial, in: Circle())
                    // iOS 26: Glass Effect für Activity-Icon
                    .glassEffect(.clear, in: .circle)
                
                Text(session.activityTypeEnum.localizedDisplayName())
                    .font(.headline)
                
                Spacer()
            }
            
            // Current Metrics mit Glass Effects
            if let metrics = viewModel.liveMetrics {
                VStack(spacing: 12) {
                    HStack(spacing: 16) {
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
                    }
                    
                    if let heartRate = metrics.liveHeartRate {
                        HStack {
                            metricCard(
                                title: "Herzfrequenz",
                                value: "\(Int(heartRate)) BPM",
                                id: "heartrate-metric"
                            )
                            
                            Spacer()
                        }
                    }
                }
            }
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Interactive Glass Effect für Workout-Info
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 12))
        .glassEffectID("workout-info", in: glassNamespace)
    }

    @ViewBuilder
    private func metricCard(title: String, value: String, id: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.body)
                .fontWeight(.medium)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
        // iOS 26: Glass Effect für Metrik-Karten
        .glassEffect(.clear, in: .rect(cornerRadius: 8))
        .glassEffectID(id, in: glassNamespace)
    }

    @ViewBuilder
    private var deviceControlSection: some View {
        VStack(spacing: 16) {
            if shouldShowDeviceRestriction {
                // Device Restriction Message mit Glass Effect
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "applewatch")
                            .font(.title3)
                            .foregroundStyle(.orange)
                            .symbolRenderingMode(.hierarchical)
                        
                        Text("Auf Apple Watch beenden")
                            .font(.headline)
                            .foregroundStyle(.orange)
                        
                        Spacer()
                    }
                    
                    Text("Dieses Workout wurde auf der Apple Watch gestartet und muss dort beendet werden. Bitte verwende die Stopp-Funktion auf deiner Watch.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .padding()
                .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                // iOS 26: Glass Effect für Warning
                .glassEffect(.clear, in: .rect(cornerRadius: 12))
                .glassEffectID("device-restriction", in: glassNamespace)
            } else {
                // Normal Stop Confirmation mit Glass Effect
                VStack(spacing: 12) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.green)
                            .symbolRenderingMode(.hierarchical)
                        
                        Text("Bereit zum Beenden")
                            .font(.headline)
                            .foregroundStyle(.green)
                        
                        Spacer()
                    }
                    
                    Text("Das Workout wird beendet und die Daten werden in HealthKit und deiner Workout-Historie gespeichert.")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                .padding()
                .background(.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
                // iOS 26: Glass Effect für Confirmation
                .glassEffect(.clear, in: .rect(cornerRadius: 12))
                .glassEffectID("stop-confirmation", in: glassNamespace)
            }
            
            // Connection Status mit Glass Effect
            connectionStatusCard
        }
    }

    @ViewBuilder
    private var connectionStatusCard: some View {
        HStack {
            Image(systemName: viewModel.isConnected ? "wifi" : "wifi.slash")
                .font(.title3)
                .foregroundStyle(viewModel.isConnected ? .green : .orange)
                .symbolRenderingMode(.hierarchical)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(viewModel.isConnected ? "Mit Apple Watch verbunden" : "Verbindung getrennt")
                    .font(.body)
                    .fontWeight(.medium)
                
                Text(viewModel.isConnected ? 
                     "Synchronisation aktiv" : 
                     "Daten werden nachträglich synchronisiert")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Glass Effect für Connection Status
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID("connection-status", in: glassNamespace)
    }

    @ViewBuilder
    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            if shouldShowDeviceRestriction {
                // Disabled Stop Button mit Glass Effect
                Button(action: {}) {
                    HStack {
                        Image(systemName: "applewatch")
                            .symbolRenderingMode(.hierarchical)
                        Text("Auf Apple Watch beenden")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .foregroundStyle(.orange)
                }
                // iOS 26: Disabled Glass Button
                .buttonStyle(.glass(.regular.tint(.orange)))
                .disabled(true)
                .glassEffectID("disabled-stop-btn", in: glassNamespace)
                
                Text("Verwende die Digital Crown oder den Stopp-Button auf deiner Apple Watch")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                    // iOS 26: Glass Effect für Helper Text
                    .glassEffect(.clear, in: .rect(cornerRadius: 8))
                    .glassEffectID("helper-text", in: glassNamespace)
            } else {
                // Confirm Stop Button mit Glass Effect
                Button(action: {
                    Task {
                        await viewModel.confirmStopWorkout()
                        if viewModel.errorMessage == nil {
                            dismiss()
                        }
                    }
                }) {
                    HStack {
                        if viewModel.isLoading {
                            ProgressView()
                                .scaleEffect(0.8)
                                .tint(.white)
                        } else {
                            Image(systemName: "stop.fill")
                                .symbolRenderingMode(.hierarchical)
                        }
                        Text("Workout beenden")
                    }
                    .frame(maxWidth: .infinity)
                    .frame(height: 56)
                    .foregroundStyle(.white)
                }
                // iOS 26: Destructive Glass Button für Stop
                .buttonStyle(.glass(.regular.tint(.red)))
                .disabled(viewModel.isLoading)
                // iOS 26: Interactive Glass Effect für kritische Aktion
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
                .glassEffectID("confirm-stop-btn", in: glassNamespace)
            }
            
            // Cancel Button mit Glass Effect
            Button(action: {
                viewModel.cancelStopWorkout()
                dismiss()
            }) {
                Text("Abbrechen")
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .foregroundStyle(.primary)
            }
            // iOS 26: Secondary Glass Button für Cancel
            .buttonStyle(.glass(.clear))
            .disabled(viewModel.isLoading)
            .glassEffectID("cancel-btn", in: glassNamespace)
        }
    }
    
    // MARK: - Helper Properties & Methods
    
    /// Bestimmt ob das Workout nur auf der Watch beendet werden darf
    private var shouldShowDeviceRestriction: Bool {
        guard let session = viewModel.currentSession else { return false }
        
        // Wenn Workout auf Watch gestartet wurde, muss es dort beendet werden
        return session.safeOriginDeviceEnum == .watch
    }
    
    private func iconName(for activityType: WorkoutActivityType) -> String {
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
    
    private func colorForActivity(_ activityType: WorkoutActivityType) -> Color {
        switch activityType {
        case .running:
            return .green
        case .cycling:
            return .blue
        case .hiking:
            return .orange
        case .walking:
            return .mint
        case .strength:
            return .red
        case .yoga:
            return .purple
        case .swimming:
            return .cyan
        }
    }
    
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
}

// MARK: - Private Extensions

private extension WorkoutActivityType {
    func localizedDisplayName() -> String {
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

private extension WorkoutSession {
    var safeOriginDeviceEnum: DeviceType {
        DeviceType(rawValue: originDevice ?? "phone") ?? .phone
    }
}

#Preview {
    StopConfirmationSheet(viewModel: WorkoutSessionViewModel())
}