import Foundation


// MARK: - NetworkLog

/// Immutable snapshot of a captured HTTP transaction.
public struct NetworkLog: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let method: String
    public let url: String
    public let requestTimeMillis: Int64
    public let responseTimeMillis: Int64?
    public let durationMs: Int64?
    public let statusCode: Int?
    public let statusMessage: String?
    public let requestHeaders: [String: String]
    public let responseHeaders: [String: String]
    public let requestBody: String?
    public let responseBody: String?
    public let requestSizeBytes: Int64
    public let responseSizeBytes: Int64
    public let error: String?
    public let protocolName: String?
    public let contentType: String?
    public let isMocked: Bool
    public let mockRuleId: String?
    public let isCached: Bool

    public init(
        id: String = UUID().uuidString,
        method: String,
        url: String,
        requestTimeMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        responseTimeMillis: Int64? = nil,
        durationMs: Int64? = nil,
        statusCode: Int? = nil,
        statusMessage: String? = nil,
        requestHeaders: [String: String] = [:],
        responseHeaders: [String: String] = [:],
        requestBody: String? = nil,
        responseBody: String? = nil,
        requestSizeBytes: Int64 = 0,
        responseSizeBytes: Int64 = 0,
        error: String? = nil,
        protocolName: String? = "HTTP/1.1",
        contentType: String? = nil,
        isMocked: Bool = false,
        mockRuleId: String? = nil,
        isCached: Bool = false
    ) {
        self.id = id
        self.method = method.uppercased()
        self.url = url
        self.requestTimeMillis = requestTimeMillis
        self.responseTimeMillis = responseTimeMillis
        self.durationMs = durationMs
        self.statusCode = statusCode
        self.statusMessage = statusMessage
        self.requestHeaders = requestHeaders
        self.responseHeaders = responseHeaders
        self.requestBody = requestBody
        self.responseBody = responseBody
        self.requestSizeBytes = requestSizeBytes
        self.responseSizeBytes = responseSizeBytes
        self.error = error
        self.protocolName = protocolName
        self.contentType = contentType
        self.isMocked = isMocked
        self.mockRuleId = mockRuleId
        self.isCached = isCached
    }

    public var host: String { URL(string: url)?.host ?? "" }

    public var isHttps: Bool { url.lowercased().hasPrefix("https://") }

    public var path: String {
        guard let components = URLComponents(string: url) else { return url }
        let pathPart = components.percentEncodedPath.isEmpty ? "/" : components.percentEncodedPath
        if let query = components.percentEncodedQuery, !query.isEmpty {
            return "\(pathPart)?\(query)"
        }
        return pathPart
    }

    public var normalizedGroupKey: String {
        let basePath = URLComponents(string: url)?.path ?? path
        return "\(method.uppercased()) \(basePath.isEmpty ? "/" : basePath)"
    }

    public var isSuccess: Bool {
        guard error == nil, let code = statusCode else { return false }
        return (200...299).contains(code)
    }

    public var isClientError: Bool {
        guard let code = statusCode else { return false }
        return (400...499).contains(code)
    }

    public var isServerOrNetworkError: Bool {
        error != nil || (statusCode.map { $0 >= 500 } ?? false)
    }

    /// Returns a copy with sensitive headers masked when `enabled` is true (live toggle).
    public func redacted(
        enabled: Bool,
        keysToRedact: Set<String> = AppTraceConstants.defaultRedactedHeaders
    ) -> NetworkLog {
        guard enabled, !keysToRedact.isEmpty else { return self }
        return NetworkLog(
            id: id,
            method: method,
            url: url,
            requestTimeMillis: requestTimeMillis,
            responseTimeMillis: responseTimeMillis,
            durationMs: durationMs,
            statusCode: statusCode,
            statusMessage: statusMessage,
            requestHeaders: HeaderRedactor.redact(requestHeaders, keysToRedact: keysToRedact),
            responseHeaders: HeaderRedactor.redact(responseHeaders, keysToRedact: keysToRedact),
            requestBody: requestBody,
            responseBody: responseBody,
            requestSizeBytes: requestSizeBytes,
            responseSizeBytes: responseSizeBytes,
            error: error,
            protocolName: protocolName,
            contentType: contentType,
            isMocked: isMocked,
            mockRuleId: mockRuleId,
            isCached: isCached
        )
    }

    public func toCurl() -> String {
        CurlFormatter.format(method: method, url: url, headers: requestHeaders, body: requestBody)
    }

    public func toShareText() -> String {
        var lines: [String] = []
        lines.append("\(method) \(url)")
        let status = statusCode.map(String.init) ?? (error != nil ? "ERR" : "PENDING")
        lines.append("Status: \(status) \(statusMessage ?? "")".trimmingCharacters(in: .whitespaces))
        if let durationMs { lines.append("Duration: \(durationMs) ms") }
        if isMocked { lines.append("Mocked: true") }
        if !requestHeaders.isEmpty {
            lines.append("\n--- Request Headers ---")
            for (k, v) in requestHeaders.sorted(by: { $0.key < $1.key }) { lines.append("\(k): \(v)") }
        }
        if let requestBody, !requestBody.isEmpty {
            lines.append("\n--- Request Body ---"); lines.append(requestBody)
        }
        if !responseHeaders.isEmpty {
            lines.append("\n--- Response Headers ---")
            for (k, v) in responseHeaders.sorted(by: { $0.key < $1.key }) { lines.append("\(k): \(v)") }
        }
        if let responseBody, !responseBody.isEmpty {
            lines.append("\n--- Response Body ---"); lines.append(responseBody)
        }
        if let error, !error.isEmpty {
            lines.append("\n--- Error ---"); lines.append(error)
        }
        return lines.joined(separator: "\n")
    }
}

