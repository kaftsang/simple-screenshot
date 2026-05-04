import AppKit
import Vision

enum OCRService {
    @MainActor
    static func recognizeText(in image: NSImage, completion: @escaping @MainActor (String) -> Void) {
        guard let cgImage = CaptureResultRenderer.cgImage(from: image) else {
            Task { @MainActor in completion("无法读取截图图片。") }
            return
        }

        DispatchQueue.global(qos: .userInitiated).async {
            let request = VNRecognizeTextRequest { request, error in
                let text: String
                if let error {
                    text = "OCR 识别失败：\(error.localizedDescription)"
                } else {
                    let observations = request.results as? [VNRecognizedTextObservation] ?? []
                    text = observations
                        .compactMap { $0.topCandidates(1).first?.string }
                        .joined(separator: "\n")
                }

                Task { @MainActor in
                    completion(text.isEmpty ? "未识别到文字。" : text)
                }
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                Task { @MainActor in
                    completion("OCR 识别失败：\(error.localizedDescription)")
                }
            }
        }
    }
}
