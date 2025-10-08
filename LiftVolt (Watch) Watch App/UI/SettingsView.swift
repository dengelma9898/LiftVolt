//
//  SettingsView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-10-06.
//

import SwiftUI
import Observation

/// watchOS Settings-View für Workout-Präferenzen mit Liquid Glass
struct SettingsView: View {
    @State private var preferencesService = PreferencesService.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.deviceMetrics) private var metrics
    @Namespace private var glassNamespace
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Benachrichtigungen
                    notificationSection
                    
                    // Voice Summary
                    voiceSummarySection
                    
                    // Haptik & Audio
                    hapticsAudioSection
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    @ViewBuilder
    private var notificationSection: some View {
        VStack(spacing: 16) {
            Text("Benachrichtigungen")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                ToggleRow(
                    title: "Kilometer-Benachrichtigungen",
                    subtitle: "Automatische Benachrichtigungen bei Kilometer-Marken (Watch hat Priorität)",
                    isOn: $preferencesService.notificationsEnabled
                )
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("notifications-section", in: glassNamespace)
        }
    }
    
    @ViewBuilder
    private var voiceSummarySection: some View {
        VStack(spacing: 16) {
            Text("Sprachausgabe")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                ToggleRow(
                    title: "Voice Summary aktivieren",
                    subtitle: "Kilometer-Zusammenfassungen per Sprachausgabe",
                    isOn: $preferencesService.voiceSummaryEnabled
                )
                
                if preferencesService.voiceSummaryEnabled {
                    Button("Sprachausgabe testen") {
                        VoiceSummaryService.shared.testVoiceOutput()
                    }
                    .buttonStyle(.bordered)
                    .padding(.top, 8)
                }
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("voice-summary-section", in: glassNamespace)
        }
    }
    
    @ViewBuilder
    private var hapticsAudioSection: some View {
        VStack(spacing: 16) {
            Text("Haptik & Audio")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                ToggleRow(
                    title: "Haptisches Feedback",
                    subtitle: "Vibrationen bei Kilometer-Benachrichtigungen",
                    isOn: $preferencesService.hapticsEnabled
                )
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
            .glassEffect(.clear, in: .rect(cornerRadius: 12))
            .glassEffectID("haptics-section", in: glassNamespace)
        }
    }
}

struct ToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body)
                    .fontWeight(.medium)
                
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .labelsHidden()
        }
    }
}

#Preview {
    SettingsView()
}
