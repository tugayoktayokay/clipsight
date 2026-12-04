import Foundation

public enum AppLanguage: String, CaseIterable, Codable, Sendable {
    case system
    case tr
    case en
}

public enum SecretPolicy: String, CaseIterable, Codable, Sendable {
    case off
    case redact
    case skip
}

public struct ClipSightSettings: Codable, Equatable, Sendable {
    public var language: AppLanguage
    public var secretPolicy: SecretPolicy
    public var maxHistory: Int
    public var llmEnabled: Bool
    public var llmEndpoint: String
    public var llmModel: String
    public var llmAPIKey: String
    public var autoCleanOCRWithLLM: Bool

    public init(
        language: AppLanguage = .system,
        secretPolicy: SecretPolicy = .off,
        maxHistory: Int = 150,
        llmEnabled: Bool = false,
        llmEndpoint: String = "http://localhost:11434/v1/chat/completions",
        llmModel: String = "qwen2.5:7b",
        llmAPIKey: String = "",
        autoCleanOCRWithLLM: Bool = false
    ) {
        self.language = language
        self.secretPolicy = secretPolicy
        self.maxHistory = maxHistory
        self.llmEnabled = llmEnabled
        self.llmEndpoint = llmEndpoint
        self.llmModel = llmModel
        self.llmAPIKey = llmAPIKey
        self.autoCleanOCRWithLLM = autoCleanOCRWithLLM
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.language = try c.decodeIfPresent(AppLanguage.self, forKey: .language) ?? .system
        self.secretPolicy = try c.decodeIfPresent(SecretPolicy.self, forKey: .secretPolicy) ?? .off
        self.maxHistory = try c.decodeIfPresent(Int.self, forKey: .maxHistory) ?? 150
        self.llmEnabled = try c.decodeIfPresent(Bool.self, forKey: .llmEnabled) ?? false
        self.llmEndpoint = try c.decodeIfPresent(String.self, forKey: .llmEndpoint) ?? "http://localhost:11434/v1/chat/completions"
        self.llmModel = try c.decodeIfPresent(String.self, forKey: .llmModel) ?? "qwen2.5:7b"
        self.llmAPIKey = try c.decodeIfPresent(String.self, forKey: .llmAPIKey) ?? ""
        self.autoCleanOCRWithLLM = try c.decodeIfPresent(Bool.self, forKey: .autoCleanOCRWithLLM) ?? false
    }
}

public final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "dev.tugayoktayokay.clipsight.settings.v2"
    private let useKeychain: Bool

    public init(defaults: UserDefaults = .standard, useKeychain: Bool = true) {
        self.defaults = defaults
        self.useKeychain = useKeychain
    }

    public func load() -> ClipSightSettings {
        var settings: ClipSightSettings
        if let data = defaults.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ClipSightSettings.self, from: data) {
            settings = decoded
        } else {
            settings = ClipSightSettings()
        }
        if useKeychain {
            settings.llmAPIKey = KeychainHelper.loadAPIKey()
        }
        return settings
    }

    public func save(_ settings: ClipSightSettings) {
        var toPersist = settings
        if useKeychain {
            KeychainHelper.saveAPIKey(settings.llmAPIKey)
            toPersist.llmAPIKey = ""
        }
        if let data = try? JSONEncoder().encode(toPersist) {
            defaults.set(data, forKey: key)
        }
    }
}
