import Foundation

/// Strict RFC 4648 Base64 codec supporting optional `data:<mime>;base64,` URI prefixes.
/// Mirrors Android's `Base64PayloadCodec`.
public enum Base64PayloadCodec {
    private static let decodeTable: [Int] = {
        var table = Array(repeating: -1, count: 128)
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".utf8)
        for (idx, byte) in alphabet.enumerated() {
            table[Int(byte)] = idx
        }
        return table
    }()

    /// Strips ASCII whitespace and optional `data:<mime>;base64,` prefix.
    public static func stripPayload(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        let payload: Substring
        if trimmed.lowercased().hasPrefix("data:"), let comma = trimmed.firstIndex(of: ",") {
            payload = trimmed[trimmed.index(after: comma)...]
        } else {
            payload = trimmed[...]
        }
        return String(payload.filter { !$0.isWhitespace })
    }

    /// Decodes `raw` Base64 text into raw bytes, or returns `nil` if malformed.
    public static func decodeOrNull(_ raw: String) -> Data? {
        let compact = stripPayload(raw)
        if compact.isEmpty { return Data() }
        let bytes = Array(compact.utf8)
        guard bytes.count % 4 == 0 else { return nil }

        let padding: Int
        if compact.hasSuffix("==") {
            padding = 2
        } else if compact.hasSuffix("=") {
            padding = 1
        } else {
            padding = 0
        }

        var out = Data()
        out.reserveCapacity((bytes.count / 4) * 3 - padding)

        var i = 0
        while i < bytes.count {
            guard let c0 = decodeByte(bytes[i]),
                  let c1 = decodeByte(bytes[i + 1]) else { return nil }

            let b2 = bytes[i + 2]
            let b3 = bytes[i + 3]
            let isLastBlock = (i + 4 == bytes.count)

            let c2: Int
            if b2 == 0x3D { // '='
                guard isLastBlock, b3 == 0x3D else { return nil }
                c2 = -1
            } else {
                guard let decoded = decodeByte(b2) else { return nil }
                c2 = decoded
            }

            let c3: Int
            if b3 == 0x3D { // '='
                guard isLastBlock else { return nil }
                c3 = -1
            } else {
                guard let decoded = decodeByte(b3) else { return nil }
                c3 = decoded
            }

            let triplet = (c0 << 18) | (c1 << 12) | ((c2 >= 0 ? c2 : 0) << 6) | (c3 >= 0 ? c3 : 0)
            out.append(UInt8((triplet >> 16) & 0xFF))
            if c2 >= 0 { out.append(UInt8((triplet >> 8) & 0xFF)) }
            if c3 >= 0 { out.append(UInt8(triplet & 0xFF)) }
            i += 4
        }
        return out
    }

    private static func decodeByte(_ byte: UInt8) -> Int? {
        let idx = Int(byte)
        guard idx < decodeTable.count else { return nil }
        let value = decodeTable[idx]
        return value >= 0 ? value : nil
    }
}

/// Pretty-formats XML or HTML payloads with 2-space indentation and safe fallback.
/// Mirrors Android's `XmlHtmlFormatter`.
public enum XmlHtmlFormatter {
    private static let voidTags: Set<String> = [
        "area", "base", "br", "col", "embed", "hr", "img",
        "input", "link", "meta", "param", "source", "track", "wbr",
    ]
    private static let tagBoundaryRegex = try? NSRegularExpression(pattern: ">\\s*<")
    private static let tagNameRegex = try? NSRegularExpression(pattern: "^<([A-Za-z][A-Za-z0-9:-]*)")

    public static func format(_ raw: String?) -> String {
        guard let raw else { return "" }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }
        guard trimmed.hasPrefix("<") else { return raw }
        return formatFallbackMarkup(trimmed)
    }

    private static func formatFallbackMarkup(_ raw: String) -> String {
        let ns = raw as NSString
        let splitText: String
        if let regex = tagBoundaryRegex {
            splitText = regex.stringByReplacingMatches(
                in: raw,
                range: NSRange(location: 0, length: ns.length),
                withTemplate: ">\n<"
            )
        } else {
            splitText = raw
        }

        var lines: [String] = []
        var indent = 0
        for token in splitText.components(separatedBy: "\n") {
            let t = token.trimmingCharacters(in: .whitespacesAndNewlines)
            if t.isEmpty { continue }
            if t.hasPrefix("</") {
                indent = max(0, indent - 1)
            }
            lines.append(String(repeating: " ", count: indent * 2) + t)
            let isOpeningTag = t.hasPrefix("<")
                && !t.hasPrefix("</")
                && !t.hasPrefix("<?")
                && !t.hasPrefix("<!")
                && !t.hasSuffix("/>")
                && !t.contains("</")
            if isOpeningTag && !isVoidTag(t) {
                indent += 1
            }
        }
        return lines.joined(separator: "\n")
    }

    private static func isVoidTag(_ token: String) -> Bool {
        guard let regex = tagNameRegex else { return false }
        let ns = token as NSString
        guard let match = regex.firstMatch(in: token, range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges > 1 else { return false }
        let name = ns.substring(with: match.range(at: 1)).lowercased()
        return voidTags.contains(name)
    }
}

/// Supported response body formats for Mock Rule editors (mirrors Android `MockBodyFormat`).
public enum MockBodyFormat: String, CaseIterable, Identifiable, Sendable {
    case json = "JSON"
    case xml = "XML"
    case html = "HTML"
    case text = "Text"
    case base64 = "Base64"
    case empty = "Empty"

    public var id: String { rawValue }
    public var label: String { rawValue }

