import Foundation

enum GeminiError: Error {
    case invalidURL
    case invalidAPIKey
    case networkError(Error)
    case invalidResponse(String)
    case decodingError(Error)
    case apiError(String)
}

struct GeminiErrorResponse: Decodable {
    struct ErrorDetail: Decodable {
        let code: Int
        let message: String
        let status: String
    }
    let error: ErrorDetail
}

struct GeminiResponse: Codable {
    struct Candidate: Codable {
        struct Content: Codable {
            struct Part: Codable {
                let text: String
            }
            let parts: [Part]
        }
        let content: Content
    }
    let candidates: [Candidate]?
}

struct ExtractedReceiptData: Codable {
    let merchantName: String
    let totalAmount: Double
    let taxAmount: Double?
    let items: [ProductItem]?
}

protocol GeminiServicing {
    func extractReceiptData(from text: String) async throws -> ExtractedReceiptData
}

final class GeminiService: GeminiServicing {
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models"
    
    func extractReceiptData(from text: String) async throws -> ExtractedReceiptData {
        guard APIKeys.geminiKey != "YOUR_GEMINI_API_KEY_HERE" else {
            throw GeminiError.invalidAPIKey
        }
        
        // Use the configurable model from APIKeys
        let endpoint = "\(baseURL)/\(APIKeys.geminiModel):generateContent"
        
        guard let url = URL(string: "\(endpoint)?key=\(APIKeys.geminiKey)") else {
            throw GeminiError.invalidURL
        }
        
        // Construct the prompt
        let prompt = """
        Analyze the following receipt text and extract the 'merchantName', 'totalAmount', 'taxAmount', and a list of 'items'.
        Return ONLY a JSON object with these keys. 
        'merchantName': The name of the store or merchant.
        'totalAmount': The total price paid as a number (double). 
        'taxAmount': The total tax paid as a number (double). Return null if not found.
        'items': An array of objects, each having:
           - 'name': content/description of the product (string)
           - 'price': price of the product (double)
        
        Receipt Text:
        \(text)
        """
        
        let requestBody: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: requestBody)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
             throw GeminiError.networkError(NSError(domain: "Invalid Response Type", code: -1))
        }

        if httpResponse.statusCode != 200 {
            // Try to parse the error message
            if let apiError = try? JSONDecoder().decode(GeminiErrorResponse.self, from: data) {
                print("Gemini API Error: \(apiError.error.message)")
                throw GeminiError.apiError(apiError.error.message)
            } else {
                let rawBody = String(data: data, encoding: .utf8) ?? "No body"
                print("Gemini API Failed (Status \(httpResponse.statusCode)): \(rawBody)")
                throw GeminiError.invalidResponse("Status \(httpResponse.statusCode): \(rawBody)")
            }
        }
        
        let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)
        guard let responseText = geminiResponse.candidates?.first?.content.parts.first?.text else {
            throw GeminiError.invalidResponse("No candidate text found in response")
        }
        
        // Sanitize response to ensure just JSON
        let cleanedJSON = cleanJSONString(responseText)
        
        guard let jsonData = cleanedJSON.data(using: String.Encoding.utf8) else {
            throw GeminiError.decodingError(NSError(domain: "Invalid JSON String", code: -1))
        }
        
        return try JSONDecoder().decode(ExtractedReceiptData.self, from: jsonData)
    }
    
    private func cleanJSONString(_ input: String) -> String {
        var cleaned = input
        if cleaned.hasPrefix("```json") {
            cleaned = String(cleaned.dropFirst(7))
        }
        if cleaned.hasPrefix("```") {
             cleaned = String(cleaned.dropFirst(3))
        }
        if cleaned.hasSuffix("```") {
            cleaned = String(cleaned.dropLast(3))
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
