import Foundation
import Vision
import CoreGraphics
import ImageIO

public enum VisionOCRError: Error, LocalizedError {
    case invalidImage
    case noTextFound

    public var errorDescription: String? {
        switch self {
        case .invalidImage: return "Image could not be decoded."
        case .noTextFound: return "No recognizable text found."
        }
    }
}

/// 100% offline Apple Vision OCR engine (Turkish + English).
public enum VisionOCREngine {
    public static func recognizeText(fromImageURL url: URL, languages: [String] = ["tr-TR", "en-US"]) throws -> String {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            throw VisionOCRError.invalidImage
        }
        return try recognizeText(from: cgImage, languages: languages)
    }

    public static func recognizeText(from cgImage: CGImage, languages: [String] = ["tr-TR", "en-US"]) throws -> String {
        var lines: [String] = []
        var requestError: Error?

        let request = VNRecognizeTextRequest { req, err in
            if let err = err {
                requestError = err
                return
            }
            let observations = req.results as? [VNRecognizedTextObservation] ?? []
            lines = observations.compactMap { $0.topCandidates(1).first?.string }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.recognitionLanguages = languages

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try handler.perform([request])

        if let err = requestError {
            throw err
        }

        let joined = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !joined.isEmpty else {
            throw VisionOCRError.noTextFound
        }
        return joined
    }
}