    public var defaultContentType: String? {
        switch self {
        case .json: return AppTraceConstants.mimeJson
        case .xml: return AppTraceConstants.mimeXml
        case .html: return AppTraceConstants.mimeHtml
        case .text: return AppTraceConstants.mimeTextPlain
        case .base64: return AppTraceConstants.mimeOctetStream
        case .empty: return nil
        }
    }

    public var placeholder: String {
        switch self {
        case .json: return "{\n  \"status\": \"mocked\"\n}"
        case .xml: return "<?xml version=\"1.0\"?>\n<response><ok>true</ok></response>"
        case .html: return "<html><body><h1>Mocked</h1></body></html>"
        case .text: return "Plain text response body"
        case .base64: return "Base64 or data:<mime>;base64,... payload"
        case .empty: return ""
        }
    }
}

public struct MockBodyFormatSwitchResult: Sendable, Equatable {
    public let format: MockBodyFormat
    public let body: String
    public let status: String
    public let lastJsonBody: String
    public let lastNonEmptyStatus: String
}

public enum MockBodyFormatHelper {
    public static func detect(body: String, headers: [String: String], isBase64: Bool = false) -> MockBodyFormat {
        if isBase64 { return .base64 }
        let trimmed = body.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return .empty }
        let contentType = headers
            .first(where: { $0.key.caseInsensitiveCompare(AppTraceConstants.headerContentType) == .orderedSame })?
            .value.lowercased() ?? ""
        if contentType.contains("json") || trimmed.hasPrefix("{") || trimmed.hasPrefix("[") {
            return .json
        }
        if contentType.contains("html") || trimmed.lowercased().hasPrefix("<!doctype html") || trimmed.lowercased().hasPrefix("<html") {
            return .html
        }
        if contentType.contains("xml") || trimmed.hasPrefix("<?xml") {
            return .xml
        }
        return .text
    }

    public static func prettyJsonOrNil(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let first = trimmed.first,
              first == "{" || first == "[",
              let data = trimmed.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data),
              let pretty = try? JSONSerialization.data(withJSONObject: obj, options: [.prettyPrinted, .sortedKeys]),
              let str = String(data: pretty, encoding: .utf8) else {
            return nil
        }
        return str
    }

    public static func format(raw: String, format: MockBodyFormat) -> String {
        switch format {
        case .json:
            return prettyJsonOrNil(raw) ?? raw
        case .xml, .html:
            return XmlHtmlFormatter.format(raw)
        case .text:
            return raw
        case .empty:
            return ""
        case .base64:
            return Base64PayloadCodec.stripPayload(raw)
        }
    }

    public static func formatOnPaste(previous: String, updated: String, format: MockBodyFormat) -> String {
        guard format != .empty && format != .base64 else { return updated }
        guard updated.count - previous.count > 1 else { return updated }
        guard updated.count <= AppTraceConstants.largeJsonPrettyPrintLimitChars else { return updated }
        return Self.format(raw: updated, format: format)
    }

    public static func resolveSwitch(
        previousFormat: MockBodyFormat,
        targetFormat: MockBodyFormat,
        currentBody: String,
        currentStatus: String,
        lastJsonBody: String,
        lastNonEmptyStatus: String
    ) -> MockBodyFormatSwitchResult {
        let updatedLastJson = (previousFormat == .json && !currentBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            ? currentBody
            : lastJsonBody
        let trimmedStatus = currentStatus.trimmingCharacters(in: .whitespacesAndNewlines)
        let updatedLastStatus = (previousFormat != .empty && !trimmedStatus.isEmpty && trimmedStatus != "204")
            ? trimmedStatus
            : lastNonEmptyStatus

        if targetFormat == .empty {
            return MockBodyFormatSwitchResult(
                format: .empty,
                body: "",
                status: "204",
                lastJsonBody: updatedLastJson,
                lastNonEmptyStatus: updatedLastStatus
            )
        }

        let restoredStatus = (previousFormat == .empty && trimmedStatus == "204")
            ? (updatedLastStatus.isEmpty ? "200" : updatedLastStatus)
            : currentStatus

        let nextBody: String
        switch targetFormat {
        case .json:
            let formattedCurrent = currentBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ? nil
                : prettyJsonOrNil(currentBody)
            if previousFormat == .json {
                nextBody = formattedCurrent ?? (currentBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "{}" : currentBody)
            } else if let formattedCurrent {
                nextBody = formattedCurrent
            } else if !updatedLastJson.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                nextBody = format(raw: updatedLastJson, format: .json)
            } else {
                nextBody = "{}"
            }
        case .text, .xml, .html, .base64:
            if targetFormat == previousFormat {
                nextBody = format(raw: currentBody, format: targetFormat)
            } else {
                nextBody = ""
            }
        case .empty:
            nextBody = ""
        }

        return MockBodyFormatSwitchResult(
            format: targetFormat,
            body: nextBody,
            status: restoredStatus,
            lastJsonBody: updatedLastJson,
            lastNonEmptyStatus: updatedLastStatus
        )
    }

    public static func applyContentTypeHeader(for format: MockBodyFormat, headers: [String: String]) -> [String: String] {
        var next = headers
        if let existingKey = next.keys.first(where: { $0.caseInsensitiveCompare(AppTraceConstants.headerContentType) == .orderedSame }) {
            if let mime = format.defaultContentType {
                next[existingKey] = mime
            } else {
                next.removeValue(forKey: existingKey)
            }
        } else if let mime = format.defaultContentType {
            next["Content-Type"] = mime
        }
        return next
    }
}
