//
//  SyncState+CoreDataProperties.swift
//  
//
//  Created by Dominik Engelmann on 29.09.25.
//
//  This file was automatically generated and should not be edited.
//

public import Foundation
public import CoreData


public typealias SyncStateCoreDataPropertiesSet = NSSet

extension SyncState {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<SyncState> {
        return NSFetchRequest<SyncState>(entityName: "SyncState")
    }

    @NSManaged public var id: UUID?
    @NSManaged public var watchStatus: String?
    @NSManaged public var phoneStatus: String?
    @NSManaged public var lastSyncDate: Date?
    @NSManaged public var pendingActions: NSObject?
    @NSManaged public var session: WorkoutSession?

}

extension SyncState : Identifiable {

}
