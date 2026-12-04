import Foundation

public enum SecretKind: String, Equatable, Sendable {
    case apiKey
    case jwt
    case privateKey
    case iban
    case bearerToken
}

public struct SecretDetection: Equatable, Sendable {
    public let kind: SecretKind
    public let matchedPrefix: String

    public init(kind: SecretKind, matchedPrefix: String) {
        self.kind = kind
        self.matchedPrefix = matchedPrefix
    }
}

/// Detects sensitive credentials (API keys, JWTs, private keys, TR IBANs, Bearer tokens)
/// so clipboard history never leaks secrets to disk.
public enum SecretDetector {
    private static let patterns: [(SecretKind, NSRegularExpression)] = {
        let raw: [(SecretKind, String)] = [
            (.privateKey, "-----BEGIN [A-Z ]*PRIVATE KEY-----"),
            (.apiKey, "\\b(sk-[A-Za-z0-9_\\-]{20,}|sk-proj-[A-Za-z0-9_\\-]{20,}|ghp_[A-Za-z0-9]{20,}|gho_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_\\-]{30,}|xox[baprs]-[A-Za-z0-9\\-]{16,})\\b"),
            (.jwt, "\\beyJ[A-Za-z0-9_\\-]{10,}\\.[A-Za-z0-9_\\-]{10,}\\.[A-Za-z0-9_\\-]{10,}\\b"),
            (.bearerToken, "(?i)\\bBearer\\s+[A-Za-z0-9_\\-\\.]{20,}\\b"),
            (.iban, "\\bTR\\d{2}\\s?\\d{4}\\s?\\d{4}\\s?\\d{4}\\s?\\d{4}\\s?\\d{4}\\s?\\d{2}\\b")
        ]
        return raw.compactMap { kind, pat in
            guard let rx = try? NSRegularExpression(pattern: pat, options: []) else { return nil }
            return (kind, rx)
        }
    }()

    public static func detect(in text: String) -> SecretDetection? {
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        for (kind, regex) in patterns {
            if let match = regex.firstMatch(in: text, options: [], range: range),
               let swiftRange = Range(match.range, in: text) {
                let sample = String(text[swiftRange].prefix(10))
                return SecretDetection(kind: kind, matchedPrefix: sample)
            }
        }
        return nil
    }

    public static func redact(_ text: String) -> String {
        var result = text
        for (_, regex) in patterns {
            let range = NSRange(result.startIndex..<result.endIndex, in: result)
            result = regex.stringByReplacingMatches(in: result, options: [], range: range, withTemplate: "••••••••")
        }
        return result
    }
}
