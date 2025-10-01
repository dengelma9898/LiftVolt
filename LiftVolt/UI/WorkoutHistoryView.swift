//
//  WorkoutHistoryView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import SwiftUI
import CoreData
import Observation

/// Historienansicht für abgeschlossene Workout-Sessions aus Core Data
struct WorkoutHistoryView: View {
    @Environment(\.managedObjectContext) private var viewContext
    
    @FetchRequest(
        sortDescriptors: [NSSortDescriptor(keyPath: \WorkoutSession.endDate, ascending: false)],
        predicate: NSPredicate(format: "status == %@", WorkoutStatus.completed.rawValue),
        animation: .default
    ) private var completedWorkouts: FetchedResults<WorkoutSession>
    
    @State private var selectedWorkout: WorkoutSession?
    @State private var showingSummary = false
    @State private var searchText = ""
    @State private var selectedActivityFilter: WorkoutActivityType?
    @State private var showingFilterSheet = false
    
    var body: some View {
        NavigationStack {
            VStack {
                if filteredWorkouts.isEmpty {
                    emptyStateView
                } else {
                    workoutsList
                }
            }
            .navigationTitle("Workout-Historie")
            .searchable(text: $searchText, prompt: "Workouts durchsuchen...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: {
                        showingFilterSheet = true
                    }) {
                        Image(systemName: selectedActivityFilter != nil ? "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                    }
                }
            }
            .sheet(isPresented: $showingSummary) {
                if let selectedWorkout = selectedWorkout {
                    WorkoutSummaryView(session: selectedWorkout)
                }
            }
            .sheet(isPresented: $showingFilterSheet) {
                FilterSheet(selectedActivityFilter: $selectedActivityFilter)
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var filteredWorkouts: [WorkoutSession] {
        var workouts = Array(completedWorkouts)
        
        // Filter by activity type
        if let activityFilter = selectedActivityFilter {
            workouts = workouts.filter { $0.activityTypeEnum == activityFilter }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            workouts = workouts.filter { workout in
                let activityName = workout.activityTypeEnum.displayName.localizedCaseInsensitiveContains(searchText)
                let dateString = DateFormatter.shortDate.string(from: workout.endDate ?? Date())
                    .localizedCaseInsensitiveContains(searchText)
                return activityName || dateString
            }
        }
        
        return workouts
    }
    
    // MARK: - View Components
    
    @ViewBuilder
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 64))
                .foregroundStyle(.secondary)
            
