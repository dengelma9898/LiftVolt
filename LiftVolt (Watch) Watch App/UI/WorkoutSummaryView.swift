//
//  WorkoutSummaryView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for watchOS 26 Liquid Glass and Toolbar APIs.
//

import SwiftUI

// Simplified data structure for Watch app
struct WatchWorkoutSummary {
    let activityType: String
    let duration: TimeInterval
    let distance: Double
    let averageHeartRate: Double?
    let completedAt: Date
}

/// watchOS 26-konforme Zusammenfassungsansicht mit Liquid Glass und modernen Toolbar APIs
struct WorkoutSummaryView: View {
    let summary: WatchWorkoutSummary
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0.0
    @Namespace private var glassNamespace

    var body: some View {
        NavigationStack {
            // watchOS 26: GlassEffectContainer für morphende Zusammenfassung
            GlassEffectContainer(spacing: 20.0) {
                VStack(spacing: 0) {
                    // Erfolgs-Header
                    successHeader
                    
                    // Tabbed Daten-Ansicht mit Digital Crown
                    summaryTabView
                }
                .padding(.horizontal, 4)
            }
            .navigationTitle("Geschafft!")
            .navigationBarTitleDisplayMode(.inline)
            
            // watchOS 26: Moderne Toolbar mit Glass-Effekten
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") {
                        dismiss()
                    }
                    .buttonStyle(.glass(.regular.tint(.green)))
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Teilen", systemImage: "square.and.arrow.up") {
                        // Future: Share-Funktionalität
                    }
                    .buttonStyle(.glass(.clear))
                }
            }
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbarBackgroundVisibility(.visible, for: .navigationBar)
        }
        .onAppear {
            // watchOS HIG: Erfolgs-Haptic bei Workout-Abschluss
            WKInterfaceDevice.current().play(.success)
        }
    }

    // MARK: - watchOS 26 View Components

    @ViewBuilder
    private var successHeader: some View {
        VStack(spacing: 12) {
            // Erfolgs-Icon mit Glass Effect
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(.green)
                .symbolRenderingMode(.hierarchical)
                .symbolEffect(.bounce, value: true)
                .glassEffect(.regular.interactive(), in: .circle)
                .glassEffectID("success-icon", in: glassNamespace)
            
            VStack(spacing: 4) {
                Text("Workout abgeschlossen!")
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)
                
                Text(summary.activityType)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 16)
    }

    @ViewBuilder
    private var summaryTabView: some View {
        TabView(selection: $selectedTab) {
            // Haupt-Metriken
            primaryMetricsTab
                .tag(0.0)
            
            // Detail-Metriken
            detailMetricsTab
                .tag(1.0)
            
            // Zeitstempel-Info
            timestampTab
                .tag(2.0)
        }
        .tabViewStyle(.page)
        .frame(height: 140)
        .indexViewStyle(PageIndexViewStyle(backgroundDisplayMode: .automatic))
        
        // watchOS 26: Digital Crown für Tab-Navigation
        .digitalCrownRotation($selectedTab, from: 0.0, through: 2.0, by: 1.0, sensitivity: .medium, isContinuous: false)
        .animation(.easeInOut(duration: 0.3), value: selectedTab)
    }

    @ViewBuilder
    private var primaryMetricsTab: some View {
        VStack(spacing: 12) {
            Text("ÜBERSICHT")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            
            VStack(spacing: 10) {
                // Zeit und Distanz
                HStack(spacing: 10) {
                    metricCard(
                        title: "ZEIT",
                        value: formatDuration(summary.duration),
                        icon: "clock.fill",
                        color: .green,
                        id: "time-summary"
                    )

                    metricCard(
                        title: "DISTANZ",
                        value: formatDistance(summary.distance),
                        icon: "location.fill",
                        color: .blue,
                        id: "distance-summary"
                    )
                }

                // Herzfrequenz (falls verfügbar)
                if let heartRate = summary.averageHeartRate {
                    metricCard(
                        title: "Ø PULS",
                        value: String(format: "%.0f BPM", heartRate),
                        icon: "heart.fill",
                        color: .red,
                        id: "heartrate-summary",
                        fullWidth: true
                    )
                }
            }
        }
    }

    @ViewBuilder
    private var detailMetricsTab: some View {
        VStack(spacing: 12) {
            Text("DETAILS")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                detailRow(title: "Aktivität", value: summary.activityType)
                detailRow(title: "Dauer netto", value: formatDuration(summary.duration))
                detailRow(title: "Distanz total", value: formatDistance(summary.distance))
                
                if summary.duration > 0 {
                    let avgSpeed = (summary.distance / 1000) / (summary.duration / 3600)
                    detailRow(title: "Ø Geschwindigkeit", value: String(format: "%.1f km/h", avgSpeed))
                }
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            // watchOS 26: Glass Effect für Detail-Karte
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("details", in: glassNamespace)
        }
    }

    @ViewBuilder
    private var timestampTab: some View {
        VStack(spacing: 12) {
            Text("ZEITSTEMPEL")
                .font(.caption2)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)

            VStack(spacing: 8) {
                detailRow(
                    title: "Beendet um",
                    value: DateFormatter.watchWorkoutTime.string(from: summary.completedAt)
                )
                
                detailRow(
                    title: "Datum",
                    value: DateFormatter.watchWorkoutDate.string(from: summary.completedAt)
                )
                
                Text("Daten wurden erfolgreich in HealthKit gespeichert.")
                    .font(.caption2)
                    .foregroundStyle(.green)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(12)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            // watchOS 26: Glass Effect für Zeitstempel-Karte
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("timestamp", in: glassNamespace)
        }
    }

    @ViewBuilder
    private func metricCard(title: String, value: String, icon: String, color: Color, id: String, fullWidth: Bool = false) -> some View {
        VStack(spacing: 6) {
            HStack {
                Image(systemName: icon)
                    .font(.caption2)
                    .foregroundStyle(color)

                Text(title)
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)

                Spacer()
            }

            Text(value)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.primary)
                .monospacedDigit()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(8)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        // watchOS 26: Glass Effect für Metrik-Karten
        .glassEffect(.clear, in: .rect(cornerRadius: 10))
        .glassEffectID(id, in: glassNamespace)
        .frame(maxWidth: fullWidth ? .infinity : nil)
    }

    @ViewBuilder
    private func detailRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundStyle(.primary)

            Spacer()

            Text(value)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    // MARK: - Helper Methods

    private func formatDistance(_ distance: Double) -> String {
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.2f km", distance / 1000)
        }
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let hours = Int(duration) / 3600
        let minutes = Int(duration) % 3600 / 60
        let seconds = Int(duration) % 60

        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%d:%02d", minutes, seconds)
        }
    }
}

// MARK: - Date Formatters

private extension DateFormatter {
    static let watchWorkoutTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
    
    static let watchWorkoutDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
}

#Preview {
    let mockSummary = WatchWorkoutSummary(
        activityType: "Laufen",
        duration: 3600,
        distance: 5000,
        averageHeartRate: 145,
        completedAt: Date()
    )

    WorkoutSummaryView(summary: mockSummary)
}