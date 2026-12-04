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

    public init(
        language: AppLanguage = .system,
        secretPolicy: SecretPolicy = .off,
        maxHistory: Int = 150
    ) {
        self.language = language
        self.secretPolicy = secretPolicy
        self.maxHistory = maxHistory
    }
}

public final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "dev.tugayoktayokay.clipsight.settings.v2"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> ClipSightSettings {
        guard let data = defaults.data(forKey: key),
              let decoded = try? JSONDecoder().decode(ClipSightSettings.self, from: data) else {
            return ClipSightSettings()
        }
        return decoded
    }

    public func save(_ settings: ClipSightSettings) {
        if let data = try? JSONEncoder().encode(settings) {
            defaults.set(data, forKey: key)
        }
    }
}