// MARK: - TraceEvent

public enum TraceEventType: String, Codable, CaseIterable, Sendable {
    case crash = "CRASH"
    case anr = "ANR"
    case event = "EVENT"
    public var badgeLabel: String { rawValue }
}

public struct TraceEvent: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let type: TraceEventType
    public let title: String
    public let subtitle: String
    public let meta: String
    public let timestampMillis: Int64
    public let details: String?
    public let stackTrace: String?
    public let blockedMs: Int64?

    public init(
        id: String = UUID().uuidString,
        type: TraceEventType,
        title: String,
        subtitle: String = "",
        meta: String = "",
        timestampMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        details: String? = nil,
        stackTrace: String? = nil,
        blockedMs: Int64? = nil
    ) {
        self.id = id
        self.type = type
        self.title = title
        self.subtitle = subtitle
        self.meta = meta
        self.timestampMillis = timestampMillis
        self.details = details
        self.stackTrace = stackTrace
        self.blockedMs = blockedMs
    }

    public var secondaryLabel: String {
        switch type {
        case .crash: return "FATAL"
        case .anr: return blockedMs.map { String(format: "%.1fs", Double($0) / 1000.0) } ?? "BLOCK"
        case .event: return "TRACK"
        }
    }

    public var showsDiagnosticsTabs: Bool { type == .crash || type == .anr }

    public func toShareText() -> String {
        var lines: [String] = ["[\(type.badgeLabel)] \(title)"]
        if !subtitle.isEmpty { lines.append(subtitle) }
        if !meta.isEmpty { lines.append("Source: \(meta)") }
        if let blockedMs { lines.append("Blocked: \(blockedMs) ms") }
        if let details, !details.isEmpty { lines.append("\n--- Details ---"); lines.append(details) }
        if let stackTrace, !stackTrace.isEmpty { lines.append("\n--- Stack Trace ---"); lines.append(stackTrace) }
        return lines.joined(separator: "\n")
    }
}

// MARK: - MultipartPartMetadata

