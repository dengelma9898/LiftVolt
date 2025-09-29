//
//  ActivitySelectionView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for watchOS 26 Liquid Glass and Toolbar APIs.
//

import SwiftUI
import os.log
#if os(watchOS)
import WatchKit
#endif

/// watchOS 26-konforme Aktivitätsauswahl mit Liquid Glass und modernen Toolbar APIs
struct ActivitySelectionView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = WorkoutSessionViewModel()
    @State private var selectedActivity: WorkoutActivityType?
    @State private var showActiveWorkout = false
    @State private var currentWorkoutTask: Task<Void, Never>?
    @Namespace private var glassNamespace
    @Environment(\.deviceMetrics) private var metrics
    
    // Privacy-safe logging
    private let logger = Logger(subsystem: "com.liftvolt.app", category: "ActivitySelection")
    
    // watchOS 26: Erweiterte Aktivitäten inkl. Swimming
    private let activities: [WorkoutActivityType] = [.running, .cycling, .hiking, .walking, .strength, .yoga, .swimming]
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Scrollable List für bessere UX - responsive spacing
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: metrics.compactSpacing) {
                        ForEach(Array(activities.enumerated()), id: \.offset) { index, activity in
                            activityListItem(for: activity, index: index)
                        }
                    }
                    .padding(.horizontal, metrics.cardPadding)
                    .padding(.vertical, metrics.halfSpacing)
                }
                .disabled(viewModel.isLoading)
                
                // Loading Overlay - zentral positioniert
                if viewModel.isLoading {
                    loadingOverlay
                }
            }
            .navigationTitle("Workout")
            .navigationBarTitleDisplayMode(.inline)
            .fullScreenCover(isPresented: $showActiveWorkout) {
                if viewModel.isActive {
                    ActiveWorkoutView(viewModel: viewModel)
                }
            }
            .alert("Fehler", isPresented: .constant(viewModel.errorMessage != nil)) {
                Button("OK") {
                    // Error wird automatisch cleared im ViewModel
                }
            } message: {
                if let error = viewModel.errorMessage {
                    Text(error)
                }
            }
        }
    }

    // MARK: - watchOS 26 View Components

    @ViewBuilder
    private func activityListItem(for activity: WorkoutActivityType, index: Int) -> some View {
        Button(action: {
            // Direkter Start der Aktivität beim Tippen
            startWorkout(activity: activity)
        }) {
            HStack(spacing: metrics.defaultSpacing) {
                // Icon mit hierarchischem Rendering - responsive sizing
                Image(systemName: iconName(for: activity))
                    .font(.system(size: metrics.scaledFont(22)))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(colorForActivity(activity))
                    .frame(width: metrics.iconSize, height: metrics.iconSize)
                
                // Aktivitätsname - responsive font
                Text(activity.localizedDisplayName)
                    .font(.system(size: metrics.scaledFont(17), weight: .medium))
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8) // Scale down if needed
                
                // Pfeil-Icon für "Tippen zum Starten"
                Image(systemName: "chevron.right")
                    .font(.system(size: metrics.scaledFont(14)))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, metrics.cardPadding)
            .padding(.vertical, metrics.isSmallWatch ? 10 : 14)
        }
        .buttonStyle(.glass(.clear))
        .disabled(viewModel.isLoading)
        
        // watchOS 26: Subtiler Glass Effect für List Items
        .glassEffect(.clear, in: .rect(cornerRadius: metrics.isSmallWatch ? 10 : 12))
        .glassEffectID("activity-\(index)", in: glassNamespace)
    }

    @ViewBuilder
    private var loadingOverlay: some View {
        ZStack {
            // Semi-transparent background - this will capture taps
            Color.black.opacity(0.3)
                .ignoresSafeArea()
                .onTapGesture {
                    logger.info("🔴 User tapped loading overlay background to dismiss")
                    WKInterfaceDevice.current().play(.click)
                    cancelWorkoutStart()
                }
            
            // Loading card - center content that doesn't block taps outside
            VStack(spacing: 12) {
                ProgressView()
                    .scaleEffect(1.2)
                    .tint(.accentColor)
                
                Text("Workout wird gestartet...")
                    .font(.headline)
                    .fontWeight(.medium)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                
                Text("Tippen außerhalb zum Abbrechen")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                
                // Add simulator notice if needed
                #if targetEnvironment(simulator)
                Text("⚠️ HealthKit funktioniert nur auf echten Geräten")
                    .font(.caption2)
                    .foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
                #endif
            }
            .padding(20)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
            .glassEffect(.regular, in: .rect(cornerRadius: 16))
        }
    }

    // MARK: - Actions

    private func startWorkout(activity: WorkoutActivityType) {
        logger.info("🎯 User tapped activity: \(activity.displayName)")
        
        // Haptic Feedback für Workout-Start
        #if os(watchOS)
        WKInterfaceDevice.current().play(.success)
        #endif
        logger.info("📳 Haptic feedback played")
        
        currentWorkoutTask = Task {
            logger.info("⏳ Starting workout task...")
            await viewModel.startWorkout(activityType: activity.healthKitWorkoutType)
            logger.info("📊 Workout start completed - isActive: \(viewModel.isActive), hasError: \(viewModel.errorMessage != nil)")
            
            // Check if task was cancelled
            if Task.isCancelled {
                logger.info("🚫 Workout start was cancelled")
                return
            }
            
            // Navigate to ActiveWorkoutView if successful
            if viewModel.errorMessage == nil && viewModel.isActive {
                logger.info("✅ Workout started successfully, navigating to ActiveWorkoutView")
                await MainActor.run {
                    showActiveWorkout = true
                }
                logger.info("🔄 Navigation state updated")
            } else {
                logger.warning("⚠️ Workout start failed or not active - error: \(viewModel.errorMessage ?? "none"), isActive: \(viewModel.isActive)")
            }
            
            // Clear task reference
            currentWorkoutTask = nil
        }
    }
    
    private func cancelWorkoutStart() {
        logger.info("🚫 Cancelling workout start...")
        currentWorkoutTask?.cancel()
        currentWorkoutTask = nil
        
        // Reset ViewModel state (if possible)
        // Note: Can't directly set isLoading due to private(set)
        // The ViewModel should handle this when the task is cancelled
    }
    
    // MARK: - Helper Methods
    
    private func iconName(for activity: WorkoutActivityType) -> String {
        return activity.iconName
    }
    
    private func colorForActivity(_ activity: WorkoutActivityType) -> Color {
        switch activity {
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
}

// MARK: - Private Extensions

#Preview {
    ActivitySelectionView()
}