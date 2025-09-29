//
//  WorkoutMetric+CoreDataProperties.swift
//  
//
//  Created by Dominik Engelmann on 29.09.25.
//
//  This file was automatically generated and should not be edited.
//

public import Foundation
public import CoreData


public typealias WorkoutMetricCoreDataPropertiesSet = NSSet

extension WorkoutMetric {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<WorkoutMetric> {
        return NSFetchRequest<WorkoutMetric>(entityName: "WorkoutMetric")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var segmentIndex: Int32
    @NSManaged public var distance: Double
    @NSManaged public var duration: Double
    @NSManaged public var pace: Double
    @NSManaged public var averageHeartRate: Double
    @NSManaged public var session: WorkoutSession?

}

extension WorkoutMetric : Identifiable {

}
