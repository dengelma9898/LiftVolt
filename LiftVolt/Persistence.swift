//
//  Persistence.swift
//  LiftVolt
//
//  Created by Dominik Engelmann on 28.09.25.
//

import CoreData

enum PersistenceError: Error {
    case missingAppGroupContainer
}

struct PersistenceController {
    static let shared = PersistenceController()
    static let appGroupIdentifier = "group.de.dengelma.liftvolt"

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        // Preview-Daten werden später in einem separaten Service verwaltet
        return result
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "LiftVolt")

        let description: NSPersistentStoreDescription

        if inMemory {
            description = NSPersistentStoreDescription()
            description.url = URL(fileURLWithPath: "/dev/null")
        } else {
            guard let containerURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.appGroupIdentifier) else {
                fatalError("Unable to resolve shared App Group container for \(Self.appGroupIdentifier)")
            }
            let storeURL = containerURL.appendingPathComponent("LiftVolt.sqlite")
            description = NSPersistentStoreDescription(url: storeURL)
        }

        container.persistentStoreDescriptions = [description]

        container.loadPersistentStores(completionHandler: { (_, error) in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }
}
