import Foundation
import Security

public enum ClipAIAction: String, CaseIterable, Sendable {
    case summarize
    case clean
    case translate
    case explain
}

public enum LLMError: Error, LocalizedError, Equatable {
    case emptyInput
    case invalidEndpoint
    case networkFailure(String)
    case invalidResponse

    public var errorDescription: String? {
        switch self {
        case .emptyInput: return "Empty input."
        case .invalidEndpoint: return "Invalid LLM endpoint URL."
        case .networkFailure(let msg): return msg
        case .invalidResponse: return "Could not parse LLM response."
        }
    }
}

public enum KeychainHelper {
    private static let service = "dev.tugayoktayokay.clipsight"
    private static let account = "llm_api_key"

    public static func saveAPIKey(_ value: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(query as CFDictionary)

        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let data = trimmed.data(using: .utf8) else { return }

        var add = query
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(add as CFDictionary, nil)
    }

    public static func loadAPIKey() -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let str = String(data: data, encoding: .utf8) else {
            return ""
        }
        return str
    }
}

public enum LLMClient {
    /// Accepts either a full `/chat/completions` URL or a base `/v1` URL.
    public static func normalizeEndpoint(_ raw: String) -> URL? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let normalized: String
        if trimmed.hasSuffix("/chat/completions") {
            normalized = trimmed
        } else if trimmed.hasSuffix("/") {
            normalized = trimmed + "chat/completions"
        } else if trimmed.hasSuffix("/v1") {
            normalized = trimmed + "/chat/completions"
        } else {
            normalized = trimmed + "/v1/chat/completions"
        }
        guard let url = URL(string: normalized),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            return nil
        }
        return url
    }

    public static func parseCompletionResponse(_ data: Data) throws -> String {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw LLMError.invalidResponse
        }
        let cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { throw LLMError.invalidResponse }
        return cleaned
    }

    public static func run(
        action: ClipAIAction,
        text: String,
        settings: ClipSightSettings
    ) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw LLMError.emptyInput }
        guard let url = normalizeEndpoint(settings.llmEndpoint) else {
            throw LLMError.invalidEndpoint
        }

        let systemPrompt: String
        switch action {
        case .summarize:
            systemPrompt = "Summarize the user's text concisely in 2-3 clear bullet points using the same language as the input. Output ONLY the summary without preamble."
        case .clean:
            systemPrompt = "Fix OCR typos, broken line breaks, and formatting issues in the user's text without changing its meaning or language. Output ONLY the cleaned text."
        case .translate:
            systemPrompt = "If the input is Turkish, translate it into natural English. Otherwise translate it into natural Turkish. Output ONLY the translation."
        case .explain:
            systemPrompt = "Explain the given code, error log, or technical snippet clearly and concisely in Turkish. Keep it brief and actionable."
        }

        let model = settings.llmModel.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload: [String: Any] = [
            "model": model.isEmpty ? "qwen2.5:7b" : model,
            "temperature": 0.2,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": trimmed]
            ]
        ]

        var req = URLRequest(url: url, timeoutInterval: 35)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let key = settings.llmAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if !key.isEmpty {
            req.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
        req.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, resp) = try await URLSession.shared.data(for: req)
        if let http = resp as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw LLMError.networkFailure("HTTP \(http.statusCode)")
        }

        return try parseCompletionResponse(data)
    }
}
