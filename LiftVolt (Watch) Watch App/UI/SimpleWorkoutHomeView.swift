//
//  SimpleWorkoutHomeView.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Updated for watchOS 26 Liquid Glass and Toolbar APIs.
//

import SwiftUI

/// watchOS 26-konforme Startansicht mit Liquid Glass und modernen Toolbar APIs
struct SimpleWorkoutHomeView: View {
    @State private var showActivitySelection = false
    @State private var showAuthorizationAlert = false
    @State private var isLoading = false
    @State private var authService = HealthKitAuthorizationService.shared
    @Environment(\.deviceMetrics) private var metrics

    var body: some View {
        NavigationStack {
            GeometryReader { geometry in
                VStack(spacing: 0) {
                    // Flexible content area - takes available space
                    VStack(spacing: metrics.defaultSpacing) {
                        Spacer(minLength: metrics.isSmallWatch ? 16 : 20)
                        
                        Text("LiftVolt")
                            .font(.system(size: metrics.scaledFont(28), weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                        
                        Text("Los geht's! 💪")
                            .font(.system(size: metrics.scaledFont(16), weight: .medium))
                            .foregroundStyle(.secondary)
                        
                        Spacer(minLength: metrics.halfSpacing)
                    }
                    .frame(maxWidth: .infinity)
                    .layoutPriority(1) // Give this flex priority
                    
                    // Fixed bottom area for buttons - responsive spacing
                    HStack(spacing: metrics.isSmallWatch ? 16 : 24) {
                        // History button (left)
                        Button(action: {
                            // Future: Navigate to workout history
                        }) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: metrics.scaledFont(20)))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.glass(.clear))
                        .frame(width: metrics.buttonHeight - 6, height: metrics.buttonHeight - 6)
                        .clipShape(Circle())
                        
                        // Workout Start button (center) - primary action, larger size
                        Button(action: {
                            if authService.authorizationStatus == .authorized {
                                withAnimation(.easeInOut(duration: 0.3)) {
                                    showActivitySelection = true
                                }
                            } else {
                                showAuthorizationAlert = true
                            }
                        }) {
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: metrics.scaledFont(24)))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.white)
                        }
                        .buttonStyle(.glass(.regular.tint(.green)))
                        .frame(width: metrics.buttonHeight + 4, height: metrics.buttonHeight + 4) // Slightly larger primary button
                        .clipShape(Circle())
                        .disabled(isLoading)
                        
                        // Settings button (right)
                        Button(action: {
                            // Future: Navigate to settings
                        }) {
                            Image(systemName: "gearshape")
                                .font(.system(size: metrics.scaledFont(20)))
                                .symbolRenderingMode(.hierarchical)
                                .foregroundStyle(.primary)
                        }
                        .buttonStyle(.glass(.clear))
                        .frame(width: metrics.buttonHeight - 6, height: metrics.buttonHeight - 6)
                        .clipShape(Circle())
                    }
                    .padding(.horizontal, metrics.cardPadding)
                    .padding(.bottom, metrics.halfSpacing)
                }
            }
            .navigationBarHidden(true)
            .ignoresSafeArea(.container, edges: .bottom)
            .sheet(isPresented: $showActivitySelection) {
                ActivitySelectionView()
            }
            .alert("HealthKit-Berechtigung", isPresented: $showAuthorizationAlert) {
                Button("Berechtigung erteilen") {
                    Task {
                        isLoading = true
                        do {
                            try await authService.requestFullAuthorization()
                            showActivitySelection = true
                        } catch {
                            // Error wird im AuthService gehandelt
                        }
                        isLoading = false
                    }
                }
                Button("Abbrechen", role: .cancel) {
                    showAuthorizationAlert = false
                }
            } message: {
                Text("LiftVolt benötigt Zugriff auf HealthKit für Herzfrequenz, Distanz und Workout-Daten.")
            }
        }
    }
}

#Preview {
    SimpleWorkoutHomeView()
}
