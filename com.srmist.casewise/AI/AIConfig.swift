import Foundation

/// Resolves the base URL for the OpenAI-compatible chat-completions endpoint
/// the app talks to for AI features (case summarisation, question generation, etc).
///
/// During development this points at a local server on the developer's own
/// machine; how/where that server is run is intentionally out of scope here.
/// A gitignored `Config.local.json` (placed anywhere under
/// `com.srmist.casewise/`) can override the port without touching source.
nonisolated enum AIConfig {
    static let defaultDevBaseURL = "http://localhost:8000/v1"

    /// Production AI endpoint. Intentionally unset until a real deployment
    /// target exists — set this before shipping a release build that needs it.
    static let productionBaseURL: String? = nil

    static var baseURL: String? {
        if let override = localConfig?["AI_BASE_URL"], !override.isEmpty {
            return override
        }
        #if DEBUG
        return defaultDevBaseURL
        #else
        return productionBaseURL
        #endif
    }

    /// Pins a specific model name when `Config.local.json` sets `AI_MODEL`. Otherwise `nil`,
    /// meaning `OpenAICompatibleChatClient` asks the server what it's serving — the model name
    /// is as machine-specific as the port, so it's never hardcoded here either.
    static var modelOverride: String? {
        let override = localConfig?["AI_MODEL"]
        return (override?.isEmpty ?? true) ? nil : override
    }

    private static var localConfig: [String: String]? {
        guard let url = Bundle.main.url(forResource: "Config.local", withExtension: "json"),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONSerialization.jsonObject(with: data) as? [String: String]
    }
}
