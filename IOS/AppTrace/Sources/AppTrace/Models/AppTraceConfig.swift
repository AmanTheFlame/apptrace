import Foundation

/// Runtime configuration for AppTrace inspection, redaction, and alert behavior.
public struct AppTraceConfig: Sendable, Equatable {
    public var enabled: Bool
    public var maxLogs: Int
    public var maxBodyLength: Int
    public var anrThresholdMs: Int64
    public var vibrateOnCrashOrAnr: Bool
    public var redactedHeaders: Set<String>
    public var appDomains: Set<String>
    public var persistMockRules: Bool
    public var persistCapturedData: Bool
    public var autoSwizzleURLSession: Bool
    public var autoTrackViewControllers: Bool

    public init(
        enabled: Bool = true,
        maxLogs: Int = AppTraceConstants.defaultMaxLogs,
        maxBodyLength: Int = AppTraceConstants.defaultMaxBodyLength,
        anrThresholdMs: Int64 = AppTraceConstants.defaultAnrThresholdMs,
        vibrateOnCrashOrAnr: Bool = true,
        redactedHeaders: Set<String> = AppTraceConstants.defaultRedactedHeaders,
        appDomains: Set<String> = [],
        persistMockRules: Bool = true,
        persistCapturedData: Bool = true,
        autoSwizzleURLSession: Bool = true,
        autoTrackViewControllers: Bool = true
    ) {
        self.enabled = enabled
        self.maxLogs = maxLogs
        self.maxBodyLength = maxBodyLength
        self.anrThresholdMs = anrThresholdMs
        self.vibrateOnCrashOrAnr = vibrateOnCrashOrAnr
        self.redactedHeaders = redactedHeaders
        self.appDomains = appDomains
        self.persistMockRules = persistMockRules
        self.persistCapturedData = persistCapturedData
        self.autoSwizzleURLSession = autoSwizzleURLSession
        self.autoTrackViewControllers = autoTrackViewControllers
    }

    /// Returns a copy of `headers` with sensitive keys masked case-insensitively.
    public func sanitizeHeaders(_ headers: [String: String]) -> [String: String] {
        HeaderRedactor.redact(headers, keysToRedact: redactedHeaders)
    }

    /// Truncates `body` cleanly if it exceeds `maxBodyLength`.
    public func sanitizeBody(_ body: String?) -> String? {
        guard let body else { return nil }
        guard maxBodyLength > 0, body.count > maxBodyLength else { return body }
        let idx = body.index(body.startIndex, offsetBy: maxBodyLength)
        return "\(body[..<idx])\n\n… [Truncated at \(maxBodyLength) chars]"
    }
}

/// Case-insensitive header redaction helper shared across UI, search, copy, share, cURL, and HAR export.
public enum HeaderRedactor {
    public static func redact(
        _ headers: [String: String],
        keysToRedact: Set<String>,
        placeholder: String = AppTraceConstants.redactedPlaceholder
    ) -> [String: String] {
        guard !keysToRedact.isEmpty else { return headers }
        let lowered = Set(keysToRedact.map { $0.lowercased() })
        var result: [String: String] = [:]
        result.reserveCapacity(headers.count)
        for (key, value) in headers {
            result[key] = lowered.contains(key.lowercased()) ? placeholder : value
        }
        return result
    }
}
