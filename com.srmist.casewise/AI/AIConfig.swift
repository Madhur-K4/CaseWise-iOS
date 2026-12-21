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
        if let override = localOverrideBaseURL, !override.isEmpty {
            return override
        }
        #if DEBUG
        return defaultDevBaseURL
        #else
        return productionBaseURL
        #endif
    }

    private static var localOverrideBaseURL: String? {
        guard let url = Bundle.main.url(forResource: "Config.local", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: String] else {
            return nil
        }
        return json["AI_BASE_URL"]
    }
}
