//
//  OCRService.swift
//  SmartExpenseClarifier
//
//  Created by AI on 28/1/2026.
//

import Foundation
import Vision
import UIKit

protocol OCRServicing {
    func extractText(from image: UIImage) async throws -> [TextBlock]
}

final class OCRService: OCRServicing {
    enum OCRServiceError: Error {
        case cgImageMissing
        case recognitionFailed
    }

    func extractText(from image: UIImage) async throws -> [TextBlock] {
        guard let cgImage = image.cgImage else {
            throw OCRServiceError.cgImageMissing
        }

        return try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<[TextBlock], Error>) in
            var hasResumed = false
            let lock = NSLock()

            func resumeOnce(with result: Result<[TextBlock], Error>) {
                lock.lock()
                defer { lock.unlock() }
                guard !hasResumed else { return }
                hasResumed = true

                switch result {
                case .success(let value):
                    continuation.resume(returning: value)
                case .failure(let error):
                    continuation.resume(throwing: error)
                }
            }

            let request = VNRecognizeTextRequest { request, error in
                if let error = error {
                    resumeOnce(with: .failure(error))
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    resumeOnce(with: .failure(OCRServiceError.recognitionFailed))
                    return
                }

                let blocks: [TextBlock] = observations.compactMap { observation in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    // boundingBox is typically bottom-left origin in Vision, normalized 0-1
                    return TextBlock(text: candidate.string, frame: observation.boundingBox)
                }

                resumeOnce(with: .success(blocks))
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    try handler.perform([request])
                } catch {
                    resumeOnce(with: .failure(error))
                }
            }
        }
    }
}

