//
//  ScanView.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import SwiftUI
import Combine
import PhotosUI
import UIKit

struct ScanView: View {
    @StateObject private var viewModel = ScanViewModel()
    @State private var selectedItem: PhotosPickerItem?
    @State private var showCamera: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                // Header
                Text("Scan Receipt")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .padding(.top, 10)

                if let image = viewModel.selectedImage {
                    // Image Preview Area
                    ZStack {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 350)
                            .cornerRadius(16)
                            .shadow(radius: 5)
                            
                        // Close/Dismiss Button for image? Maybe just rely on "Delete/Retake"
                        if !viewModel.extractedText.isEmpty {
                            // Overlay gradient for text contrast if needed, but text is below
                        }
                    }
                    .padding(.horizontal)
                    
                    ScrollView {
                        VStack(spacing: 16) {
                            if !viewModel.extractedText.isEmpty {
                                // Result Card
                                VStack(alignment: .leading, spacing: 12) {
                                    HStack {
                                        Image(systemName: "text.viewfinder")
                                            .foregroundColor(.accentColor)
                                        Text("Extracted Details")
                                            .font(.headline)
                                    }
                                    
                                    Divider()
                                    
                                    Text(viewModel.extractedText)
                                        .font(.system(.body, design: .monospaced))
                                        .foregroundColor(.secondary)
                                        .padding(8)
                                        .background(Color(.secondarySystemBackground))
                                        .cornerRadius(8)
                                    
                                    if let expense = viewModel.pendingExpense {
                                        Divider()
                                        HStack {
                                            Text("Detected Total")
                                                .font(.subheadline)
                                                .foregroundColor(.secondary)
                                            Spacer()
                                            Text(expense.totalAmount, format: .currency(code: "PKR"))
                                                .font(.title3)
                                                .fontWeight(.bold)
                                                .foregroundColor(.green)
                                        }
                                    } else {
                                        Divider()
                                        Text("Wait for a while. We are calculating total...")
                                        Text("Make sure you have an active internet connection for better results.x")
                                    }
                                }
                                .padding()
                                .background(Color(.systemBackground))
                                .cornerRadius(16)
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                                .padding(.horizontal)
                            }
                        }
                    }

                    // Action Buttons
                    if viewModel.extractedText.isEmpty {
                        Button {
                            viewModel.processCurrentImage()
                        } label: {
                            if viewModel.isProcessing {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text("Process Receipt")
                                    .fontWeight(.bold)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .padding()
                        .background(Color.blue) // Use explicit Blue or Accent
                        .foregroundColor(.white)
                        .cornerRadius(16)
                        .shadow(color: .blue.opacity(0.3), radius: 5, x: 0, y: 3)
                        .padding(.horizontal)
                        .padding(.bottom)
                        .disabled(viewModel.isProcessing)
                    } else {
                        HStack(spacing: 16) {
                            Button {
                                viewModel.reset()
                            } label: {
                                Label("Retake", systemImage: "trash")
                                    .fontWeight(.semibold)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .foregroundColor(.red)
                            .cornerRadius(16)
                            
                            Button {
                                viewModel.saveExpense()
                            } label: {
                                Label("Save", systemImage: "checkmark")
                                    .fontWeight(.bold)
                                    .frame(maxWidth: .infinity)
                            }
                            .padding()
                            .background(Color.green)
                            .foregroundColor(.white)
                            .cornerRadius(16)
                            .shadow(color: .green.opacity(0.3), radius: 5, x: 0, y: 3)
                        }
                        .padding(.horizontal)
                        .padding(.bottom)
                    }
                } else {
                    // Empty State
                    Spacer()
                    
                    VStack(spacing: 24) {
                        ZStack {
                            Circle()
                                .fill(Color.blue.opacity(0.1))
                                .frame(width: 120, height: 120)
                            
                            Image(systemName: "camera.viewfinder")
                                .font(.system(size: 50))
                                .foregroundColor(.blue)
                        }
                        
                        VStack(spacing: 8) {
                            Text("No Receipt Selected")
                                .font(.title2)
                                .fontWeight(.bold)
                            
                            Text("Capture or upload a receipt to automatically extract expense details.")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                        }
                        
                        // Selection Buttons
                        HStack(spacing: 20) {
                            PhotosPicker(selection: $selectedItem, matching: .images) {
                                VStack {
                                    Image(systemName: "photo.on.rectangle")
                                        .font(.title2)
                                    Text("Gallery")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                }
                                .frame(width: 80, height: 80)
                                .background(Color(.secondarySystemBackground))
                                .cornerRadius(16)
                            }
                            .buttonStyle(.plain) // Important for PhotosPicker in some contexts
                            
                            Button {
                                showCamera = true
                            } label: {
                                VStack {
                                    Image(systemName: "camera.fill")
                                        .font(.title2)
                                    Text("Camera")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                }
                                .frame(width: 100, height: 100)
                                .background(Color.blue)
                                .foregroundColor(.white)
                                .clipShape(Circle())
                                .shadow(color: .blue.opacity(0.3), radius: 8, x: 0, y: 4)
                            }
                        }
                        .padding(.top, 20)
                    }
                    
                    Spacer()
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("") 
            .navigationBarHidden(true)
            .sheet(isPresented: $showCamera) {
                CameraView { image in
                    viewModel.setImage(image)
                    showCamera = false
                }
            }
            .alert("Error", isPresented: Binding(get: { viewModel.lastError != nil }, set: { if !$0 { viewModel.lastError = nil } })) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.lastError ?? "Unknown error")
            }
            .onChange(of: selectedItem) { newItem in
                guard let newItem else { return }
                Task {
                    if let data = try? await newItem.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        viewModel.setImage(image)
                    }
                }
            }
        }
    }
}

#Preview {
    ScanView()
}

