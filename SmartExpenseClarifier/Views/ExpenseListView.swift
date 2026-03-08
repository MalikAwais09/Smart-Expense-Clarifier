//
//  ExpenseListView.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import SwiftUI
import Combine

struct ExpenseListView: View {
    @StateObject private var viewModel = ExpenseListViewModel()

    private var currencyCode: String {
        if #available(iOS 16, *) {
            return Locale.current.currency?.identifier ?? "USD"
        } else {
            return Locale.current.currencyCode ?? "USD"
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                Text("Expenses")
                    .font(.system(size: 34, weight: .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 10)
                    .padding(.bottom, 10)
                
                // Search Bar
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField("Search", text: $viewModel.searchText)
                        .onChange(of: viewModel.searchText) { _ in
                            viewModel.filterAndGroupExpenses()
                        }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)
                .padding(.bottom, 10)

                ScrollView {
                    LazyVStack(spacing: 0, pinnedViews: [.sectionHeaders]) {
                        ForEach(viewModel.sections) { section in
                            Section(header: 
                                Text(section.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 8)
                                    .padding(.horizontal)
                                    .background(Color(.systemBackground).opacity(0.95))
                            ) {
                                ForEach(section.expenses) { expense in
                                    NavigationLink(destination: ExpenseDetailView(expense: expense, onDelete: {
                                        viewModel.deleteExpense(expense)
                                    })) {
                                        MockupExpenseRow(expense: expense, currencyCode: currencyCode)
                                    }
                                    .buttonStyle(PlainButtonStyle()) // Needed to keep swipe actions working inside NavLink in some iOS versions
                                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                            Button(role: .destructive) {
                                                viewModel.deleteExpense(expense)
                                            } label: {
                                                Label("Delete", systemImage: "trash")
                                            }
                                        }
                                }
                            }
                        }
                    }
                }
            }
            .background(Color(.systemBackground))
            .navigationTitle("")
            .navigationBarHidden(true)
            .onAppear {
                viewModel.refresh()
            }
            .alert("Error", isPresented: Binding(get: { viewModel.lastError != nil }, set: { if !$0 { viewModel.lastError = nil } })) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.lastError ?? "Unknown error")
            }
        }
    }
}

struct MockupExpenseRow: View {
    let expense: Expense
    let currencyCode: String
    
    var categoryIcon: String {
        switch expense.category {
        case .food: return "fork.knife"
        case .transport: return "fuelpump.fill" // Shell petrol icon match
        case .shopping: return "bag.fill"
        case .bills: return "bolt.fill" // Electricity
        case .health: return "pills.fill"
        case .other: return "star.fill"
        }
    }
    
    var categoryColor: Color {
        // Pastel colors based on mockup
        switch expense.category {
        case .food: return Color(red: 1.0, green: 0.95, blue: 0.8) // Light Orange
        case .transport: return Color(red: 0.9, green: 0.9, blue: 1.0) // Light Blue
        case .shopping: return Color(red: 1.0, green: 0.9, blue: 0.92) // Light Pink
        case .bills: return Color(red: 0.9, green: 1.0, blue: 0.9) // Light Green
        case .health: return Color(red: 0.95, green: 0.9, blue: 1.0) // Light Purple
        case .other: return Color(red: 0.95, green: 0.95, blue: 0.95) // Light Gray
        }
    }
    
    var iconColor: Color {
        switch expense.category {
        case .food: return .orange
        case .transport: return .blue
        case .shopping: return .pink
        case .bills: return .green
        case .health: return .purple
        case .other: return .gray
        }
    }

    var subtitleDate: String {
        let formatter = DateFormatter()
        if Calendar.current.isDateInToday(expense.date) {
            formatter.dateFormat = "h:mm a"
        } else {
            formatter.dateFormat = "MMM d"
        }
        return formatter.string(from: expense.date)
    }

    var body: some View {
        HStack(spacing: 16) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(categoryColor)
                    .frame(width: 48, height: 48)
                Image(systemName: categoryIcon)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
            }
            
            // Details
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.merchant.isEmpty ? "Expense" : expense.merchant)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.primary)
                
                Text("\(expense.category.rawValue) • \(subtitleDate)")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Amount
            Text(expense.totalAmount, format: .currency(code: currencyCode))
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.black)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}

#Preview {
    ExpenseListView()
}

