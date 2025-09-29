//
//  WatchDeviceMetrics.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//  Responsive Design Extension für Apple Watch Größen.
//

import SwiftUI
import WatchKit

// Environment Key for Device Metrics
struct DeviceMetricsKey: EnvironmentKey {
    static let defaultValue: WatchDeviceMetrics = WatchDeviceMetrics()
}

extension EnvironmentValues {
    var deviceMetrics: WatchDeviceMetrics {
        get { self[DeviceMetricsKey.self] }
        set { self[DeviceMetricsKey.self] = newValue }
    }
}

/// Responsive Design Metrics für unterschiedliche Apple Watch Größen
struct WatchDeviceMetrics {
    let screenSize: CGSize
    let screenDiagonal: Double
    let isSmallWatch: Bool
    let isLargeWatch: Bool
    
    // Responsive Spacing Values
    let defaultSpacing: CGFloat
    let compactSpacing: CGFloat
    let cardPadding: CGFloat
    let buttonHeight: CGFloat
    let iconSize: CGFloat
    let titleFontSize: CGFloat
    
    init() {
        let device = WKInterfaceDevice.current()
        self.screenSize = device.screenBounds.size
        
        // Berechne Bildschirmdiagonale für Kategorisierung
        self.screenDiagonal = sqrt(pow(screenSize.width, 2) + pow(screenSize.height, 2))
        
        // Kategorisierung basierend auf bekannten Apple Watch Größen
        // 41mm: ~368x448 (~588px diagonal)
        // 45mm: ~396x484 (~624px diagonal) 
        // 46mm Ultra: ~410x502 (~648px diagonal)
        self.isSmallWatch = screenDiagonal < 600
        self.isLargeWatch = screenDiagonal > 630
        
        // Responsive Werte basierend auf Gerätegröße
        if isSmallWatch {
            // 41mm und kleinere Geräte
            self.defaultSpacing = 8
            self.compactSpacing = 6
            self.cardPadding = 10
            self.buttonHeight = 38
            self.iconSize = 24
            self.titleFontSize = 18
        } else if isLargeWatch {
            // 46mm Ultra und größere Geräte
            self.defaultSpacing = 16
            self.compactSpacing = 12
            self.cardPadding = 16
            self.buttonHeight = 48
            self.iconSize = 32
            self.titleFontSize = 24
        } else {
            // 45mm Standard Geräte
            self.defaultSpacing = 12
            self.compactSpacing = 8
            self.cardPadding = 12
            self.buttonHeight = 44
            self.iconSize = 28
            self.titleFontSize = 20
        }
    }
    
    // Convenience computed properties
    var halfSpacing: CGFloat { defaultSpacing / 2 }
    var doubleSpacing: CGFloat { defaultSpacing * 2 }
    var smallIconSize: CGFloat { iconSize * 0.75 }
    var largeIconSize: CGFloat { iconSize * 1.5 }
    
    // Screen utilization helpers
    var maxContentWidth: CGFloat { screenSize.width - (cardPadding * 2) }
    var safeContentHeight: CGFloat { screenSize.height * 0.85 } // 85% der Bildschirmhöhe
    
    // Font scaling
    func scaledFont(_ baseSize: CGFloat) -> CGFloat {
        if isSmallWatch {
            return baseSize * 0.9
        } else if isLargeWatch {
            return baseSize * 1.1
        } else {
            return baseSize
        }
    }
}

// Note: Environment Key bereits oben definiert

/// ViewModifier für responsive Layouts
struct ResponsiveWatchLayout: ViewModifier {
    @Environment(\.deviceMetrics) private var metrics
    
    func body(content: Content) -> some View {
        content
            .environment(\.deviceMetrics, metrics)
    }
}

extension View {
    /// Wendet responsive Watch-Layout-Metriken an
    func responsiveWatchLayout() -> some View {
        modifier(ResponsiveWatchLayout())
    }
}
