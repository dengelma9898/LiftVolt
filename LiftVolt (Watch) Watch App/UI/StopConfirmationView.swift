//
//  StopConfirmationView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for watchOS 26 Liquid Glass and Toolbar APIs.
//

import SwiftUI
import WatchKit

/// watchOS 26-konforme Stop-Bestätigung - Einfach und nativ
struct StopConfirmationView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isProcessing = false
    
    // Responsive Design
    @Environment(\.deviceMetrics) private var deviceMetrics
    
    // Shared ViewModel von ActiveWorkoutView
    let viewModel: WorkoutSessionViewModel
    
    // Completion handler
    let onCompletion: (Bool) -> Void
    
    var body: some View {
        VStack(spacing: deviceMetrics.doubleSpacing) {
            Spacer()
            
            // Einfache Erklärung - mehrzeilig für vollständige Lesbarkeit
            VStack(spacing: deviceMetrics.compactSpacing) {
                Text("Das Workout wird beendet und in HealthKit gespeichert.")
                    .font(.system(size: deviceMetrics.scaledFont(15)))
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .lineLimit(nil) // Unbegrenzte Zeilen
                    .fixedSize(horizontal: false, vertical: true) // Mehrzeilige Darstellung erzwingen
                    .padding(.horizontal, deviceMetrics.compactSpacing)
            }
            
            Spacer()
            
            // Aktion
            if !isProcessing {
                // Stop Button
                Button(action: stopWorkout) {
                    Text("Workout beenden")
                        .font(.system(size: deviceMetrics.scaledFont(18), weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: deviceMetrics.isSmallWatch ? 44 : 50)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .tint(.red)
            } else {
                // Processing State
                VStack(spacing: deviceMetrics.compactSpacing) {
                    ProgressView()
                        .scaleEffect(deviceMetrics.isSmallWatch ? 0.8 : 1.0)
                        .tint(.red)
                    
                    Text("Workout wird beendet...")
                        .font(.system(size: deviceMetrics.scaledFont(14)))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            
            Spacer()
        }
        .padding(.horizontal, deviceMetrics.cardPadding)
        .navigationTitle("Workout beenden")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // watchOS HIG: Leichtes Haptic Feedback bei kritischen Dialogen
            WKInterfaceDevice.current().play(.notification)
        }
    }


    // MARK: - Actions

    private func stopWorkout() {
        withAnimation(.easeInOut(duration: 0.5)) {
            isProcessing = true
        }
        
        // watchOS HIG: Wichtiges Haptic Feedback für kritische Aktion
        WKInterfaceDevice.current().play(.success)
        
        // Echtes Workout-Stopp über ViewModel
        Task {
            if viewModel.isiPhoneWorkout {
                // iPhone-Workout stoppen
                await viewModel.stopiPhoneWorkout()
            } else {
                // Lokales Watch-Workout stoppen
                await viewModel.endWorkout()
            }
            
            await MainActor.run {
                print("watchOS 26: Workout erfolgreich beendet")
                isProcessing = false
                
                // Sheet schließen und Success signalisieren
                // Verzögerung um UI-Präsentationskonflikte zu vermeiden
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    dismiss()
                    onCompletion(true)
                }
            }
        }
    }
}

#Preview {
    StopConfirmationView(viewModel: WorkoutSessionViewModel()) { _ in }
}