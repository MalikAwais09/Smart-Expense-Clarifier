//
//  DashboardViewModel.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import Combine
import Combine

struct WeeklyCategoryTotal: Identifiable {
    let id = UUID()
    let category: ExpenseCategory
    let total: Double
}

@MainActor
final class DashboardViewModel: ObservableObject {
    enum TimeRange: String, CaseIterable, Identifiable {
        case daily = "Daily"
        case weekly = "Weekly"
        case monthly = "Monthly"
        
        var id: String { rawValue }
    }

    @Published var selectedTimeRange: TimeRange = .weekly {
        didSet {
            applyFilter()
        }
    }
    
    @Published var filteredTotal: Double = 0
    @Published var categoryBreakdown: [WeeklyCategoryTotal] = []
    @Published var lastError: String?
    @Published var recentExpenses: [Expense] = []

    private let storageService: StorageServicing
    private var allExpenses: [Expense] = []

    init(storageService: StorageServicing = StorageService()) {
        self.storageService = storageService
    }

    func load() {
        lastError = nil

        do {
            // Load ALL expenses once, then filter in memory
            allExpenses = try storageService.fetchAllExpenses()
            
            // Expose recent expenses (top 10 global) -> Or should this follow filter? 
            // Usually "Recent Activity" shows global history, but chart shows filtered. 
            // Let's keep recent expenses global for context.
            recentExpenses = Array(allExpenses.prefix(10))
            
            applyFilter()
            
        } catch {
            lastError = "Failed to load dashboard data: \(error.localizedDescription)"
        }
    }
    
    private func applyFilter() {
        let calendar = Calendar.current
        let now = Date()
        
        let filteredExpenses = allExpenses.filter { expense in
            switch selectedTimeRange {
            case .daily:
                return calendar.isDateInToday(expense.date)
            case .weekly:
                // Current week (Sunday to Saturday or similar depending on locale)
                return calendar.isDate(expense.date, equalTo: now, toGranularity: .weekOfYear)
            case .monthly:
                return calendar.isDate(expense.date, equalTo: now, toGranularity: .month)
            }
        }
        
        filteredTotal = filteredExpenses.reduce(0) { $0 + $1.totalAmount }
        
        let grouped = Dictionary(grouping: filteredExpenses, by: { $0.category })
        categoryBreakdown = grouped.map { category, items in
            WeeklyCategoryTotal(
                category: category,
                total: items.reduce(0) { $0 + $1.totalAmount }
            )
        }
    }
}

