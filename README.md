# SmartExpenseClarifier 🧾

An intelligent iOS application built with SwiftUI that automatically parses and categorizes physical receipts. By combining Apple's powerful Vision framework for on-device OCR and Google's Gemini API for advanced natural language understanding, SmartExpenseClarifier turns photos of receipts into structured, actionable financial data.

## ✨ Features

- **Intelligent Receipt Parsing**: Uses the device camera or photo library to scan receipts.
- **On-Device OCR**: Leverages Apple's Vision framework to extract text accurately from scanned images.
- **AI-Powered Data Extraction**: Processes OCR text through the Gemini API to intelligently identify merchant names, total amounts, tax, and line-item details.
- **Expense Management**: View and modify your extracted expenses in an easy-to-read list.
- **Dashboard & Analytics**: Track your spending categories and view beautiful charts to understand where your money is going.
- **Persistent Storage**: Securely saves all parsed receipts locally using CoreData.

<br/>

## 🛠 Tech Stack

### Core Technologies
- **Platform**: iOS 16.0+ (or newer, tailored for modern Apple devices)
- **Language**: Swift
- **UI Framework**: SwiftUI

### Services & Frameworks
- **Vision (Apple)**: For highly accurate, on-device Optical Character Recognition (OCR) (`VNRecognizeTextRequest`).
- **Gemini API (Google)**: Large Language Model used to take unstructured OCR text and return a consistent JSON schema (`merchantName`, `totalAmount`, `taxAmount`, `items`).
- **CoreData**: Local database mapping into `ExpenseEntity` objects.

### Architecture
The app follows an **MVVM (Model-View-ViewModel)** architectural pattern, ensuring clean separation of concerns and testability:
- **Models**: `ExpenseEntity` (CoreData), `ExtractedReceiptData`, `TextBlock`
- **ViewModels**: `ScanViewModel`, `ExpenseListViewModel`, `DashboardViewModel`
- **Views**: `ScanView`, `ExpenseListView`, `DashboardView`
- **Services**: `OCRService`, `GeminiService`, `StorageService`, `CategorizationService`

<br/>

## 🔄 How It Works (Workflow)

1. **Scan or Import**
   The user navigates to the **Scan** tab (`ScanView`) and uses the camera to snap a receipt.
2. **Text Extraction**
   The captured image is sent to the `OCRService`, which utilizes Apple's Vision framework to extract bounding boxes and blocks of text.
3. **Data Structuring**
   The raw text is forwarded to the `GeminiService`. A tailored prompt instructs the Gemini model to identify key entities and format them as a structured JSON object.
4. **Categorization & Persistence**
   The parsed items are categorized and mapped into CoreData models (`ExpenseEntity`) by the `StorageService`.
5. **Review & Analytics**
   The user can immediately see their new expenses inside the **Expenses** tab (`ExpenseListView`) and track their total spending over time inside the **Dashboard** tab (`DashboardView`).

<br/>

## 🚀 Getting Started

### Prerequisites
- Xcode 15 or later.
- An active [Google Gemini API Key](https://aistudio.google.com/app/apikey).
- An iOS Device running iOS 16.0+ or a Simulator.

### Installation & Setup

1. **Clone the repository:**
   ```bash
   git clone <your-repository-url>
   cd SmartExpenseClarifier
   ```

2. **Open the project in Xcode:**
   ```bash
   open SmartExpenseClarifier.xcodeproj
   ```

3. **Configure the Gemini API Key:**
   Make sure to configure the `APIKeys` struct or relevant configuration file (e.g., inside `Config/` or `GeminiService.swift`) with your valid Google Gemini API key. Look for `"YOUR_GEMINI_API_KEY_HERE"` and replace it:
   ```swift
   // Example configuration
   struct APIKeys {
       static let geminiKey = "AIzaSy..."
       static let geminiModel = "gemini-1.5-flash"
   }
   ```
   *(Note: For security reasons, do not commit your real API key to version control. Consider injecting it via xcconfig or environment variables.)*

4. **Build and Run:**
   Select your preferred device or simulator at the top of the Xcode window and press `Cmd + R` to build and run the app.

## 🤝 Contributing
Contributions are always welcome. To contribute:
1. Fork the project.
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`).
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`).
4. Push to the Branch (`git push origin feature/AmazingFeature`).
5. Open a Pull Request.

## 📝 License
This project is licensed under the MIT License - see the LICENSE file for details.