/// Lightweight metadata extracted from a single part of a multipart HTTP request.
public struct MultipartPartMetadata: Codable, Sendable, Equatable {
    public let fieldName: String?
    public let filename: String?
    public let contentType: String?
    public let sizeBytes: Int64

    public init(
        fieldName: String? = nil,
        filename: String? = nil,
        contentType: String? = nil,
        sizeBytes: Int64 = 0
    ) {
        self.fieldName = fieldName
        self.filename = filename
        self.contentType = contentType
        self.sizeBytes = sizeBytes
    }
}

// MARK: - MockRule

public struct MockRule: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public var method: String
    public var pathPattern: String
    public var statusCode: Int
    public var delayMs: UInt64
    public var responseBody: String
    public var responseHeaders: [String: String]
    public var enabled: Bool
    public var multipartFieldPattern: String?
    public var multipartFilenamePattern: String?
    public var multipartContentTypePattern: String?
    public var responseBodyBase64: Bool

    public init(
        id: String = UUID().uuidString,
        method: String = AppTraceConstants.httpMethodGet,
        pathPattern: String,
        statusCode: Int = AppTraceConstants.defaultMockStatusCode,
        delayMs: UInt64 = 0,
        responseBody: String = "{}",
        responseHeaders: [String: String] = [AppTraceConstants.headerContentType: AppTraceConstants.mimeJson],
        enabled: Bool = true,
        multipartFieldPattern: String? = nil,
        multipartFilenamePattern: String? = nil,
        multipartContentTypePattern: String? = nil,
        responseBodyBase64: Bool = false
    ) {
        self.id = id
        self.method = method.uppercased()
        self.pathPattern = pathPattern
        self.statusCode = statusCode
        self.delayMs = delayMs
        self.responseBody = responseBody
        self.responseHeaders = responseHeaders
        self.enabled = enabled
        self.multipartFieldPattern = multipartFieldPattern
        self.multipartFilenamePattern = multipartFilenamePattern
        self.multipartContentTypePattern = multipartContentTypePattern
        self.responseBodyBase64 = responseBodyBase64
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        method = (try c.decodeIfPresent(String.self, forKey: .method) ?? AppTraceConstants.httpMethodGet).uppercased()
        pathPattern = try c.decode(String.self, forKey: .pathPattern)
        statusCode = try c.decodeIfPresent(Int.self, forKey: .statusCode) ?? AppTraceConstants.defaultMockStatusCode
        delayMs = try c.decodeIfPresent(UInt64.self, forKey: .delayMs) ?? 0
        responseBody = try c.decodeIfPresent(String.self, forKey: .responseBody) ?? "{}"
        responseHeaders = try c.decodeIfPresent([String: String].self, forKey: .responseHeaders)
            ?? [AppTraceConstants.headerContentType: AppTraceConstants.mimeJson]
        enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        multipartFieldPattern = try c.decodeIfPresent(String.self, forKey: .multipartFieldPattern)
        multipartFilenamePattern = try c.decodeIfPresent(String.self, forKey: .multipartFilenamePattern)
        multipartContentTypePattern = try c.decodeIfPresent(String.self, forKey: .multipartContentTypePattern)
        responseBodyBase64 = try c.decodeIfPresent(Bool.self, forKey: .responseBodyBase64) ?? false
    }

    public var hasMultipartCriteria: Bool {
        !(multipartFieldPattern?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            || !(multipartFilenamePattern?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            || !(multipartContentTypePattern?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
    }

    public var multipartSpecificity: Int {
        [multipartFieldPattern, multipartFilenamePattern, multipartContentTypePattern]
            .filter { !($0?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true) }
            .count
    }

    public func matches(requestMethod: String, requestUrl: String) -> Bool {
        matches(requestMethod: requestMethod, requestUrl: requestUrl, multipartParts: [])
    }

    public func matches(
        requestMethod: String,
        requestUrl: String,
        multipartParts: [MultipartPartMetadata]
    ) -> Bool {
        guard enabled else { return false }
        let methodMatches = method.caseInsensitiveCompare(AppTraceConstants.httpMethodAny) == .orderedSame
            || method.caseInsensitiveCompare(requestMethod) == .orderedSame
        guard methodMatches, requestUrl.localizedCaseInsensitiveContains(pathPattern) else { return false }
        guard hasMultipartCriteria else { return true }
        guard !multipartParts.isEmpty else { return false }

        let fieldNeed = multipartFieldPattern?.trimmingCharacters(in: .whitespacesAndNewlines)
        let filenameNeed = multipartFilenamePattern?.trimmingCharacters(in: .whitespacesAndNewlines)
        let mimeNeed = multipartContentTypePattern?.trimmingCharacters(in: .whitespacesAndNewlines)

        return multipartParts.contains { part in
            let fieldOk = (fieldNeed?.isEmpty ?? true)
                || (part.fieldName?.localizedCaseInsensitiveContains(fieldNeed!) == true)
            let filenameOk = (filenameNeed?.isEmpty ?? true)
                || (part.filename?.localizedCaseInsensitiveContains(filenameNeed!) == true)
            let mimeOk = (mimeNeed?.isEmpty ?? true)
                || (part.contentType?.localizedCaseInsensitiveContains(mimeNeed!) == true)
            return fieldOk && filenameOk && mimeOk
        }
    }

    public func hasSameMultipartCriteria(as other: MockRule) -> Bool {
        normalizePattern(multipartFieldPattern) == normalizePattern(other.multipartFieldPattern)
            && normalizePattern(multipartFilenamePattern) == normalizePattern(other.multipartFilenamePattern)
            && normalizePattern(multipartContentTypePattern) == normalizePattern(other.multipartContentTypePattern)
    }

    private func normalizePattern(_ value: String?) -> String {
        value?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
    }

    public var groupKey: String { "\(method.uppercased()) \(pathPattern)" }
}

public func findConflictingActiveMocks(in rules: [MockRule], for candidate: MockRule) -> [MockRule] {
    guard candidate.enabled else { return [] }
    return rules.filter { other in
        other.id != candidate.id
            && other.enabled
            && (other.method.caseInsensitiveCompare(candidate.method) == .orderedSame
                || other.method.caseInsensitiveCompare(AppTraceConstants.httpMethodAny) == .orderedSame
                || candidate.method.caseInsensitiveCompare(AppTraceConstants.httpMethodAny) == .orderedSame)
            && (other.pathPattern.localizedCaseInsensitiveContains(candidate.pathPattern)
                || candidate.pathPattern.localizedCaseInsensitiveContains(other.pathPattern))
            && other.hasSameMultipartCriteria(as: candidate)
    }
}

// MARK: - DbTable

public enum DbStoreType: String, Codable, CaseIterable, Sendable {
    case userDefaults = "USER_DEFAULTS"
    case sqlite = "SQLITE"
    case coreData = "CORE_DATA"
    case keychain = "KEYCHAIN"
    case custom = "CUSTOM"
}

public struct DbTable: Identifiable, Codable, Sendable, Equatable {
    public var id: String { "\(type.rawValue):\(name)" }
    public let name: String
    public let type: DbStoreType
    public let columns: [String]
    public let rows: [[String: String?]]
    public let updatedAtMillis: Int64
    public let sensitive: Bool

    public init(
        name: String,
        type: DbStoreType,
        columns: [String] = [],
        rows: [[String: String?]] = [],
        updatedAtMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000),
        sensitive: Bool = false
    ) {
        self.name = name
        self.type = type
        self.columns = columns
        self.rows = rows
        self.updatedAtMillis = updatedAtMillis
        self.sensitive = sensitive
    }

    public var rowCount: Int { rows.count }

    public var effectiveColumns: [String] {
        if !columns.isEmpty { return columns }
        var seen: Set<String> = []
        var result: [String] = []
        for row in rows {
            for key in row.keys.sorted() where seen.insert(key).inserted { result.append(key) }
        }
        return result
    }
}

// MARK: - AppTraceSettings

public enum AppTraceThemeMode: String, Codable, CaseIterable, Sendable {
    case system = "SYSTEM"
    case light = "LIGHT"
    case dark = "DARK"
}

public enum BubbleDockPosition: String, Codable, CaseIterable, Sendable {
    case bottomRight = "BOTTOM_RIGHT"
    case bottomLeft = "BOTTOM_LEFT"
    case rightEdge = "RIGHT_EDGE"
}

public enum NetworkSimulationMode: String, Codable, CaseIterable, Sendable {
    case none = "NONE"
    case fast4G = "FAST_4G"
    case slow3G = "SLOW_3G"
    case highLatency = "HIGH_LATENCY"
    case server500 = "SERVER_500"
    case offline = "OFFLINE"

    public var label: String {
        switch self {
        case .none: return "Off"
        case .fast4G: return "4G"
        case .slow3G: return "Slow 3G"
        case .highLatency: return "3s Lag"
        case .server500: return "HTTP 500"
        case .offline: return "Offline"
        }
    }

    public var latencyMs: UInt64 {
        switch self {
        case .fast4G: return 250
        case .slow3G: return 1_500
        case .highLatency: return 3_000
        default: return 0
        }
    }

    public var failOffline: Bool { self == .offline }
    public var failStatusCode: Int? { self == .server500 ? 500 : nil }
}

public struct AppTraceSettings: Codable, Sendable, Equatable {
    public var language: AppTraceLanguage
    public var themeMode: AppTraceThemeMode
    public var compactFeedEnabled: Bool
    public var floatingBubbleEnabled: Bool
    public var biometricLockEnabled: Bool
    public var biometricGracePeriodSeconds: Int
    public var anrThresholdMinutes: Int
    public var logRetentionMinutes: Int
    public var vibrateOnAlert: Bool
    public var confirmBeforeClear: Bool
    public var redactSensitiveHeaders: Bool
    public var groupHttpItemsEnabled: Bool
    public var groupEventItemsEnabled: Bool
    public var groupCrashItemsEnabled: Bool
    public var groupAnrItemsEnabled: Bool
    public var groupMockItemsEnabled: Bool
    public var groupLifecycleItemsEnabled: Bool
    public var groupRecompositionItemsEnabled: Bool
    public var groupLeaksItemsEnabled: Bool
    public var groupLogsItemsEnabled: Bool
    public var bubbleDockPosition: BubbleDockPosition
    public var networkSimulationMode: NetworkSimulationMode
    public var externalBackupEnabled: Bool
    public var lastBackupTimestampMillis: Int64

    public init(
        language: AppTraceLanguage = .english,
        themeMode: AppTraceThemeMode = .system,
        compactFeedEnabled: Bool = false,
        floatingBubbleEnabled: Bool = false,
        biometricLockEnabled: Bool = false,
        biometricGracePeriodSeconds: Int = 120,
        anrThresholdMinutes: Int = 3,
        logRetentionMinutes: Int = AppTraceConstants.defaultLogRetentionMinutes,
        vibrateOnAlert: Bool = true,
        confirmBeforeClear: Bool = true,
        redactSensitiveHeaders: Bool = true,
        groupHttpItemsEnabled: Bool = false,
        groupEventItemsEnabled: Bool = false,
        groupCrashItemsEnabled: Bool = false,
        groupAnrItemsEnabled: Bool = false,
        groupMockItemsEnabled: Bool = true,
        groupLifecycleItemsEnabled: Bool = false,
        groupRecompositionItemsEnabled: Bool = false,
        groupLeaksItemsEnabled: Bool = false,
        groupLogsItemsEnabled: Bool = false,
        bubbleDockPosition: BubbleDockPosition = .bottomRight,
        networkSimulationMode: NetworkSimulationMode = .none,
        externalBackupEnabled: Bool = false,
        lastBackupTimestampMillis: Int64 = 0
    ) {
        self.language = language
        self.themeMode = themeMode
        self.compactFeedEnabled = compactFeedEnabled
        self.floatingBubbleEnabled = floatingBubbleEnabled
        self.biometricLockEnabled = biometricLockEnabled
        self.biometricGracePeriodSeconds = biometricGracePeriodSeconds
        self.anrThresholdMinutes = anrThresholdMinutes
        self.logRetentionMinutes = logRetentionMinutes
        self.vibrateOnAlert = vibrateOnAlert
        self.confirmBeforeClear = confirmBeforeClear
        self.redactSensitiveHeaders = redactSensitiveHeaders
        self.groupHttpItemsEnabled = groupHttpItemsEnabled
        self.groupEventItemsEnabled = groupEventItemsEnabled
        self.groupCrashItemsEnabled = groupCrashItemsEnabled
        self.groupAnrItemsEnabled = groupAnrItemsEnabled
        self.groupMockItemsEnabled = groupMockItemsEnabled
        self.groupLifecycleItemsEnabled = groupLifecycleItemsEnabled
        self.groupRecompositionItemsEnabled = groupRecompositionItemsEnabled
        self.groupLeaksItemsEnabled = groupLeaksItemsEnabled
        self.groupLogsItemsEnabled = groupLogsItemsEnabled
        self.bubbleDockPosition = bubbleDockPosition
        self.networkSimulationMode = networkSimulationMode
        self.externalBackupEnabled = externalBackupEnabled
        self.lastBackupTimestampMillis = lastBackupTimestampMillis
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let d = AppTraceSettings()
        language = try c.decodeIfPresent(AppTraceLanguage.self, forKey: .language) ?? d.language
        themeMode = try c.decodeIfPresent(AppTraceThemeMode.self, forKey: .themeMode) ?? d.themeMode
        compactFeedEnabled = try c.decodeIfPresent(Bool.self, forKey: .compactFeedEnabled) ?? d.compactFeedEnabled
        floatingBubbleEnabled = try c.decodeIfPresent(Bool.self, forKey: .floatingBubbleEnabled) ?? d.floatingBubbleEnabled
        biometricLockEnabled = try c.decodeIfPresent(Bool.self, forKey: .biometricLockEnabled) ?? d.biometricLockEnabled
        biometricGracePeriodSeconds = try c.decodeIfPresent(Int.self, forKey: .biometricGracePeriodSeconds) ?? d.biometricGracePeriodSeconds
        anrThresholdMinutes = try c.decodeIfPresent(Int.self, forKey: .anrThresholdMinutes) ?? d.anrThresholdMinutes
        logRetentionMinutes = try c.decodeIfPresent(Int.self, forKey: .logRetentionMinutes) ?? d.logRetentionMinutes
        vibrateOnAlert = try c.decodeIfPresent(Bool.self, forKey: .vibrateOnAlert) ?? d.vibrateOnAlert
        confirmBeforeClear = try c.decodeIfPresent(Bool.self, forKey: .confirmBeforeClear) ?? d.confirmBeforeClear
        redactSensitiveHeaders = try c.decodeIfPresent(Bool.self, forKey: .redactSensitiveHeaders) ?? d.redactSensitiveHeaders
        groupHttpItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupHttpItemsEnabled) ?? d.groupHttpItemsEnabled
        groupEventItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupEventItemsEnabled) ?? d.groupEventItemsEnabled
        groupCrashItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupCrashItemsEnabled) ?? d.groupCrashItemsEnabled
        groupAnrItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupAnrItemsEnabled) ?? d.groupAnrItemsEnabled
        groupMockItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupMockItemsEnabled) ?? d.groupMockItemsEnabled
        groupLifecycleItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupLifecycleItemsEnabled) ?? d.groupLifecycleItemsEnabled
        groupRecompositionItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupRecompositionItemsEnabled) ?? d.groupRecompositionItemsEnabled
        groupLeaksItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupLeaksItemsEnabled) ?? d.groupLeaksItemsEnabled
        groupLogsItemsEnabled = try c.decodeIfPresent(Bool.self, forKey: .groupLogsItemsEnabled) ?? d.groupLogsItemsEnabled
        bubbleDockPosition = try c.decodeIfPresent(BubbleDockPosition.self, forKey: .bubbleDockPosition) ?? d.bubbleDockPosition
        networkSimulationMode = try c.decodeIfPresent(NetworkSimulationMode.self, forKey: .networkSimulationMode) ?? d.networkSimulationMode
        externalBackupEnabled = try c.decodeIfPresent(Bool.self, forKey: .externalBackupEnabled) ?? d.externalBackupEnabled
        lastBackupTimestampMillis = try c.decodeIfPresent(Int64.self, forKey: .lastBackupTimestampMillis) ?? d.lastBackupTimestampMillis
    }

    public var enabledGroupingCount: Int {
        [
            groupHttpItemsEnabled,
            groupEventItemsEnabled,
            groupCrashItemsEnabled,
            groupAnrItemsEnabled,
            groupMockItemsEnabled,
            groupLifecycleItemsEnabled,
            groupRecompositionItemsEnabled,
            groupLeaksItemsEnabled,
            groupLogsItemsEnabled,
        ].filter { $0 }.count
    }
}

