import Foundation
import CoreGraphics

struct TextBlock: Codable {
    let text: String
    let frame: CGRect // Normalized 0-1 coord space from Vision
}

struct ParsedReceipt {
    let items: [ParsedItem]
    let detectedTotal: Double?
}

struct ParsedItem {
    let name: String
    let price: Double
    let category: ExpenseCategory
}
