import Foundation

/// Centralized constants shared across all AppTrace iOS modules.
public enum AppTraceConstants {
    public static let defaultMaxLogs = 500
    public static let defaultPageSize = 100
    public static let defaultPagePrefetchThreshold = 50
    public static let dbTablePageSize = 100
    public static let preferenceDetailsMaxInlineLines = 8
    public static let defaultMaxBodyLength = Int.max
    public static let defaultAnrThresholdMs: Int64 = 180_000
    public static let slowRequestThresholdMs: Int64 = 1_000
    public static let defaultLogRetentionMinutes = 1_440
    public static let defaultMockStatusCode = 200
    public static let externalBackupVersion = 1
    public static let externalBackupFilePrefix = "apptrace_"
    public static let externalBackupFileSuffix = "_backup.json"
    public static let maxJsonNormalizeChars = 65_536
    public static let largeJsonPrettyPrintLimitChars = 50_000
    public static let asyncJsonSyncThresholdChars = 2_048
    public static let jsonTreePageSize = 100
    public static let jsonTreeObjectArraySampleSize = 32
    public static let jsonTreeScrollPrefetchItems = 12
    public static let jsonTreeCacheMaxStrongEntries = 8
    public static let jsonTreeMaxCollectPaths = 500
    public static let maxJsonTreeDepth = 64
    public static let compactJsonBlockSize = 16_384
    public static let compactJsonChunkProgressBytes = 2_097_152
    public static let jsonPreviewValueMaxChars = 24
    public static let rawBodyInitialVisibleChars = 6_000
    public static let rawBodyChunkChars = 450
    public static let rawBodyChunkSyncLimitChars = 600
    public static let rawBodyChunkNewlineLookaheadChars = 160
    public static let rawBodyAutoPaginateStepMultiplier = 4
    public static let rawBodySearchSyncLimitChars = 24_000
    public static let redactedPlaceholder = "••••••"

    public static let headerContentType = "content-type"
    public static let mimeJson = "application/json"
    public static let mimeXml = "application/xml"
    public static let mimeHtml = "text/html"
    public static let mimeTextPlain = "text/plain"
    public static let mimeOctetStream = "application/octet-stream"
    public static let mimeMultipartFormData = "multipart/form-data"
    public static let httpMethodGet = "GET"
    public static let httpMethodAny = "ANY"

    public static let httpMethods: [String] = ["ALL", "GET", "POST", "PUT", "PATCH", "DELETE"]
    public static let mockHttpMethods: [String] = ["GET", "POST", "PUT", "PATCH", "DELETE", "ANY"]

    public static let defaultRedactedHeaders: Set<String> = [
        "authorization",
        "cookie",
        "set-cookie",
        "x-api-key",
    ]

    public static let correlationHeaderKeys: Set<String> = [
        "x-request-id",
        "x-transaction-id",
        "x-trace-id",
        "x-correlation-id",
        "traceparent",
    ]
}
