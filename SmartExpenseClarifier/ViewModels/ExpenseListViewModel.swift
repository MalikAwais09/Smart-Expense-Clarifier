//
//  ExpenseListViewModel.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import Combine

@MainActor
final class ExpenseListViewModel: ObservableObject {
    @Published var sections: [ExpenseSection] = []
    @Published var searchText: String = ""
    @Published var lastError: String?

    // Keep flat list if needed, but sections are primary now
    @Published var expenses: [Expense] = [] 

    private let storageService: StorageServicing
    private var allExpenses: [Expense] = []

    init(storageService: StorageServicing = StorageService()) {
        self.storageService = storageService
    }

    func refresh() {
        lastError = nil
        do {
            allExpenses = try storageService.fetchAllExpenses()
            filterAndGroupExpenses()
        } catch {
            lastError = "Failed to load expenses: \(error.localizedDescription)"
        }
    }
    
    func filterAndGroupExpenses() {
        let filtered = searchText.isEmpty ? allExpenses : allExpenses.filter {
            $0.merchant.localizedCaseInsensitiveContains(searchText) ||
            $0.category.rawValue.localizedCaseInsensitiveContains(searchText)
        }
        
        // Sorting
        let sorted = filtered.sorted { $0.date > $1.date }
        self.sections = groupExpensesByDate(sorted)
        self.expenses = sorted 
    }
    
    func deleteExpense(_ expense: Expense) {
        do {
            try storageService.delete(expense: expense)
            // Remove from local array to update UI immediately
            if let index = allExpenses.firstIndex(where: { $0.id == expense.id }) {
                allExpenses.remove(at: index)
                filterAndGroupExpenses()
            }
        } catch {
            lastError = "Failed to delete expense: \(error.localizedDescription)"
        }
    }

    private func groupExpensesByDate(_ expenses: [Expense]) -> [ExpenseSection] {
        let calendar = Calendar.current
        var today: [Expense] = []
        var yesterday: [Expense] = []
        var earlierThisWeek: [Expense] = []
        var earlier: [Expense] = []

        let now = Date()
        // Simple logic: Today, Yesterday, Earlier This Week (last 7 days excluding today/yest), Earlier
        
        for expense in expenses {
            if calendar.isDateInToday(expense.date) {
                today.append(expense)
            } else if calendar.isDateInYesterday(expense.date) {
                yesterday.append(expense)
            } else if let diff = calendar.dateComponents([.day], from: expense.date, to: now).day, diff < 7 {
                 earlierThisWeek.append(expense)
            } else {
                earlier.append(expense)
            }
        }
        
        var result: [ExpenseSection] = []
        if !today.isEmpty { result.append(ExpenseSection(title: "TODAY", expenses: today)) }
        if !yesterday.isEmpty { result.append(ExpenseSection(title: "YESTERDAY", expenses: yesterday)) }
        if !earlierThisWeek.isEmpty { result.append(ExpenseSection(title: "EARLIER THIS WEEK", expenses: earlierThisWeek)) }
        if !earlier.isEmpty { result.append(ExpenseSection(title: "EARLIER", expenses: earlier)) }
        
        return result
    }
}

struct ExpenseSection: Identifiable {
    let id = UUID()
    let title: String
    let expenses: [Expense]
}

