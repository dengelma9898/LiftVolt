//
//  ActiveWorkoutView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for watchOS 26 Liquid Glass and Toolbar APIs.
//

import SwiftUI
import Combine
import WatchKit

/// watchOS 26-konforme aktive Workout-Ansicht mit Liquid Glass und modernen Toolbar APIs
struct ActiveWorkoutView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var viewModel: WorkoutSessionViewModel
    
    // Initializer für übergebenes ViewModel
    init(viewModel: WorkoutSessionViewModel) {
        self._viewModel = State(initialValue: viewModel)
    }
    
    // Fallback für Previews/Tests
    init() {
        self._viewModel = State(initialValue: WorkoutSessionViewModel())
    }
    @State private var currentTime = Date()
    @State private var selectedTab = 0.0
    @State private var showStopConfirmation = false
    @State private var isRunning = true
    @Namespace private var glassNamespace
    
    // Timer for current time updates (for status display)
    @State private var timeUpdateTimer: Timer?
    
    // MARK: - Responsive Design Properties
    @Environment(\.deviceMetrics) private var deviceMetrics
    
    // watchOS 26: Timer für Live-Updates (not needed as ViewModel handles this now)
    // private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        // watchOS 26: Two-page TabView for Metrics and Controls
        TabView(selection: $selectedTab) {
            // Page 1: Metrics View
            metricsPageView
                .tag(0.0)
            
            // Page 2: Controls View
            controlsPageView
                .tag(1.0)
        }
        .tabViewStyle(.page)
        .navigationBarHidden(true)
        
        // Sheet für Stop Confirmation statt Navigation
        .sheet(isPresented: $showStopConfirmation) {
            StopConfirmationView(viewModel: viewModel) { success in
                if success {
                    // Nach erfolgreichem Workout-Stop, zurück zur Home-View
                    dismiss()
                }
            }
        }
        
        // watchOS 26: Digital Crown für Page-Navigation
        .digitalCrownRotation($selectedTab, from: 0.0, through: 1.0, by: 1.0, sensitivity: .medium, isContinuous: false)
        .animation(.easeInOut(duration: 0.3), value: selectedTab)
        .onAppear {
            // watchOS HIG: Haptic Feedback bei View-Erscheinen
            WKInterfaceDevice.current().play(.start)
            
            // Start timer for current time updates
            timeUpdateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
                currentTime = Date()
            }
        }
        .onDisappear {
            // Stop timer when view disappears
            timeUpdateTimer?.invalidate()
            timeUpdateTimer = nil
        }
    }

    // MARK: - watchOS 26 View Components

    @ViewBuilder
    private var metricsPageView: some View {
        GlassEffectContainer(spacing: deviceMetrics.isSmallWatch ? 8.0 : 12.0) {
            VStack(spacing: deviceMetrics.defaultSpacing) {
                // Compact Status Header
                statusHeader
                
                // 2x2 Grid for Metrics
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: deviceMetrics.compactSpacing),
                    GridItem(.flexible(), spacing: deviceMetrics.compactSpacing)
                ], spacing: deviceMetrics.compactSpacing) {
                    
                    // Time Metric
                    metricCard(
                        title: "ZEIT",
                        value: formatDuration(viewModel.elapsedTime),
                        icon: "timer",
                        color: .blue,
                        id: "time-metric"
                    )
                    
                    // Heart Rate Metric
                    metricCard(
                        title: "BPM",
                        value: String(format: "%.0f", viewModel.heartRate),
                        icon: "heart.fill",
                        color: .red,
                        id: "heartrate-metric"
                    )
                    
                    // Distance Metric
                    metricCard(
                        title: "DISTANZ",
                        value: formatDistance(viewModel.distance),
                        icon: "location.fill",
                        color: .green,
                        id: "distance-metric"
                    )
                    
                    // Pace Metric
                    metricCard(
                        title: "TEMPO",
                        value: formatPace(),
                        icon: "speedometer",
                        color: .orange,
                        id: "pace-metric"
                    )
                }
                .padding(.horizontal, deviceMetrics.cardPadding)
            }
            .padding(.vertical, deviceMetrics.halfSpacing)
        }
    }
    
    @ViewBuilder
    private var controlsPageView: some View {
        GlassEffectContainer(spacing: deviceMetrics.isSmallWatch ? 8.0 : 12.0) {
            VStack(spacing: deviceMetrics.doubleSpacing) {
                // Workout Status with large indicator
                VStack(spacing: deviceMetrics.defaultSpacing) {
                    Circle()
                        .fill(isRunning ? .green : .orange)
                        .frame(width: deviceMetrics.isSmallWatch ? 16 : 20, 
                               height: deviceMetrics.isSmallWatch ? 16 : 20)
                        .symbolEffect(.pulse, isActive: isRunning)
                    
                    Text(isRunning ? "Workout läuft" : "Workout pausiert")
                        .font(.system(size: deviceMetrics.scaledFont(18), weight: .semibold))
                        .foregroundStyle(isRunning ? .green : .orange)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, deviceMetrics.doubleSpacing)
                
                Spacer()
                
                // Large Control Buttons
                VStack(spacing: deviceMetrics.defaultSpacing) {
                    // Pause/Resume Button
                    Button(action: toggleWorkout) {
                        HStack(spacing: deviceMetrics.halfSpacing) {
                            Image(systemName: isRunning ? "pause.fill" : "play.fill")
                                .font(.system(size: deviceMetrics.scaledFont(24), weight: .medium))
                            
                            Text(isRunning ? "Pausieren" : "Fortsetzen")
                                .font(.system(size: deviceMetrics.scaledFont(18), weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: deviceMetrics.isSmallWatch ? 44 : 50)
                    }
                    .buttonStyle(.glass(.regular.tint(isRunning ? .orange : .green)))
                    .disabled(viewModel.isLoading)
                    
                    // Stop Button
                    Button(action: {
                        showStopConfirmation = true
                    }) {
                        HStack(spacing: deviceMetrics.halfSpacing) {
                            Image(systemName: "stop.fill")
                                .font(.system(size: deviceMetrics.scaledFont(24), weight: .medium))
                            
                            Text("Beenden")
                                .font(.system(size: deviceMetrics.scaledFont(18), weight: .semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: deviceMetrics.isSmallWatch ? 44 : 50)
                    }
                    .buttonStyle(.glass(.regular.tint(.red)))
                    .disabled(viewModel.isLoading)
                }
                .padding(.horizontal, deviceMetrics.cardPadding)
                .padding(.bottom, deviceMetrics.doubleSpacing)
            }
        }
    }

    @ViewBuilder
    private var statusHeader: some View {
        HStack {
            // Workout Status Indicator
            Circle()
                .fill(isRunning ? .green : .orange)
                .frame(width: deviceMetrics.isSmallWatch ? 6 : 8, height: deviceMetrics.isSmallWatch ? 6 : 8)
                .symbolEffect(.pulse, isActive: isRunning)
            
            Text(isRunning ? "Aktiv" : "Pausiert")
                .font(.system(size: deviceMetrics.scaledFont(12), weight: .semibold))
                .foregroundStyle(isRunning ? .green : .orange)
            
            Spacer()
            
            // Current Time
            Text(currentTime, style: .time)
                .font(.system(size: deviceMetrics.scaledFont(12)))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, deviceMetrics.cardPadding)
        .padding(.vertical, deviceMetrics.compactSpacing)
    }


    @ViewBuilder
    private func metricCard(title: String, value: String, icon: String, color: Color, id: String) -> some View {
        VStack(spacing: deviceMetrics.compactSpacing) {
            // Icon and Title Row
            HStack {
                Image(systemName: icon)
                    .font(.system(size: deviceMetrics.scaledFont(14)))
                    .foregroundStyle(color)
                
                Text(title)
                    .font(.system(size: deviceMetrics.scaledFont(11), weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                
                Spacer()
            }
            
            // Value
            Text(value)
                .font(.system(size: deviceMetrics.scaledFont(18), weight: .bold, design: .monospaced))
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(deviceMetrics.cardPadding)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: deviceMetrics.isSmallWatch ? 10 : 12))
        // watchOS 26: Glass Effect für Metrik-Karten
        .glassEffect(.clear, in: .rect(cornerRadius: deviceMetrics.isSmallWatch ? 10 : 12))
        .glassEffectID(id, in: glassNamespace)
    }

    // MARK: - Actions & Helpers

    private func toggleWorkout() {
        withAnimation(.easeInOut(duration: 0.3)) {
            isRunning.toggle()
        }
        
        // watchOS HIG: Haptic Feedback für wichtige Aktionen
        WKInterfaceDevice.current().play(isRunning ? .start : .stop)
        
        // ViewModel entsprechend aktualisieren
        Task {
            if viewModel.isiPhoneWorkout {
                // iPhone-Workout steuern
                if isRunning {
                    await viewModel.resumeiPhoneWorkout()
                } else {
                    await viewModel.pauseiPhoneWorkout()
                }
            } else {
                // Lokales Watch-Workout steuern
                if isRunning {
                    await viewModel.resumeWorkout()
                } else {
                    await viewModel.pauseWorkout()
                }
            }
        }
    }

    // Note: updateWorkoutMetrics is no longer needed as ViewModel handles real-time updates internally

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

    private func formatDistance(_ distance: Double) -> String {
        return String(format: "%.2f km", distance / 1000)
    }
    
    private func formatPace() -> String {
        // Calculate pace in min/km
        guard viewModel.distance > 0 && viewModel.elapsedTime > 0 else {
            return "--:--"
        }
        
        let distanceInKm = viewModel.distance / 1000
        let timeInMinutes = viewModel.elapsedTime / 60
        let paceInMinutesPerKm = timeInMinutes / distanceInKm
        
        let minutes = Int(paceInMinutesPerKm)
        let seconds = Int((paceInMinutesPerKm - Double(minutes)) * 60)
        
        return String(format: "%d:%02d", minutes, seconds)
    }
}

#Preview {
    ActiveWorkoutView()
}