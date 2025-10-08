//
//  WorkoutSummaryView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

import SwiftUI
import Observation
import CoreData

/// iOS 26-konforme Workout-Zusammenfassung mit Liquid Glass Effects und modernen UI-Komponenten
struct WorkoutSummaryView: View {
    let session: WorkoutSession
    
    @State private var summary: WorkoutSummary?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var showError = false
    @Environment(\.dismiss) private var dismiss
    @Namespace private var glassNamespace
    
    private let summaryBuilder = WorkoutSummaryBuilder.shared
    private let cardColumns: [GridItem] = Array(repeating: GridItem(.flexible(), spacing: 16), count: 2)
    private let cardHeight: CGFloat = 124
    
    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    loadingView
                } else if let summary = summary {
                    summaryContent(summary)
                } else {
                    errorView
                }
            }
            .navigationTitle("Workout-Zusammenfassung")
            .navigationBarTitleDisplayMode(.inline)
            
            // iOS 26: Moderne Toolbar mit Glass-Effekten
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.green)
                    }
                    .buttonBorderShape(.circle)
                    .controlSize(.large)
                    .buttonStyle(.glass(.regular.tint(.clear)))
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Teilen", systemImage: "square.and.arrow.up") {
                        // TODO: Implementiere Sharing-Funktionalität
                    }
                    .buttonStyle(.glass(.clear))
                    .disabled(summary == nil)
                }
            }
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .task {
                await loadSummary()
            }
            .alert("Fehler", isPresented: $showError) {
                Button("OK", role: .cancel) {
                    errorMessage = nil
                }
            } message: {
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                }
            }
        }
    }
    
    // MARK: - iOS 26 View Components

    @ViewBuilder
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(.accentColor)
            
            Text("Zusammenfassung wird erstellt...")
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        // iOS 26: Glass Effect für Loading-State
        .glassEffect(.clear, in: .rect(cornerRadius: 16))
        .glassEffectID("loading-state", in: glassNamespace)
    }

    @ViewBuilder
    private var errorView: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 48))
                .foregroundStyle(.orange)
                .symbolRenderingMode(.hierarchical)
            
            Text("Zusammenfassung konnte nicht geladen werden")
                .font(.headline)
                .multilineTextAlignment(.center)
            
            if let errorMessage = errorMessage {
                Text(errorMessage)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    // iOS 26: Glass Effect für Error-Message
                    .glassEffect(.clear, in: .rect(cornerRadius: 12))
            }
            
            Button("Erneut versuchen") {
                Task {
                    await loadSummary()
                }
            }
            // iOS 26: Glass Button für Retry
            .buttonStyle(.glass(.regular.tint(.blue)))
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        // iOS 26: Glass Effect für Error-View
        .glassEffect(.clear, in: .rect(cornerRadius: 16))
        .glassEffectID("error-state", in: glassNamespace)
    }

    @ViewBuilder
    private func summaryContent(_ summary: WorkoutSummary) -> some View {
        ScrollView {
            // iOS 26: GlassEffectContainer für morphende UI-Elemente
            GlassEffectContainer(spacing: 24.0) {
                VStack(spacing: 24) {
                    // Header mit prominentem Glass Effect
                    headerSection(summary)
                    
                    // Hauptmetriken
                    primaryMetricsSection(summary)
                    
                    // Sekundäre Metriken
                    secondaryMetricsSection(summary)
                    
                    // Kilometersegmente
                    if !summary.segmentSummaries.isEmpty {
                        segmentsSummarySection(summary.segmentSummaries)
                    }
                    
                    // Workout-Details
                    workoutDetailsSection(summary)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
        }
    }

    @ViewBuilder
    private func headerSection(_ summary: WorkoutSummary) -> some View {
        VStack(spacing: 16) {
            // Success Icon mit Glass Effect
            VStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 36))
                    .foregroundStyle(.green)
                    .symbolRenderingMode(.hierarchical)
                    .background(.ultraThinMaterial, in: Circle())
                    // iOS 26: Glass Effect für Success-Icon
                    .glassEffect(.clear, in: .circle)
                
                Text("Workout abgeschlossen!")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.green)
            }
            .glassEffectID("success-header", in: glassNamespace)
            
            // Activity Info
            VStack(spacing: 12) {
                Image(systemName: iconName(for: summary.activityType))
                    .font(.system(size: 48, weight: .light))
                    .foregroundStyle(colorForActivity(summary.activityType))
                    .symbolRenderingMode(.hierarchical)
                
                Text(summary.activityType.displayName)
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(DateFormatter.completedWorkout.string(from: summary.endDate))
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                    // iOS 26: Glass Effect für Datum
                    .glassEffect(.clear, in: .rect(cornerRadius: 12))
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        // iOS 26: Interactive Glass Effect für Header
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
        .glassEffectID("summary-header", in: glassNamespace)
    }

    @ViewBuilder
    private func primaryMetricsSection(_ summary: WorkoutSummary) -> some View {
        VStack(spacing: 20) {
            Text("Übersicht")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVGrid(columns: cardColumns, spacing: 16) {
                // Gesamtdistanz
                MetricSummaryCard(
                    title: "DISTANZ",
                    value: formatDistance(summary.totalDistance),
                    icon: "location.fill",
                    color: .blue,
                    id: "distance-metric",
                    namespace: glassNamespace,
                    height: cardHeight
                )
                
                // Gesamtzeit
                MetricSummaryCard(
                    title: "ZEIT",
                    value: formatDuration(summary.totalDuration),
                    icon: "clock.fill",
                    color: .green,
                    id: "time-metric",
                    namespace: glassNamespace,
                    height: cardHeight
                )
                
                // Durchschnittspace
                MetricSummaryCard(
                    title: "PACE",
                    value: formatPace(summary.averagePace),
                    icon: "speedometer",
                    color: .orange,
                    id: "pace-metric",
                    namespace: glassNamespace,
                    height: cardHeight
                )
                
                // Durchschnittsherzfrequenz
                MetricSummaryCard(
                    title: "⌀ HERZFREQUENZ",
                    value: formatHeartRate(summary.averageHeartRate),
                    icon: "heart.fill",
                    color: .red,
                    id: "heartrate-metric",
                    namespace: glassNamespace,
                    height: cardHeight
                )
            }
        }
    }

    @ViewBuilder
    private func secondaryMetricsSection(_ summary: WorkoutSummary) -> some View {
        if let calories = summary.caloriesBurned {
            VStack(spacing: 16) {
                Text("Weitere Daten")
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                LazyVGrid(columns: cardColumns, spacing: 16) {
                    MetricSummaryCard(
                        title: "KALORIEN",
                        value: String(format: "%.0f kcal", calories),
                        icon: "flame.fill",
                        color: .orange,
                        id: "calories-metric",
                        namespace: glassNamespace,
                        height: cardHeight
                    )
                    
                    MetricSummaryCard(
                        title: "⌀ GESCHWINDIGKEIT",
                        value: formatSpeed(summary.averagePace),
                        icon: "gauge.with.dots.needle.67percent",
                        color: .purple,
                        id: "speed-metric",
                        namespace: glassNamespace,
                        height: cardHeight
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func segmentsSummarySection(_ segments: [SegmentSummary]) -> some View {
        VStack(spacing: 16) {
            Text("Kilometer-Segmente")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            LazyVStack(spacing: 12) {
                ForEach(segments.indices, id: \.self) { index in
                    let segment = segments[index]
                    SegmentRow(
                        segment: segment,
                        namespace: glassNamespace
                    )
                }
            }
        }
    }

    @ViewBuilder
    private func workoutDetailsSection(_ summary: WorkoutSummary) -> some View {
        VStack(spacing: 16) {
            Text("Details")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                DetailRow(
                    title: "Startzeitpunkt",
                    value: DateFormatter.workoutTime.string(from: summary.startDate)
                )
                
                DetailRow(
                    title: "Endzeitpunkt",
                    value: DateFormatter.workoutTime.string(from: summary.endDate)
                )
                
                if let healthKitId = summary.healthKitWorkoutId {
                    DetailRow(
                        title: "HealthKit-ID",
                        value: String(healthKitId.prefix(8)) + "..."
                    )
                }
                
                if !summary.segmentSummaries.isEmpty {
                    DetailRow(
                        title: "Anzahl Kilometer",
                        value: "\(summary.segmentSummaries.count)"
                    )
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            // iOS 26: Glass Effect für Details
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("workout-details", in: glassNamespace)
        }
    }
    
    // MARK: - Helper Methods
    
    private func loadSummary() async {
        isLoading = true
        errorMessage = nil
        
        do {
            summary = try await summaryBuilder.buildSummary(for: session)
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
        
        isLoading = false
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
    
    private func formatPace(_ pace: Double?) -> String {
        guard let pace = pace, pace > 0 else { return "—" }
        
        // Pace ist in Sekunden pro Meter, konvertiere zu Minuten:Sekunden pro Kilometer
        let pacePerKm = pace * 1000.0
        let minutes = Int(pacePerKm) / 60
        let seconds = Int(pacePerKm) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func formatHeartRate(_ heartRate: Double?) -> String {
        guard let heartRate = heartRate else { return "—" }
        return String(format: "%.0f BPM", heartRate)
    }
    
    private func formatSpeed(_ pace: Double?) -> String {
        guard let pace = pace, pace > 0 else { return "—" }
        
        // Pace ist in Sekunden pro Meter, konvertiere zu km/h
        let speedMeterPerSecond = 1.0 / pace
        let speedKmPerHour = speedMeterPerSecond * 3.6
        return String(format: "%.1f km/h", speedKmPerHour)
    }
}

// MARK: - iOS 26 Supporting Views

struct MetricSummaryCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let id: String
    let namespace: Namespace.ID
    let height: CGFloat
    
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
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Glass Effect für Metrik-Karten
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID(id, in: namespace)
        .frame(maxWidth: .infinity)
        .frame(height: height)
    }
}

struct SegmentRow: View {
    let segment: SegmentSummary
    let namespace: Namespace.ID
    
    var body: some View {
        HStack(spacing: 16) {
            // Kilometernummer mit Glass Effect
            VStack {
                Text("\(segment.segmentIndex)")
                    .font(.title3)
                    .fontWeight(.bold)
                    .foregroundStyle(.tint)
                Text("KM")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .frame(width: 50, height: 50)
            .background(.ultraThinMaterial, in: Circle())
            // iOS 26: Glass Effect für Segment-Nummer
            .glassEffect(.clear, in: .circle)
            
            // Segment-Metriken
            VStack(spacing: 4) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Zeit")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatDuration(segment.duration))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("❤️ Ø")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatHeartRate(segment.averageHeartRate))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                }
                
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Geschwindigkeit")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatSpeed(segment.averageSpeed))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Kalorien")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatCalories(segment.calories))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                }
                
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Kadenz")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatCadence(segment.cadence))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("Intensität")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatIntensityZone(segment.intensityZone))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                }
                
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pace-Variation")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Text(formatPaceVariation(segment.paceVariation))
                            .font(.body)
                            .fontWeight(.medium)
                            .monospacedDigit()
                    }
                    
                    Spacer()
                }
            }
            
            Spacer()
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        // iOS 26: Glass Effect für Segment-Row
        .glassEffect(.clear, in: .rect(cornerRadius: 12))
        .glassEffectID("segment-\(segment.segmentIndex)", in: namespace)
    }
    
    private func formatDistance(_ distance: Double) -> String {
        if distance < 1000 {
            return String(format: "%.0f m", distance)
        } else {
            return String(format: "%.2f km", distance / 1000)
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func formatPace(_ pace: Double) -> String {
        let minutes = Int(pace) / 60
        let seconds = Int(pace) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
    
    private func formatSpeed(_ speed: Double) -> String {
        guard speed > 0 else { return "—" }
        
        // Geschwindigkeit ist in m/s, konvertiere zu km/h
        let speedKmPerHour = speed * 3.6
        return String(format: "%.1f km/h", speedKmPerHour)
    }
    
    private func formatCalories(_ calories: Double?) -> String {
        guard let calories = calories, calories > 0 else { return "—" }
        return String(format: "%.0f kcal", calories)
    }
    
    private func formatCadence(_ cadence: Double?) -> String {
        guard let cadence = cadence, cadence > 0 else { return "—" }
        return String(format: "%.0f spm", cadence)
    }
    
    private func formatIntensityZone(_ zone: String?) -> String {
        guard let zone = zone else { return "—" }
        return zone
    }
    
    private func formatPaceVariation(_ variation: Double?) -> String {
        guard let variation = variation else { return "—" }
        
        if variation > 0 {
            return String(format: "+%.1f%%", variation)
        } else if variation < 0 {
            return String(format: "%.1f%%", variation)
        } else {
            return "0.0%"
        }
    }
    
    private func formatHeartRate(_ heartRate: Double?) -> String {
        guard let heartRate = heartRate else { return "—" }
        return String(format: "%.0f", heartRate)
    }
}

struct DetailRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.body)
                .foregroundStyle(.primary)
            
            Spacer()
            
            Text(value)
                .font(.body)
                .fontWeight(.medium)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }
}

// MARK: - Date Formatters

private extension DateFormatter {
    static let completedWorkout: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
    
    static let workoutTime: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .medium
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
}

#Preview {
    // Mock WorkoutSession für Preview
    let mockSession = WorkoutSession()
    mockSession.id = UUID()
    mockSession.activityType = WorkoutActivityType.running.rawValue
    mockSession.status = WorkoutStatus.completed.rawValue
    mockSession.startDate = Date().addingTimeInterval(-3600) // 1 Stunde zurück
    mockSession.endDate = Date()
    mockSession.totalDistance = 5000 // 5 km
    mockSession.totalDuration = 3600 // 1 Stunde
    mockSession.averagePace = 720 // 12 Minuten pro km in Sekunden
    mockSession.averageHeartRate = 145
    mockSession.caloriesBurned = 450
    
    return WorkoutSummaryView(session: mockSession)
}