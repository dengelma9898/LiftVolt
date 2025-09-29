//
//  ActivitySelectionView.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for iOS 26 Liquid Glass Effects.
//

import SwiftUI

/// iOS 26-konforme Aktivitätswahl mit Liquid Glass Effects und modernen UI-Komponenten
struct ActivitySelectionView: View {
    let viewModel: WorkoutSessionViewModel
    @Environment(\.dismiss) private var dismiss
    @Namespace private var glassNamespace
    
    private let activities: [WorkoutActivityType] = [.running, .cycling, .hiking]
    
    var body: some View {
        NavigationStack {
            // iOS 26: GlassEffectContainer für morphende Activity-Cards
            GlassEffectContainer(spacing: 24.0) {
                VStack(spacing: 24) {
                    // Header mit Glass Effect
                    headerSection
                    
                    // Activity Selection Grid mit Glass Effects
                    activitySelectionGrid
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
            }
            .navigationTitle("Aktivität wählen")
            .navigationBarTitleDisplayMode(.inline)
            
            // iOS 26: Moderne Toolbar mit Glass-Effekten
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Abbrechen") {
                        dismiss()
                    }
                    .buttonStyle(.glass(.clear))
                }
                
                ToolbarItem(placement: .topBarLeading) {
                    Button("Favoriten", systemImage: "heart.fill") {
                        // Future: Favoriten anzeigen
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
            Image(systemName: "figure.mixed.cardio")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(.tint)
                .symbolRenderingMode(.hierarchical)
                // iOS 26: Glass Effect für Header-Icon
                .glassEffect(.clear, in: .circle)
                .glassEffectID("header-icon", in: glassNamespace)
            
            Text("Welche Aktivität möchtest du starten?")
                .font(.title3)
                .fontWeight(.medium)
                .multilineTextAlignment(.center)
            
            Text("Dein Workout wird automatisch auf deiner Apple Watch gestartet.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                // iOS 26: Glass Effect für Info-Text
                .glassEffect(.clear, in: .rect(cornerRadius: 12))
                .glassEffectID("info-text", in: glassNamespace)
        }
    }

    @ViewBuilder
    private var activitySelectionGrid: some View {
        LazyVGrid(columns: [
            GridItem(.flexible()),
            GridItem(.flexible())
        ], spacing: 16) {
            ForEach(activities, id: \.self) { activity in
                ActivitySelectionCard(
                    activity: activity,
                    isLoading: viewModel.isLoading,
                    namespace: glassNamespace,
                    action: {
                        startWorkout(activity)
                    }
                )
            }
        }
    }
    
    // MARK: - Actions
    
    private func startWorkout(_ activityType: WorkoutActivityType) {
        Task {
            await viewModel.startWorkout(activityType: activityType)
            
            // Dismiss nur wenn erfolgreich (kein Error)
            if viewModel.errorMessage == nil {
                dismiss()
            }
        }
    }
}

// MARK: - iOS 26 Activity Selection Card

struct ActivitySelectionCard: View {
    let activity: WorkoutActivityType
    let isLoading: Bool
    let namespace: Namespace.ID
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 16) {
                // Activity Icon mit Glass Effect
                VStack(spacing: 8) {
                    Image(systemName: iconName(for: activity))
                        .font(.system(size: 40, weight: .light))
                        .foregroundStyle(colorForActivity(activity))
                        .symbolRenderingMode(.hierarchical)
                        .frame(width: 60, height: 60)
                        .background(.ultraThinMaterial, in: Circle())
                        // iOS 26: Glass Effect für Activity-Icon
                        .glassEffect(.clear, in: .circle)
                    
                    // Activity Name
                    Text(activity.localizedDisplayName)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)
                }
                
                // Metrics Preview mit Glass Effect
                VStack(spacing: 4) {
                    Text(metricsText(for: activity))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                // iOS 26: Glass Effect für Metriken-Preview
                .glassEffect(.clear, in: .rect(cornerRadius: 8))
            }
            .frame(maxWidth: .infinity)
            .frame(height: 160)
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        }
        // iOS 26: Glass Button Style für Activity-Auswahl
        .buttonStyle(.glass(.regular.tint(colorForActivity(activity)).interactive()))
        .disabled(isLoading)
        
        // iOS 26: Interactive Glass Effect für Cards
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 16))
        .glassEffectID("activity-\(activity.rawValue)", in: namespace)
        
        // Loading Overlay
        .overlay {
            if isLoading {
                VStack(spacing: 8) {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.white)
                    
                    Text("Startet...")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .fontWeight(.medium)
                }
                .padding()
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
                // iOS 26: Glass Effect für Loading-Overlay
                .glassEffect(.regular, in: .rect(cornerRadius: 16))
                .glassEffectID("loading-overlay", in: namespace)
            }
        }
    }
    
    // MARK: - Helper Methods
    
    private func iconName(for activity: WorkoutActivityType) -> String {
        switch activity {
        case .running:
            return "figure.run"
        case .cycling:
            return "figure.outdoor.cycle"
        case .hiking:
            return "figure.hiking"
        }
    }
    
    private func colorForActivity(_ activity: WorkoutActivityType) -> Color {
        switch activity {
        case .running:
            return .green
        case .cycling:
            return .blue
        case .hiking:
            return .orange
        }
    }
    
    private func metricsText(for activity: WorkoutActivityType) -> String {
        switch activity {
        case .running:
            return "Zeit, Distanz, Pace\nHerzfrequenz, Kalorien"
        case .cycling:
            return "Zeit, Distanz, Tempo\nHerzfrequenz, Kalorien"
        case .hiking:
            return "Zeit, Distanz, Höhe\nHerzfrequenz, Kalorien"
        }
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
        }
    }
}

#Preview {
    ActivitySelectionView(viewModel: WorkoutSessionViewModel())
}