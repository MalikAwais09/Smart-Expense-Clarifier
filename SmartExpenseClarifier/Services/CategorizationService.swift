//
//  CategorizationService.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation

protocol CategorizationServicing {
    func categorize(expense: Expense) -> ExpenseCategory
}

final class CategorizationService: CategorizationServicing {
    func categorize(expense: Expense) -> ExpenseCategory {
        // Combine merchant name and raw text for better matching context
        let searchText = (expense.merchant + " " + expense.rawText).lowercased()
        
        if containsAnyKeyword(searchText, in: foodKeywords) {
            return .food
        } else if containsAnyKeyword(searchText, in: transportKeywords) {
            return .transport
        } else if containsAnyKeyword(searchText, in: shoppingKeywords) {
            return .shopping
        } else if containsAnyKeyword(searchText, in: billsKeywords) {
            return .bills
        } else {
            return .other
        }
    }

    private func containsAnyKeyword(_ text: String, in keywords: [String]) -> Bool {
        for keyword in keywords {
            if text.contains(keyword) {
                return true
            }
        }
        return false
    }

    // MARK: - Keywords

    private let foodKeywords = [
        "burger", "pizza", "coffee", "tea", "sandwich", "meal", "restaurant",
        "cafe", "bar", "drink", "beverage", "fries", "salad", "kfc",
        "mcdonald", "starbucks", "chipotle", "diner", "lunch", "dinner", "breakfast"
    ]

    private let transportKeywords = [
        "uber", "lyft", "taxi", "bus", "train", "subway", "metro", "fuel",
        "gas", "petrol", "diesel", "parking", "toll", "flight", "airlines",
        "ticket", "fare", "transit"
    ]

    private let shoppingKeywords = [
        "clothes", "shirt", "pants", "shoes", "store", "mall", "amazon",
        "walmart", "target", "ikea", "electronics", "laptop", "phone",
        "headphones", "grocery", "supermarket", "market", "shop"
    ]

    private let billsKeywords = [
        "electric", "electricity", "water", "gas bill", "internet", "wifi",
        "phone bill", "mobile", "rent", "mortgage", "insurance", "utility",
        "subscription", "netflix", "spotify", "hulu", "prime", "cloud"
    ]
}
