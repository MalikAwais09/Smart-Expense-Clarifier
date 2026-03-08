//
//  CameraView.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import SwiftUI
import Combine
import AVFoundation
import UIKit

struct CameraView: View {
    /// Called with captured image
    let onImageCaptured: (UIImage) -> Void

    @StateObject private var cameraModel: CameraViewModel
    @State private var isProcessing: Bool
    @State private var errorMessage: String?

    init(onImageCaptured: @escaping (UIImage) -> Void) {
        self._cameraModel = StateObject(wrappedValue: CameraViewModel())
        self._isProcessing = State(initialValue: false)
        self._errorMessage = State(initialValue: nil)
        self.onImageCaptured = onImageCaptured
    }

    var body: some View {
        ZStack {
            CameraPreview(session: cameraModel.session)
                .ignoresSafeArea()

            VStack {
                Spacer()



                HStack {
                    Spacer()

                    Button {
                        captureAndRecognize()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.3))
                                .frame(width: 80, height: 80)
                            Circle()
                                .fill(Color.white)
                                .frame(width: 60, height: 60)
                        }
                    }
                    .padding()
                    .disabled(isProcessing)

                    Spacer()
                }
            }

            if isProcessing {
                Color.black.opacity(0.4)
                    .ignoresSafeArea()
                ProgressView("Processing…")
                    .padding()
                    .background(.ultraThinMaterial)
                    .cornerRadius(12)
            }
        }
        .onAppear {
            cameraModel.configure()
        }
        .alert("Error", isPresented: Binding(get: { errorMessage != nil }, set: { if !$0 { errorMessage = nil } })) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage ?? "Unknown error")
        }
    }

    private func captureAndRecognize() {
        errorMessage = nil
        isProcessing = true

        cameraModel.capturePhoto { result in
            Task { @MainActor [weak cameraModel] in
                _ = cameraModel // Keep reference alive
                isProcessing = false
                switch result {
                case .failure(let error):
                    errorMessage = "Capture failed: \(error.localizedDescription)"
                case .success(let image):
                    onImageCaptured(image)
                }
            }
        }
    }
}

// MARK: - Camera View Model

final class CameraViewModel: NSObject, ObservableObject {
    let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "CameraSessionQueue")

    private var photoOutput = AVCapturePhotoOutput()
    private var captureCompletion: ((Result<UIImage, Error>) -> Void)?

    func configure() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            self.session.beginConfiguration()
            self.session.sessionPreset = .photo

            // Input
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                  let input = try? AVCaptureDeviceInput(device: device),
                  self.session.canAddInput(input) else {
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)

            // Output
            guard self.session.canAddOutput(self.photoOutput) else {
                self.session.commitConfiguration()
                return
            }
            self.session.addOutput(self.photoOutput)

            // Use maxPhotoDimensions for iOS 16+, fallback for older
            if #available(iOS 16.0, *) {
                if let maxDimension = device.activeFormat.supportedMaxPhotoDimensions.last {
                    self.photoOutput.maxPhotoDimensions = maxDimension
                }
            } else {
                self.photoOutput.isHighResolutionCaptureEnabled = true
            }

            self.session.commitConfiguration()
            self.session.startRunning()
        }
    }

    func capturePhoto(completion: @escaping (Result<UIImage, Error>) -> Void) {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }

            self.captureCompletion = completion

            let settings = AVCapturePhotoSettings()
            if self.photoOutput.supportedFlashModes.contains(.auto) {
                settings.flashMode = .auto
            }
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }
}

extension CameraViewModel: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let error = error {
            captureCompletion?(.failure(error))
            captureCompletion = nil
            return
        }

        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            captureCompletion?(.failure(NSError(domain: "CameraViewModel",
                                                code: -1,
                                                userInfo: [NSLocalizedDescriptionKey: "Failed to create image from data"])))
            captureCompletion = nil
            return
        }

        captureCompletion?(.success(image))
        captureCompletion = nil
    }
}

// MARK: - Camera Preview

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }

    func updateUIView(_ uiView: PreviewView, context: Context) {}
}

final class PreviewView: UIView {
    override class var layerClass: AnyClass {
        AVCaptureVideoPreviewLayer.self
    }

    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        // swiftlint:disable:next force_cast
        return layer as! AVCaptureVideoPreviewLayer
    }
}

