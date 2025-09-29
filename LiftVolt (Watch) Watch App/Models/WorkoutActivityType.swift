//
//  WorkoutActivityType.swift
//  LiftVolt (Watch) Watch App
//
//  Created by LiftVolt Agent on 2025-09-29.
//

import Foundation
import HealthKit

/// Supported workout activity types for watchOS
public enum WorkoutActivityType: String, CaseIterable, Identifiable, Sendable {
    case running = "running"
    case cycling = "cycling"
    case hiking = "hiking"
    case walking = "walking"
    case strength = "strength"
    case yoga = "yoga"
    case swimming = "swimming"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .running:
            return "Laufen"
        case .cycling:
            return "Radfahren"
        case .hiking:
            return "Wandern"
        case .walking:
            return "Gehen"
        case .strength:
            return "Krafttraining"
        case .yoga:
            return "Yoga"
        case .swimming:
            return "Schwimmen"
        }
    }
    
    public var healthKitWorkoutType: HKWorkoutActivityType {
        switch self {
        case .running:
            return .running
        case .cycling:
            return .cycling
        case .hiking:
            return .hiking
        case .walking:
            return .walking
        case .strength:
            return .traditionalStrengthTraining
        case .yoga:
            return .yoga
        case .swimming:
            return .swimming
        }
    }
    
    public var iconName: String {
        switch self {
        case .running:
            return "figure.run"
        case .cycling:
            return "bicycle"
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
}

public extension WorkoutActivityType {
    var localizedDisplayName: String {
        displayName
    }
}
