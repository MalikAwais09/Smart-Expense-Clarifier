//
//  ExpenseEntity.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import CoreData

@objc(ExpenseEntity)
class ExpenseEntity: NSManagedObject {
    @NSManaged var id: UUID
    @NSManaged var name: String
    @NSManaged var price: Double
    @NSManaged var category: String
    @NSManaged var date: Date
    @NSManaged var totalAmount: Double
    @NSManaged var itemsJSON: String?
    @NSManaged var taxAmount: Double
}

extension ExpenseEntity {
    @nonobjc public class func fetchRequest() -> NSFetchRequest<ExpenseEntity> {
        NSFetchRequest<ExpenseEntity>(entityName: "ExpenseEntity")
    }
}

