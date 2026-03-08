//
//  ExpenseDetailView.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import SwiftUI

struct ExpenseDetailView: View {
    let expense: Expense
    let onDelete: () -> Void
    @Environment(\.dismiss) private var dismiss

    private var currencyCode: String {
        if #available(iOS 16, *) {
            return Locale.current.currency?.identifier ?? "USD"
        } else {
            return Locale.current.currencyCode ?? "USD"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header Card
                VStack(spacing: 8) {
                    Text(expense.totalAmount, format: .currency(code: currencyCode))
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text(expense.merchant)
                        .font(.title2)
                        .foregroundColor(.secondary)
                    
                    HStack {
                        Image(systemName: categoryIcon)
                        Text(expense.category.rawValue)
                    }
                    .font(.subheadline)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.blue.opacity(0.1))
                    .foregroundColor(.blue)
                    .cornerRadius(20)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 30)
                .background(Color(.secondarySystemBackground))
                .cornerRadius(20)
                .padding(.horizontal)
                
                // Items List
                VStack(alignment: .leading, spacing: 16) {
                    Text("Items")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    if expense.items.isEmpty {
                        Text("No detailed items found.")
                            .foregroundColor(.secondary)
                            .italic()
                            .padding(.horizontal)
                    } else {
                        ForEach(expense.items) { item in
                            HStack {
                                Text(item.name)
                                    .font(.body)
                                Spacer()
                                Text(item.price, format: .currency(code: currencyCode))
                                    .font(.body)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.horizontal)
                            Divider().padding(.leading)
                        }
                    }
                }
                
                // Tax
                if let tax = expense.taxAmount {
                    HStack {
                        Text("Tax")
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(tax, format: .currency(code: currencyCode))
                            .foregroundColor(.primary)
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                // Date
                HStack {
                    Text("Date")
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(expense.date, style: .date)
                        .foregroundColor(.primary)
                }
                .padding()
                .background(Color(.secondarySystemBackground))
                .cornerRadius(12)
                .padding(.horizontal)
                
                Spacer()
                
                // Delete Button
                Button(role: .destructive) {
                    onDelete()
                    dismiss()
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text("Delete Expense")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .foregroundColor(.red)
                    .cornerRadius(12)
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
            .padding(.top)
        }
        .navigationBarTitleDisplayMode(.inline)
    }
    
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
}
