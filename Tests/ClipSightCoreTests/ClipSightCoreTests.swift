import XCTest
@testable import ClipSightCore

final class ClipSightCoreTests: XCTestCase {
    func testSecretDetectorCatchesKeysJWTAndIBAN() {
        XCTAssertEqual(SecretDetector.detect(in: "export KEY=sk-proj-1234567890abcdefghij12345")?.kind, .apiKey)
        XCTAssertEqual(SecretDetector.detect(in: "token: ghp_abcdefghijklmnopqrstuvwxyz123456")?.kind, .apiKey)
        XCTAssertEqual(SecretDetector.detect(in: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJzdWIiOiIxMjM0NTY3ODkwIn0.dozjgNryP4J3jVmNHl0w5N_XgL0n3I9PlFUP0THsR8U")?.kind, .jwt)
        XCTAssertEqual(SecretDetector.detect(in: "IBAN: TR33 0006 1005 1978 6457 8413 26")?.kind, .iban)
        XCTAssertNil(SecretDetector.detect(in: "Merhaba, bugün toplantı saat 14:00'te."))
    }

    func testSecretRedactionMasksSecrets() {
        let input = "Authorization: Bearer abcdefghijklmnopqrstuvwxyz123456"
        let redacted = SecretDetector.redact(input)
        XCTAssertFalse(redacted.contains("abcdefghijklmnopqrstuvwxyz"))
        XCTAssertTrue(redacted.contains("••••••••"))
    }

    func testClipboardStoreDeduplicatesPinsAndTrims() {
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("clipsight_test_\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: tmp) }

        let store = ClipboardStore(fileURL: tmp, maxItems: 10)
        let first = store.add(text: "hello world")!
        store.togglePin(id: first.id)
        store.add(text: "second item")
        store.add(text: "hello world") // dedup should keep pin

        XCTAssertEqual(store.items.count, 2)
        XCTAssertTrue(store.items.first(where: { $0.text == "hello world" })!.isPinned)

        store.clearUnpinned()
        XCTAssertEqual(store.items.count, 1)
        XCTAssertEqual(store.items.first?.text, "hello world")
    }

    func testLLMEndpointNormalizationAndResponseParsing() throws {
        XCTAssertEqual(
            LLMClient.normalizeEndpoint("http://localhost:11434")?.absoluteString,
            "http://localhost:11434/v1/chat/completions"
        )
        XCTAssertEqual(
            LLMClient.normalizeEndpoint("http://localhost:11434/v1")?.absoluteString,
            "http://localhost:11434/v1/chat/completions"
        )
        XCTAssertEqual(
            LLMClient.normalizeEndpoint("https://api.openai.com/v1/chat/completions")?.absoluteString,
            "https://api.openai.com/v1/chat/completions"
        )
        XCTAssertNil(LLMClient.normalizeEndpoint("file:///etc/passwd"))

        let json = """
        {"choices":[{"message":{"role":"assistant","content":"  Temizlenmiş çıktı  "}}]}
        """.data(using: .utf8)!
        XCTAssertEqual(try LLMClient.parseCompletionResponse(json), "Temizlenmiş çıktı")

        XCTAssertEqual(
            LLMClient.modelsEndpoint(from: "http://localhost:11434/v1/chat/completions")?.absoluteString,
            "http://localhost:11434/v1/models"
        )
        let openaiModels = #"{"data":[{"id":"gpt-4o-mini"},{"id":"gpt-4o"}]}"#.data(using: .utf8)!
        XCTAssertEqual(LLMClient.parseModelsResponse(openaiModels), ["gpt-4o", "gpt-4o-mini"])
        let ollamaModels = #"{"models":[{"name":"qwen2.5:7b"},{"name":"llama3.2:3b"}]}"#.data(using: .utf8)!
        XCTAssertEqual(LLMClient.parseModelsResponse(ollamaModels), ["llama3.2:3b", "qwen2.5:7b"])
    }
}
