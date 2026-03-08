//
//  StorageService.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import CoreData

protocol StorageServicing {
    func save(expense: Expense) throws
    func delete(expense: Expense) throws
    func fetchExpensesForCurrentWeek() throws -> [Expense]
    func fetchAllExpenses() throws -> [Expense]
}

/// Core Data–backed storage layer for expenses.
final class StorageService: StorageServicing {
    enum StorageError: LocalizedError {
        case persistentStoreFailed(Error)
        case saveFailed(Error)
        case fetchFailed(Error)
        case mappingFailed

        var errorDescription: String? {
            switch self {
            case .persistentStoreFailed(let error): return "Persistent store failed: \(error.localizedDescription)"
            case .saveFailed(let error): return "Save failed: \(error.localizedDescription)"
            case .fetchFailed(let error): return "Fetch failed: \(error.localizedDescription)"
            case .mappingFailed: return "Mapping failed"
            }
        }
    }

    private static let modelName = "SmartExpenseClarifier"

    // MARK: - Core Data stack

    // MARK: - Core Data stack

    private lazy var persistentContainer: NSPersistentContainer = {
        let model = NSManagedObjectModel()
        
        // Define ExpenseEntity programmatically
        let expenseEntity = NSEntityDescription()
        expenseEntity.name = "ExpenseEntity"
        expenseEntity.managedObjectClassName = NSStringFromClass(ExpenseEntity.self)
        
        // Attributes
        let idAttr = NSAttributeDescription()
        idAttr.name = "id"
        idAttr.attributeType = .UUIDAttributeType
        idAttr.isOptional = false
        
        let nameAttr = NSAttributeDescription()
        nameAttr.name = "name"
        nameAttr.attributeType = .stringAttributeType
        nameAttr.isOptional = false
        nameAttr.defaultValue = ""
        
        let priceAttr = NSAttributeDescription()
        priceAttr.name = "price"
        priceAttr.attributeType = .doubleAttributeType
        priceAttr.isOptional = false
        priceAttr.defaultValue = 0.0

        let totalAmountAttr = NSAttributeDescription()
        totalAmountAttr.name = "totalAmount"
        totalAmountAttr.attributeType = .doubleAttributeType
        totalAmountAttr.isOptional = false
        totalAmountAttr.defaultValue = 0.0
        
        let taxAmountAttr = NSAttributeDescription()
        taxAmountAttr.name = "taxAmount"
        taxAmountAttr.attributeType = .doubleAttributeType
        taxAmountAttr.isOptional = true
        taxAmountAttr.defaultValue = 0.0

        let categoryAttr = NSAttributeDescription()
        categoryAttr.name = "category"
        categoryAttr.attributeType = .stringAttributeType
        categoryAttr.isOptional = false
        categoryAttr.defaultValue = "Other"

        let dateAttr = NSAttributeDescription()
        dateAttr.name = "date"
        dateAttr.attributeType = .dateAttributeType
        dateAttr.isOptional = false
        
        let itemsJSONAttr = NSAttributeDescription()
        itemsJSONAttr.name = "itemsJSON"
        itemsJSONAttr.attributeType = .stringAttributeType
        itemsJSONAttr.isOptional = true

        expenseEntity.properties = [idAttr, nameAttr, priceAttr, totalAmountAttr, taxAmountAttr, categoryAttr, dateAttr, itemsJSONAttr]
        
        model.entities = [expenseEntity]
        
        let container = NSPersistentContainer(name: Self.modelName, managedObjectModel: model)
        container.loadPersistentStores { _, error in
            if let error = error {
                print("Core Data error: \(error.localizedDescription)")
            }
        }
        return container
    }()

    public var context: NSManagedObjectContext {
        persistentContainer.viewContext
    }

    // MARK: - Public API

    func save(expense: Expense) throws {
        let entity = ExpenseEntity(context: context)
        entity.id = expense.id
        entity.name = expense.merchant
        entity.price = expense.totalAmount
        entity.totalAmount = expense.totalAmount
        entity.taxAmount = expense.taxAmount ?? 0.0
        entity.category = expense.category.rawValue
        entity.date = expense.date
        
        // Store items as JSON string
        if let data = try? JSONEncoder().encode(expense.items),
           let jsonString = String(data: data, encoding: .utf8) {
            entity.itemsJSON = jsonString
        }

        do {
            try context.save()
        } catch {
            throw StorageError.saveFailed(error)
        }
    }

    func delete(expense: Expense) throws {
        let fetchRequest: NSFetchRequest<ExpenseEntity> = ExpenseEntity.fetchRequest()
        fetchRequest.predicate = NSPredicate(format: "id == %@", expense.id as CVarArg)
        
        do {
            let results = try context.fetch(fetchRequest)
            if let entity = results.first {
                context.delete(entity)
                try context.save()
            }
        } catch {
            throw StorageError.persistentStoreFailed(error) 
        }
    }

    func fetchExpensesForCurrentWeek() throws -> [Expense] {
        let request: NSFetchRequest<ExpenseEntity> = ExpenseEntity.fetchRequest()

        let calendar = Calendar.current
        let now = Date()

        guard let startOfWeek = calendar.date(
            from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now)
        ) else {
            return []
        }

        guard let endOfWeek = calendar.date(byAdding: .weekOfYear, value: 1, to: startOfWeek) else {
            return []
        }

        request.predicate = NSPredicate(
            format: "date >= %@ AND date < %@",
            startOfWeek as NSDate,
            endOfWeek as NSDate
        )
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]

        do {
            let results = try context.fetch(request)
            return results.compactMap { self.mapEntityToExpense($0) }
        } catch {
            throw StorageError.fetchFailed(error)
        }
    }


    func fetchAllExpenses() throws -> [Expense] {
        let request: NSFetchRequest<ExpenseEntity> = ExpenseEntity.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]

        do {
            let results = try context.fetch(request)
            return results.compactMap { self.mapEntityToExpense($0) }
        } catch {
            throw StorageError.fetchFailed(error)
        }
    }

    private func mapEntityToExpense(_ entity: ExpenseEntity) -> Expense? {
        guard let category = ExpenseCategory(rawValue: entity.category) else {
            return nil
        }
        
        var items: [ProductItem] = []
        if let jsonString = entity.itemsJSON,
           let data = jsonString.data(using: .utf8) {
            items = (try? JSONDecoder().decode([ProductItem].self, from: data)) ?? []
        }
        
        return Expense(
            id: entity.id,
            date: entity.date,
            merchant: entity.name,
            totalAmount: entity.totalAmount,
            category: category,
            rawText: "",
            items: items,
            taxAmount: entity.taxAmount > 0 ? entity.taxAmount : nil
        )
    }
}
// Add itemsJSON to ExpenseEntity extension or definition logic here if using manual class logic,
// but since we define it dynamically in persistentContainer, update definition there:

