//
//  ParsingService.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import CoreGraphics

struct ParsedExpenseResult {
    let expense: Expense
}

protocol ParsingServicing {
    func parseExpense(from blocks: [TextBlock]) -> ParsedExpenseResult?
}

final class ParsingService: ParsingServicing {
    private let receiptParser = ReceiptParser()

    func parseExpense(from blocks: [TextBlock]) -> ParsedExpenseResult? {
        let parsed = receiptParser.parse(blocks: blocks)

        // If no line items found, we can't build a meaningful expense.
        guard !parsed.items.isEmpty else { return nil }

        let total = parsed.detectedTotal ?? parsed.items.reduce(0) { $0 + $1.price }

        // Choose dominant category across items; fallback to .other.
        var counts: [String: Int] = [:]
        for item in parsed.items {
            counts[item.category.rawValue, default: 0] += 1
        }
        let dominantCategoryRaw = counts.max(by: { $0.value < $1.value })?.key
        let category = dominantCategoryRaw.flatMap { ExpenseCategory(rawValue: $0) } ?? .other

        // Detect merchant from first line of reconstructed text
        let allLines = blocks.map { $0.text } // Simple raw blocks for now, or use parser's Reconstruction logic?
        // Actually, let's use the first few blocks sorted by Y
        let sortedBlocks = blocks.sorted { $0.frame.maxY > $1.frame.maxY } // Top to bottom (Vision Y is 0 at bottom)
        let firstLineText = sortedBlocks.first?.text ?? "Unknown Receipt"
        
        let merchant = detectMerchant(from: firstLineText) ?? firstLineText
        
        // Flatten blocks to meaningful text for storage
        let rawText = blocks.map { $0.text }.joined(separator: "\n")
        
        let expense = Expense(
            merchant: merchant,
            totalAmount: total,
            category: category,
            rawText: rawText
        )

        return ParsedExpenseResult(expense: expense)
    }
    private func detectMerchant(from text: String) -> String? {
        let lower = text.lowercased()
        let knownMerchants = [
            "starbucks", "mcdonald", "kfc", "walmart", "target", "costco",
            "uber", "lyft", "shell", "7-eleven", "walgreens", "cvs",
            "subway", "dominos", "pizza hut", "burger king", "wendy's",
            "taco bell", "dunkin", "home depot", "lowe's", "best buy",
            "apple", "amazon", "whole foods", "trader joe's"
        ]
        
        for merchant in knownMerchants {
            if lower.contains(merchant) {
                return merchant.capitalized
            }
        }
        return nil
    }
}

