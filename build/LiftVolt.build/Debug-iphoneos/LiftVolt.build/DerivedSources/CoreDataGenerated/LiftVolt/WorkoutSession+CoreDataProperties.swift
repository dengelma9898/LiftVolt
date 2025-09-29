//
//  WorkoutSession+CoreDataProperties.swift
//  
//
//  Created by Dominik Engelmann on 29.09.25.
//
//  This file was automatically generated and should not be edited.
//

public import Foundation
public import CoreData


public typealias WorkoutSessionCoreDataPropertiesSet = NSSet

extension WorkoutSession {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<WorkoutSession> {
        return NSFetchRequest<WorkoutSession>(entityName: "WorkoutSession")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var activityType: String?
    @NSManaged public var startDate: Date?
    @NSManaged public var endDate: Date?
    @NSManaged public var status: String?
    @NSManaged public var originDevice: String?
    @NSManaged public var lastControlDevice: String?
    @NSManaged public var healthKitIdentifier: String?
    @NSManaged public var totalDistance: Double
    @NSManaged public var totalDuration: Double
    @NSManaged public var averagePace: Double
    @NSManaged public var liveHeartRate: Double
    @NSManaged public var averageHeartRate: Double
    @NSManaged public var caloriesBurned: Double
    @NSManaged public var metrics: NSSet?
    @NSManaged public var syncState: SyncState?

}

// MARK: Generated accessors for metrics
extension WorkoutSession {

    @objc(addMetricsObject:)
    @NSManaged public func addToMetrics(_ value: WorkoutMetric)

    @objc(removeMetricsObject:)
    @NSManaged public func removeFromMetrics(_ value: WorkoutMetric)

    @objc(addMetrics:)
    @NSManaged public func addToMetrics(_ values: NSSet)

    @objc(removeMetrics:)
    @NSManaged public func removeFromMetrics(_ values: NSSet)

}

extension WorkoutSession : Identifiable {

}
