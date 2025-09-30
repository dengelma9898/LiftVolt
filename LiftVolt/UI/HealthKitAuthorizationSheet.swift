//
//  HealthKitAuthorizationSheet.swift
//  LiftVolt
//
//  Created by LiftVolt Agent on 2025-09-29.
//  iOS 26-konformes Authorization Sheet mit Liquid Glass Effects.
//

import SwiftUI
import HealthKit
import Observation

/// iOS 26-konforme HealthKit Authorization Sheet mit detaillierter Erklärung
struct HealthKitAuthorizationSheet: View {
    let authService: HealthKitAuthorizationService
    let onComplete: () -> Void  
    let onCancel: () -> Void
    
    @State private var isAuthorizing = false
    @State private var showError = false
    @State private var errorMessage = ""
    @Namespace private var glassNamespace
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    headerSection
                    permissionsSection
                    privacySection
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 120) // Platz für den fixierten CTA
            }
            .navigationTitle("HealthKit-Berechtigung")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { onCancel() }
                }
            }
            // Fixierter Bottom‑CTA oberhalb der Safe Area, immer klickbar
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(spacing: 0) {
                    primaryAuthorizeButton
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 12)
                .background(.thinMaterial)
                .overlay(Divider(), alignment: .top)
            }
            .alert("Fehler", isPresented: $showError) {
                Button("OK", role: .cancel) { showError = false }
            } message: { Text(errorMessage) }
        }
    }
    
    @ViewBuilder
    private var headerSection: some View {
        VStack(spacing: 16) {
            Image(systemName: "heart.text.square.fill")
                .font(.system(size: 64))
                .foregroundStyle(.pink)
                .symbolRenderingMode(.hierarchical)
                .padding(8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            
            VStack(spacing: 8) {
                Text("HealthKit-Zugriff erforderlich")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .multilineTextAlignment(.center)
                
                Text("LiftVolt benötigt Zugriff auf HealthKit-Daten, um Ihre Workouts präzise zu verfolgen und aussagekräftige Zusammenfassungen zu erstellen.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.top, 20)
    }
    
    @ViewBuilder
    private var permissionsSection: some View {
        VStack(spacing: 16) {
            Text("Benötigte Berechtigungen")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            VStack(spacing: 12) {
                permissionRow(
                    icon: "heart.fill",
                    title: "Herzfrequenz",
                    description: "Für Echtzeitüberwachung während des Workouts",
                    iconColor: .red,
                    id: "heartrate-permission"
                )
                
                permissionRow(
                    icon: "figure.walk",
                    title: "Distanz & Schritte",
                    description: "Zur Verfolgung zurückgelegter Strecken",
                    iconColor: .blue,
                    id: "distance-permission"
                )
                
                permissionRow(
                    icon: "flame.fill",
                    title: "Verbrannte Kalorien",
                    description: "Für präzise Energieverbrauchsangaben",
                    iconColor: .orange,
                    id: "calories-permission"
                )
                
                permissionRow(
                    icon: "location.fill",
                    title: "GPS-Route (optional)",
                    description: "Zur Aufzeichnung der Workout-Route",
                    iconColor: .green,
                    id: "location-permission"
                )
                
                permissionRow(
                    icon: "figure.run",
                    title: "Workout-Daten",
                    description: "Zum Speichern und Abrufen von Trainingseinheiten",
                    iconColor: .purple,
                    id: "workout-permission"
                )
            }
        }
    }
    
    @ViewBuilder
    private func permissionRow(
        icon: String,
        title: String,
        description: String,
        iconColor: Color,
        id: String
    ) -> some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(iconColor)
                .symbolRenderingMode(.hierarchical)
                .frame(width: 32, height: 32)
                .background(.ultraThinMaterial, in: Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
    
    @ViewBuilder
    private var privacySection: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "lock.shield.fill")
                    .font(.title3)
                    .foregroundStyle(.green)
                    .symbolRenderingMode(.hierarchical)
                
                Text("Datenschutz")
                    .font(.headline)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("• Alle Daten bleiben lokal auf Ihren Geräten")
                Text("• Keine Übertragung an externe Server")
                Text("• Sie können Berechtigungen jederzeit in den Einstellungen widerrufen")
                Text("• LiftVolt protokolliert keine sensiblen Gesundheitsdaten")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
    
    @ViewBuilder
    private var primaryAuthorizeButton: some View {
        Button(action: {
            Task { await requestPermissions() }
        }) {
            HStack(spacing: 8) {
                if isAuthorizing {
                    ProgressView().scaleEffect(0.9).tint(.white)
                } else {
                    Image(systemName: "checkmark.shield.fill").font(.headline)
                }
                Text(isAuthorizing ? "Wird autorisiert..." : "Berechtigung erteilen")
                    .font(.headline).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 52)
        }
        .buttonStyle(.borderedProminent)
        .tint(.accentColor)
        .disabled(isAuthorizing)
        .accessibilityLabel("Berechtigung erteilen")
    }

    
    
    // MARK: - Actions
    
    private func requestPermissions() async {
        isAuthorizing = true
        
        do {
            try await authService.requestFullAuthorization()
            
            // Erfolgreiche Autorisierung
            await MainActor.run {
                onComplete()
            }
        } catch {
            await MainActor.run {
                isAuthorizing = false
                
                if let authError = error as? HealthKitAuthorizationService.AuthorizationError {
                    errorMessage = authError.errorDescription ?? "Unbekannter Fehler"
                } else {
                    errorMessage = error.localizedDescription
                }
                
                showError = true
            }
        }
    }
}

#Preview {
    HealthKitAuthorizationSheet(
        authService: HealthKitAuthorizationService.shared,
        onComplete: {},
        onCancel: {}
    )
}
