//
//  ScanViewModel.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import Combine
import SwiftUI
import UIKit

@MainActor
final class ScanViewModel: ObservableObject {
    @Published var isProcessing: Bool = false
    @Published var extractedText: String = ""
    @Published var lastError: String?
    @Published var selectedImage: UIImage?

    @Published var pendingExpense: Expense?
    @Published var isSaved: Bool = false

    private let ocrService: OCRServicing
    private let parsingService: ParsingServicing
    private let categorizationService: CategorizationServicing
    private let storageService: StorageServicing
    private let geminiService: GeminiServicing

    init(
        ocrService: OCRServicing = OCRService(),
        parsingService: ParsingServicing = ParsingService(),
        categorizationService: CategorizationServicing = CategorizationService(),
        storageService: StorageServicing = StorageService(),
        geminiService: GeminiServicing = GeminiService()
    ) {
        self.ocrService = ocrService
        self.parsingService = parsingService
        self.categorizationService = categorizationService
        self.storageService = storageService
        self.geminiService = geminiService
    }

    func setImage(_ image: UIImage) {
        self.selectedImage = image
        self.extractedText = ""
        self.lastError = nil
        self.pendingExpense = nil
        self.isSaved = false
    }

    func reset() {
        self.selectedImage = nil
        self.extractedText = ""
        self.lastError = nil
        self.pendingExpense = nil
        self.isSaved = false
    }

    func saveExpense() {
        guard let expense = pendingExpense else { return }
        do {
            try storageService.save(expense: expense)
            self.isSaved = true
            reset()
        } catch {
            lastError = "Failed to save expense: \(error.localizedDescription)"
        }
    }

    func processCurrentImage() {
        guard let image = selectedImage else { return }
        Task {
            await processImage(image)
        }
    }

    private func processImage(_ image: UIImage) async {
        isProcessing = true
        defer { isProcessing = false }
        lastError = nil

        do {
            // Updated: OCR now returns [TextBlock]
            let blocks = try await ocrService.extractText(from: image)
            
            // Reconstruct text for display/Gemini
            let sortedBlocks = blocks.sorted { $0.frame.midY > $1.frame.midY }
            let fullText = sortedBlocks.map { $0.text }.joined(separator: "\n")
            extractedText = fullText

            // Attempt Gemini Parsing first
            if APIKeys.geminiKey != "YOUR_GEMINI_API_KEY_HERE" {
                do {
                    let geminiData = try await geminiService.extractReceiptData(from: fullText)
                    
                    let categorized = Expense(
                        merchant: geminiData.merchantName,
                        totalAmount: geminiData.totalAmount,
                        // Still use local heuristic for category or we could ask Gemini too (future)
                        category: categorizationService.categorize(expense: Expense(merchant: geminiData.merchantName, totalAmount: geminiData.totalAmount, category: .other, rawText: fullText)),
                        rawText: fullText,
                        items: geminiData.items ?? [],
                        taxAmount: geminiData.taxAmount
                    )
                    self.pendingExpense = categorized
                    return
                } catch {
                    print("Gemini Parsing failed: \(error). Falling back to local.")
                    // Fallback to local if Gemini fails
                }
            }

            // Fallback: Local ParsingService
            guard let parsed = parsingService.parseExpense(from: blocks) else {
                lastError = "Failed to parse expense from receipt."
                return
            }

            let categorized = Expense(
                id: parsed.expense.id,
                date: parsed.expense.date,
                merchant: parsed.expense.merchant,
                totalAmount: parsed.expense.totalAmount,
                category: categorizationService.categorize(expense: parsed.expense),
                rawText: parsed.expense.rawText
            )
            
            self.pendingExpense = categorized
        } catch {
            lastError = "Processing failed: \(error.localizedDescription)"
        }
    }
}