// MARK: - Auxiliary Records

public struct AppLogEntry: Identifiable, Codable, Sendable, Equatable {
    public enum Level: String, Codable, CaseIterable, Sendable {
        case verbose = "V", debug = "D", info = "I", warning = "W", error = "E"
    }
    public let id: String
    public let level: Level
    public let tag: String
    public let message: String
    public let timestampMillis: Int64

    public init(id: String = UUID().uuidString, level: Level = .info, tag: String = "App", message: String, timestampMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.id = id; self.level = level; self.tag = tag; self.message = message; self.timestampMillis = timestampMillis
    }
}

public struct LifecycleScreenRecord: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public let screenName: String
    public let event: String
    public let source: String
    public let timestampMillis: Int64

    public init(id: String = UUID().uuidString, screenName: String, event: String, source: String = "UIKit", timestampMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.id = id; self.screenName = screenName; self.event = event; self.source = source; self.timestampMillis = timestampMillis
    }
}

public struct BackgroundJobRecord: Identifiable, Codable, Sendable, Equatable {
    public enum Status: String, Codable, Sendable {
        case scheduled = "SCHEDULED", running = "RUNNING", completed = "COMPLETED", failed = "FAILED"
    }
    public let id: String
    public let name: String
    public let status: Status
    public let source: String
    public let details: String
    public let logs: [String]
    public let updatedAtMillis: Int64

    public init(id: String = UUID().uuidString, name: String, status: Status, source: String = "BGTaskScheduler", details: String = "", logs: [String] = [], updatedAtMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)) {
        self.id = id; self.name = name; self.status = status; self.source = source; self.details = details; self.logs = logs; self.updatedAtMillis = updatedAtMillis
    }
}

public struct LeakRecord: Identifiable, Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable {
        case leak = "LEAK"
        case retainCycle = "CYCLE"
    }
    public let id: String
    public let kind: Kind
    public let className: String
    public let reason: String
    public let retainedMb: Double
    public let stackTrace: String?
    public let timestampMillis: Int64

    public init(
        id: String = UUID().uuidString,
        kind: Kind = .leak,
        className: String,
        reason: String,
        retainedMb: Double = 0,
        stackTrace: String? = nil,
        timestampMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) {
        self.id = id
        self.kind = kind
        self.className = className
        self.reason = reason
        self.retainedMb = retainedMb
        self.stackTrace = stackTrace
        self.timestampMillis = timestampMillis
    }
}
