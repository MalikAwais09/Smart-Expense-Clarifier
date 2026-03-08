//
//  ReceiptParser.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import CoreGraphics



/// Keyword-based parser that extracts line items, prices, a detected total,
/// and classifies items into high-level expense categories.
final class ReceiptParser {

    func parse(blocks: [TextBlock]) -> ParsedReceipt {
        // 1. Reconstruct lines for item extraction (legacy logic, but robust enough for items)
        let lines = reconstructLines(from: blocks)
        
        // 2. Extract items using line-based logic
        var items: [ParsedItem] = []
        for line in lines {
            if let amount = extractAmount(from: line) {
                // simple heuristic for item lines: usually have text + price
                let name = extractItemName(from: line, amount: amount)
                let category = classifyItem(name: name)
                
                // Filter out likely total lines from being added as items
                if !containsTotalKeyword(line: line) {
                    items.append(ParsedItem(name: name, price: amount, category: category))
                }
            }
        }

        // 3. Detect Total using SPATIAL logic
        let detectedTotal = detectTotalSpatially(blocks: blocks)
        
        return ParsedReceipt(items: items, detectedTotal: detectedTotal)
    }

    // MARK: - Spatial Total Detection for "AI" Accuracy

    private func detectTotalSpatially(blocks: [TextBlock]) -> Double? {
        // 1. Find all blocks that contain "Total", "Subtotal", etc.
        let totalLabels = blocks.filter { containsTotalKeyword(line: $0.text) }
        
        var bestTotal: Double? = nil
        var minDistance: CGFloat = .greatestFiniteMagnitude

        for label in totalLabels {
            // Define areas of interest relative to the label (Normalized coords: 0,0 is Bottom-Left)
            // "Total" is usually to the Left of the price (Same Y, Higher X)
            // Or "Total" is Top of the price (Higher Y, Similar X) - rare but possible
            
            // Vision Coords: (0,0) bottom-left, (1,1) top-right.
            // Text is horizontal.
            // Same line = similar Y.
            // Price to right = higher X.
            
            let labelCenterY = label.frame.midY
            let labelHeight = label.frame.height
            
            for candidate in blocks {
                guard candidate.text != label.text else { continue }
                
                // Only consider blocks that look like prices
                guard let amount = extractAmount(from: candidate.text) else { continue }

                // Check spatial relationship
                
                // 1. Inline (to the right)
                let isInline = abs(candidate.frame.midY - labelCenterY) < (labelHeight * 0.5)
                let isToTheRight = candidate.frame.minX > label.frame.minX
                
                // 2. Below (next line)
                // In Vision, lower Y is "below"
                let isBelow = (label.frame.minY - candidate.frame.maxY) < (labelHeight * 2.0) && (label.frame.minY > candidate.frame.maxY)
                
                // Calculate "Visual Distance"
                var distance: CGFloat = .greatestFiniteMagnitude
                
                if isInline && isToTheRight {
                    // Distance is horizontal gap
                    distance = candidate.frame.minX - label.frame.maxX
                } else if isBelow {
                    // Distance is vertical gap + horizontal offset penalty
                    let vertDist = label.frame.minY - candidate.frame.maxY
                    let horizDist = abs(candidate.frame.minX - label.frame.minX)
                    distance = vertDist + (horizDist * 0.5) // penalty for being far horizontally
                }
                
                // If this candidate is valid and closer than previous best
                if distance < minDistance && distance > -0.05 { // -0.05 tolerance for slight overlap
                    minDistance = distance
                    bestTotal = amount
                }
            }
        }
        
        return bestTotal
    }

    // MARK: - Line Reconstruction

    private func reconstructLines(from blocks: [TextBlock]) -> [String] {
        // Sort by Y (Top to Bottom -> Descending Y in Vision usually, 
        // but let's check standard Vision behavior. 
        // Actually standard Vision 'y' is 0 at bottom. So Top is 1.0.
        // So correct sort is Descending Y.
        let sortedBlocks = blocks.sorted { $0.frame.maxY > $1.frame.maxY }
        
        var lines: [String] = []
        var currentLineBlocks: [TextBlock] = []
        
        for block in sortedBlocks {
            if let last = currentLineBlocks.last {
                // Check if on same line (vertical overlap)
                let verticalOverlap = min(last.frame.maxY, block.frame.maxY) - max(last.frame.minY, block.frame.minY)
                let lineHeight = min(last.frame.height, block.frame.height)
                
                if verticalOverlap > (lineHeight * 0.5) {
                    // Same line
                    currentLineBlocks.append(block)
                } else {
                    // New line
                    lines.append(constructString(from: currentLineBlocks))
                    currentLineBlocks = [block]
                }
            } else {
                currentLineBlocks = [block]
            }
        }
        
        if !currentLineBlocks.isEmpty {
            lines.append(constructString(from: currentLineBlocks))
        }
        
        return lines
    }
    