            VStack(spacing: 8) {
                Text("Keine Workouts gefunden")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                if selectedActivityFilter != nil || !searchText.isEmpty {
                    Text("Versuche andere Suchkriterien oder entferne Filter")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Text("Starte dein erstes Workout, um es hier zu sehen")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            
            if selectedActivityFilter != nil {
                Button("Filter zurücksetzen") {
                    selectedActivityFilter = nil
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    @ViewBuilder
    private var workoutsList: some View {
        List {
            // Aktuelle Filter anzeigen
            if selectedActivityFilter != nil || !searchText.isEmpty {
                Section {
                    HStack {
                        Text("Aktive Filter:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                        
                        if let filter = selectedActivityFilter {
                            Button(action: {
                                selectedActivityFilter = nil
                            }) {
                                HStack(spacing: 4) {
                                    Text(filter.displayName)
                                    Image(systemName: "xmark.circle.fill")
                                }
                                .font(.caption)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.blue.opacity(0.2))
                                .foregroundStyle(.blue)
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }
            
            // Workouts gruppiert nach Datum
            ForEach(groupedWorkouts.keys.sorted(by: >), id: \.self) { dateSection in
                Section(header: Text(formatSectionDate(dateSection))) {
                    ForEach(groupedWorkouts[dateSection] ?? [], id: \.objectID) { workout in
                        WorkoutHistoryRow(workout: workout) {
                            selectedWorkout = workout
                            showingSummary = true
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
    }
    
    private var groupedWorkouts: [String: [WorkoutSession]] {
        Dictionary(grouping: filteredWorkouts) { workout in
            DateFormatter.dayGrouping.string(from: workout.endDate ?? Date())
        }
    }
    
    // MARK: - Helper Methods
    
    private func formatSectionDate(_ dateString: String) -> String {
        let dateFormatter = DateFormatter.dayGrouping
        guard let date = dateFormatter.date(from: dateString) else { return dateString }
        
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Heute"
        } else if calendar.isDateInYesterday(date) {
            return "Gestern"
        } else if calendar.dateInterval(of: .weekOfYear, for: Date())?.contains(date) == true {
            return DateFormatter.weekday.string(from: date)
        } else {
            return DateFormatter.sectionHeader.string(from: date)
        }
    }
}

// MARK: - Workout History Row

struct WorkoutHistoryRow: View {
    let workout: WorkoutSession
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 16) {
                // Activity Icon
                Image(systemName: iconName(for: workout.activityTypeEnum))
                    .font(.title2)
                    .foregroundStyle(colorForActivity(workout.activityTypeEnum))
                    .frame(width: 40, height: 40)
                    .background(colorForActivity(workout.activityTypeEnum).opacity(0.1))
                    .clipShape(Circle())
                
                // Workout Info
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(workout.activityTypeEnum.displayName)
                            .font(.headline)
                            .foregroundStyle(.primary)
                        
                        Spacer()
                        
                        Text(formatTime(workout.endDate))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack(spacing: 16) {
                        // Distanz
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill")
                                .font(.caption)
                                .foregroundStyle(.blue)
                            Text(formatDistance(workout.totalDistance))
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        
                        // Zeit
                        HStack(spacing: 4) {
                            Image(systemName: "clock.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                            Text(formatDuration(workout.totalDuration))
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                        
                        Spacer()
                        
                        // Herzfrequenz (falls verfügbar)
                        if workout.averageHeartRate > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "heart.fill")
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                Text("\(Int(workout.averageHeartRate))")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                        }
                    }
                    
                    // Pace
                    HStack(spacing: 4) {
                        Image(systemName: "speedometer")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text("Pace: \(workout.averagePaceFormatted) min/km")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 4)
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            if let url = makeShareURL(for: workout) {
                ShareLink(item: url) {
                    Label("Teilen", systemImage: "square.and.arrow.up")
                }
                .tint(.blue)
            }
        }
        .buttonStyle(.plain)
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
            return .blue
        case .cycling:
            return .green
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
        
        if hours > 0 {
            return String(format: "%dh %dm", hours, minutes)
        } else {
            return String(format: "%dm", minutes)
        }
    }
    
    private func formatTime(_ date: Date?) -> String {
        guard let date = date else { return "" }
        return DateFormatter.time.string(from: date)
    }

    private func makeShareURL(for workout: WorkoutSession) -> URL? {
        let activity = workout.activityTypeEnum.displayName
        let date = DateFormatter.sectionHeader.string(from: workout.endDate ?? Date())
        let distance = formatDistance(workout.totalDistance)
        let duration = formatDuration(workout.totalDuration)
        let avgHR = workout.averageHeartRate > 0 ? "\(Int(workout.averageHeartRate)) bpm" : "–"
        let pace = workout.averagePaceFormatted
        let lines = [
            "LiftVolt Workout",
            "Aktivität: \(activity)",
            "Datum: \(date)",
            "Distanz: \(distance)",
            "Dauer: \(duration)",
            "Durchschn. HF: \(avgHR)",
            "Pace: \(pace)"
        ]
        let content = lines.joined(separator: "\n")
        let filename = "LiftVolt-Workout-\(activity)-\(Int((workout.endDate ?? Date()).timeIntervalSince1970)).txt"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        do {
            try content.data(using: .utf8)?.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}

// MARK: - Filter Sheet

struct FilterSheet: View {
    @Binding var selectedActivityFilter: WorkoutActivityType?
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List {
                Section("Aktivitätstyp") {
                    // Alle anzeigen
                    Button(action: {
                        selectedActivityFilter = nil
                        dismiss()
                    }) {
                        HStack {
                            Image(systemName: "list.bullet")
                                .foregroundStyle(.gray)
                            Text("Alle Aktivitäten")
                                .foregroundStyle(.primary)
                            Spacer()
                            if selectedActivityFilter == nil {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                    
                    // Spezifische Aktivitäten
                    ForEach(WorkoutActivityType.allCases, id: \.self) { activityType in
                        Button(action: {
                            selectedActivityFilter = activityType
                            dismiss()
                        }) {
                            HStack {
                                Image(systemName: iconName(for: activityType))
                                    .foregroundStyle(colorForActivity(activityType))
                                Text(activityType.displayName)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if selectedActivityFilter == activityType {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.blue)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fertig") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium])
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
            return .blue
        case .cycling:
            return .green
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
}

// MARK: - Date Formatters

private extension DateFormatter {
    static let shortDate: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
    
    static let time: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .none
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
    
    static let dayGrouping: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
    
    static let weekday: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
    
    static let sectionHeader: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd. MMMM yyyy"
        formatter.locale = Locale(identifier: "de_DE")
        return formatter
    }()
}

#Preview {
    // Mock Core Data Context für Preview
    let context = PersistenceController.preview.container.viewContext
    
    // Erstelle Mock-Workouts für die Vorschau
    let mockWorkout1 = WorkoutSession(context: context)
    mockWorkout1.id = UUID()
    mockWorkout1.activityType = WorkoutActivityType.running.rawValue
    mockWorkout1.status = WorkoutStatus.completed.rawValue
    mockWorkout1.startDate = Date().addingTimeInterval(-86400) // Gestern
    mockWorkout1.endDate = Date().addingTimeInterval(-86400 + 3600) // 1 Stunde
    mockWorkout1.totalDistance = 5000 // 5 km
    mockWorkout1.totalDuration = 3600 // 1 Stunde
    mockWorkout1.averagePace = 720 // 12 min/km
    mockWorkout1.averageHeartRate = 145
    
    let mockWorkout2 = WorkoutSession(context: context)
    mockWorkout2.id = UUID()
    mockWorkout2.activityType = WorkoutActivityType.cycling.rawValue
    mockWorkout2.status = WorkoutStatus.completed.rawValue
    mockWorkout2.startDate = Date().addingTimeInterval(-172800) // 2 Tage zurück
    mockWorkout2.endDate = Date().addingTimeInterval(-172800 + 5400) // 1.5 Stunden
    mockWorkout2.totalDistance = 25000 // 25 km
    mockWorkout2.totalDuration = 5400 // 1.5 Stunden
    mockWorkout2.averagePace = 216 // 3.6 min/km
    mockWorkout2.averageHeartRate = 125
    
    return WorkoutHistoryView()
        .environment(\.managedObjectContext, context)
}
