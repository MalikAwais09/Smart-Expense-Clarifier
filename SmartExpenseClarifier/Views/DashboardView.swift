//
//  DashboardView.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import SwiftUI
import Charts
import CoreData

private struct CategoryTotal: Identifiable {
    let id = UUID()
    let name: String
    let total: Double
}

struct DashboardView: View {
    @StateObject private var viewModel = DashboardViewModel()

    private var currencyCode: String {
        if #available(iOS 16, *) {
            return Locale.current.currency?.identifier ?? "USD"
        } else {
            return Locale.current.currencyCode ?? "USD"
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Title Header
                    HStack {
                        Text("Dashboard")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        Spacer()
                    }
                    .padding(.horizontal)

                    // Filter Picker
                    Picker("Time Range", selection: $viewModel.selectedTimeRange) {
                        ForEach(DashboardViewModel.TimeRange.allCases) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)

                    // All-time total Card
                    ZStack {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(
                                LinearGradient(
                                    colors: [Color.blue.opacity(0.8), Color.purple.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                        
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Total Expenses")
                                .font(.headline)
                                .foregroundColor(.white.opacity(0.9))
                            
                            Text(viewModel.filteredTotal, format: .currency(code: currencyCode))
                                .font(.system(size: 38, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            
                            Text(viewModel.selectedTimeRange.rawValue)
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                        }
                        .padding(25)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(.horizontal)

                    // Category breakdown chart
                    VStack(alignment: .leading, spacing: 15) {
                        Text("\(viewModel.selectedTimeRange.rawValue) Breakdown")
                            .font(.title3)
                            .fontWeight(.bold)
                            .padding(.horizontal)

                        if viewModel.categoryBreakdown.isEmpty {
                            Text("No data for this period.")
                                .foregroundColor(.secondary)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding()
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(12)
                                .padding(.horizontal)
                        } else {
                            Chart(viewModel.categoryBreakdown) { item in
                                BarMark(
                                    x: .value("Category", item.category.rawValue),
                                    y: .value("Total", item.total)
                                )
                                .foregroundStyle(by: .value("Category", item.category.rawValue))
                                .cornerRadius(5)
                            }
                            .frame(height: 220)
                            .padding()
                            .background(Color(.systemBackground))
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                            .padding(.horizontal)
                        }
                    }

                    // Recent expenses list
                    VStack(alignment: .leading, spacing: 15) {
                        HStack {
                            Text("Recent Activity")
                                .font(.title3)
                                .fontWeight(.bold)
                            Spacer()
                        }
                        .padding(.horizontal)

                        if viewModel.recentExpenses.isEmpty {
                            Text("No expenses recorded yet.")
                                .foregroundColor(.secondary)
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(12)
                                .padding(.horizontal)
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(viewModel.recentExpenses) { expense in
                                    ExpenseRow(expense: expense, currencyCode: currencyCode)
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }
                .padding(.top)
                .padding(.bottom, 30)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("") // Hidden default title
            .navigationBarHidden(true)
            .onAppear {
                viewModel.load()
            }
            .alert("Error", isPresented: Binding(get: { viewModel.lastError != nil }, set: { if !$0 { viewModel.lastError = nil } })) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.lastError ?? "Unknown error")
            }
        }
    }
}

struct ExpenseRow: View {
    let expense: Expense
    let currencyCode: String
    
    var categoryIcon: String {
        switch expense.category {
        case .food: return "fork.knife"
        case .transport: return "car.fill"
        case .shopping: return "bag.fill"
        case .bills: return "doc.text.fill"
        case .health: return "pills.fill"
        case .other: return "star.fill"
        }
    }
    
    var categoryColor: Color {
        switch expense.category {
        case .food: return .orange
        case .transport: return .blue
        case .shopping: return .pink
        case .bills: return .purple
        case .health: return .red
        case .other: return .gray
        }
    }

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(categoryColor.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: categoryIcon)
                    .foregroundColor(categoryColor)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(expense.merchant.isEmpty ? "Expense" : expense.merchant)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(expense.date, style: .date)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Text(expense.totalAmount, format: .currency(code: currencyCode))
                .font(.headline)
                .foregroundColor(.primary)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 2)
    }
}


#Preview {
    DashboardView()
}
