//
//  Expense.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation

enum ExpenseCategory: String, CaseIterable, Identifiable, Codable {
    case food = "Food"
    case transport = "Transport"
    case shopping = "Shopping"
    case bills = "Bills"
    case health = "Health"
    case other = "Other"

    var id: String { rawValue }
}

struct ProductItem: Identifiable, Codable, Hashable {
    let id: UUID
    let name: String
    let price: Double
    
    init(id: UUID = UUID(), name: String, price: Double) {
        self.id = id
        self.name = name
        self.price = price
    }
    
    // Custom decoding to handle Gemini response where 'id' is missing
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // If 'id' is present, use it; otherwise generate a new UUID
        self.id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        self.name = try container.decode(String.self, forKey: .name)
        self.price = try container.decode(Double.self, forKey: .price)
    }
}

struct Expense: Identifiable, Codable, Hashable {
    let id: UUID
    let date: Date
    let merchant: String
    let totalAmount: Double
    let category: ExpenseCategory
    let rawText: String
    let items: [ProductItem]
    let taxAmount: Double?

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        merchant: String = "",
        totalAmount: Double = 0,
        category: ExpenseCategory = .other,
        rawText: String = "",
        items: [ProductItem] = [],
        taxAmount: Double? = nil
    ) {
        self.id = id
        self.date = date
        self.merchant = merchant
        self.totalAmount = totalAmount
        self.category = category
        self.rawText = rawText
        self.items = items
        self.taxAmount = taxAmount
    }
}