    private func constructString(from lineBlocks: [TextBlock]) -> String {
        // Sort left to right
        let sorted = lineBlocks.sorted { $0.frame.minX < $1.frame.minX }
        return sorted.map { $0.text }.joined(separator: " ")
    }

    // MARK: - Helpers (Legacy Logic Adapted)

    private func extractAmount(from line: String) -> Double? {
        // 1. Sanitize: Remove common date formats to prevent years from being picked as prices.
        // Matches: dd/mm/yyyy, mm.dd.yyyy, yyyy-mm-dd (with - . / separators)
        let datePattern = #"\b\d{1,4}[-./]\d{1,2}[-./]\d{1,4}\b"# 
        let mutableLine = NSMutableString(string: line)
        
        if let regex = try? NSRegularExpression(pattern: datePattern, options: []) {
            regex.replaceMatches(in: mutableLine, options: [], range: NSRange(location: 0, length: mutableLine.length), withTemplate: "")
        }
        
        let sanitizedLine = String(mutableLine)

        // 2. Look for the last number like 12.34 or 12 in the *sanitized* line
        // Updated Pattern: handle currency symbols optionally
        let pattern = #"(\d{1,3}(,\d{3})*(\.\d{1,2})?|\d+(\.\d{1,2})?)"#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else { return nil }

        let nsLine = sanitizedLine as NSString
        let matches = regex.matches(in: sanitizedLine, options: [], range: NSRange(location: 0, length: nsLine.length))

        guard let last = matches.last else { return nil }
        // Clean up match (remove commas)
        let amountString = nsLine.substring(with: last.range).replacingOccurrences(of: ",", with: "")
        
        // Filter out simple years like "2024" if they appear alone? 
        // The date sanitizer handles "20/01/2026", but "2026" alone is tricky.
        // However, with Spatial Logic, we prioritize numbers NEXT to "Total", so "2026" at header shouldn't be picked.
        
        return Double(amountString)
    }

    private func containsTotalKeyword(line: String) -> Bool {
        let lower = line.lowercased()
        return lower.contains("total") ||
               lower.contains("sub total") ||
               lower.contains("subtotal") ||
               lower.contains("balance") ||
               lower.contains("amount due")
    }

    private func extractItemName(from line: String, amount: Double) -> String {
        // Naive: remove the amount string from the line and trim
        let amountString = String(format: "%.2f", amount)
        let intAmountString = String(format: "%.0f", amount)

        if let range = line.range(of: amountString) {
            let namePart = String(line[..<range.lowerBound])
            return namePart.trimmingCharacters(in: .whitespacesAndNewlines)
        } else if let range = line.range(of: intAmountString) {
            let namePart = String(line[..<range.lowerBound])
            return namePart.trimmingCharacters(in: .whitespacesAndNewlines)
        } else {
            return line.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    // MARK: - Classification (Unchanged)

    private func classifyItem(name: String) -> ExpenseCategory {
        let lower = name.lowercased()

        // Food
        let foodKeywords = [
            "burger", "pizza", "coffee", "tea", "sandwich", "meal", "restaurant",
            "cafe", "bar", "drink", "beverage", "fries", "salad", "kfc",
            "mcdonald", "starbucks"
        ]

        // Transport
        let transportKeywords = [
            "uber", "lyft", "taxi", "bus", "train", "subway", "metro", "fuel",
            "gas", "petrol", "diesel", "parking", "toll", "flight", "airlines",
            "ticket"
        ]

        // Shopping
        let shoppingKeywords = [
            "clothes", "shirt", "pants", "shoes", "store", "mall", "amazon",
            "walmart", "target", "ikea", "electronics", "laptop", "phone",
            "headphones", "grocery", "supermarket"
        ]

        // Bills
        let billsKeywords = [
            "electric", "electricity", "water", "gas bill", "internet", "wifi",
            "phone bill", "mobile", "rent", "mortgage", "insurance", "utility",
            "subscription", "netflix", "spotify"
        ]
        
        // Health (Added from feedback)
        let healthKeywords = [
            "pharmacy", "doctor", "hospital", "medicine", "drug", "cvs", "walgreens",
            "dental", "clinic"
        ]

        if containsAnyKeyword(lower, in: foodKeywords) {
            return .food
        } else if containsAnyKeyword(lower, in: transportKeywords) {
            return .transport
        } else if containsAnyKeyword(lower, in: shoppingKeywords) {
            return .shopping
        } else if containsAnyKeyword(lower, in: billsKeywords) {
            return .bills
        } else if containsAnyKeyword(lower, in: healthKeywords) {
            return .health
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
}

