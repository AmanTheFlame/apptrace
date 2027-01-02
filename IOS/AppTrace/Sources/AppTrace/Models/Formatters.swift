import Foundation

/// Generates reproducible cURL commands.
public enum CurlFormatter {
    public static func format(
        method: String,
        url: String,
        headers: [String: String] = [:],
        body: String? = nil
    ) -> String {
        var parts: [String] = ["curl -X \(method.uppercased())"]
        for (key, value) in headers.sorted(by: { $0.key < $1.key }) {
            let escaped = value.replacingOccurrences(of: "'", with: "'\\''")
            parts.append("-H '\(key): \(escaped)'")
        }
        if let body, !body.isEmpty {
            let escaped = body.replacingOccurrences(of: "'", with: "'\\''")
            parts.append("--data-raw '\(escaped)'")
        }
        parts.append("'\(url)'")
        return parts.joined(separator: " ")
    }
}

/// Parsed representation of a cURL command.
public struct ParsedCurlRequest: Equatable, Sendable {
    public let method: String
    public let url: String
    public let headers: [String: String]
    public let body: String?

    public init(method: String, url: String, headers: [String: String], body: String?) {
        self.method = method
        self.url = url
        self.headers = headers
        self.body = body
    }
}

/// Parses `-X`, `-H`, `-d`/`--data`/`--data-raw`, and quoted URLs into a structured request.
public enum CurlParser {
    public static func parse(_ input: String) -> ParsedCurlRequest? {
        let tokens = tokenize(input.replacingOccurrences(of: "\\\n", with: " "))
        guard !tokens.isEmpty else { return nil }
        var method = "GET"
        var hasExplicitMethod = false
        var url: String?
        var headers: [String: String] = [:]
        var body: String?

        var i = 0
        while i < tokens.count {
            let token = tokens[i]
            if token == "curl" { i += 1; continue }
            if (token == "-X" || token == "--request"), i + 1 < tokens.count {
                method = tokens[i + 1].uppercased(); hasExplicitMethod = true; i += 2; continue
            }
            if (token == "-H" || token == "--header"), i + 1 < tokens.count {
                let raw = tokens[i + 1]
                if let colon = raw.firstIndex(of: ":") {
                    let key = raw[..<colon].trimmingCharacters(in: .whitespaces)
                    let value = raw[raw.index(after: colon)...].trimmingCharacters(in: .whitespaces)
                    if !key.isEmpty { headers[key] = value }
                }
                i += 2; continue
            }
            if (token == "-d" || token == "--data" || token == "--data-raw"), i + 1 < tokens.count {
                body = tokens[i + 1]; if !hasExplicitMethod { method = "POST" }; i += 2; continue
            }
            if token.hasPrefix("http://") || token.hasPrefix("https://") { url = token }
            i += 1
        }
        guard let resolvedUrl = url, !resolvedUrl.isEmpty else { return nil }
        return ParsedCurlRequest(method: method, url: resolvedUrl, headers: headers, body: body)
    }

    private static func tokenize(_ input: String) -> [String] {
        var tokens: [String] = []
        var current = ""
        var quote: Character?
        var escaping = false
        for ch in input {
            if escaping { current.append(ch); escaping = false; continue }
            if ch == "\\" && quote != "'" { escaping = true; continue }
            if let q = quote {
                if ch == q { quote = nil } else { current.append(ch) }
            } else if ch == "'" || ch == "\"" {
                quote = ch
            } else if ch.isWhitespace {
                if !current.isEmpty { tokens.append(current); current = "" }
            } else {
                current.append(ch)
            }
        }
        if !current.isEmpty { tokens.append(current) }
        return tokens
    }
}

/// Parses event details into JSON, structured key-value properties, or plain text.
public enum EventPayloadFormat: Equatable, Sendable {
    case json(String)
    case properties([(key: String, value: String)])
    case plainText(String)

    public static func == (lhs: EventPayloadFormat, rhs: EventPayloadFormat) -> Bool {
        switch (lhs, rhs) {
        case (.json(let a), .json(let b)): return a == b
        case (.plainText(let a), .plainText(let b)): return a == b
        case (.properties(let a), .properties(let b)):
            return a.count == b.count && zip(a, b).allSatisfy { $0.key == $1.key && $0.value == $1.value }
        default: return false
        }
    }
}

public enum EventPropertiesParser {
    public static func parse(_ raw: String) -> EventPayloadFormat {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .plainText("") }
        if (trimmed.hasPrefix("{") && trimmed.hasSuffix("}")) || (trimmed.hasPrefix("[") && trimmed.hasSuffix("]")),
           let data = trimmed.data(using: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            return .json(trimmed)
        }
        var body = trimmed
        if body.hasPrefix("Bundle[{"), body.hasSuffix("}]") {
            body = String(body.dropFirst("Bundle[{".count).dropLast(2))
        }
        let parts = body.components(separatedBy: CharacterSet(charactersIn: ",\n;"))
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var pairs: [(key: String, value: String)] = []
        for part in parts {
            guard let eq = part.firstIndex(of: "=") else { return .plainText(trimmed) }
            let key = part[..<eq].trimmingCharacters(in: .whitespaces)
            let value = part[part.index(after: eq)...].trimmingCharacters(in: .whitespaces)
            if key.isEmpty { return .plainText(trimmed) }
            pairs.append((key: key, value: value))
        }
        return pairs.isEmpty ? .plainText(trimmed) : .properties(pairs)
    }
}

/// Group section that keeps single items flat (`isGroup == items.count > 1`).
public struct GroupedFeedSection<Item: Identifiable & Sendable>: Identifiable, Sendable {
    public let id: String
    public let key: String
    public let items: [Item]
    public var isGroup: Bool { items.count > 1 }
    public var count: Int { items.count }

    public init(key: String, items: [Item]) {
        self.id = key
        self.key = key
        self.items = items
    }
}

public enum FeedGrouping {
    public static func group<Item: Identifiable & Sendable>(
        _ items: [Item],
        enabled: Bool,
        keyFor: (Item) -> String
    ) -> [GroupedFeedSection<Item>] {
        guard enabled else {
            return items.map { GroupedFeedSection(key: "\($0.id)", items: [$0]) }
        }
        var order: [String] = []
        var buckets: [String: [Item]] = [:]
        for item in items {
            let key = keyFor(item)
            if buckets[key] == nil {
                order.append(key)
                buckets[key] = [item]
            } else {
                buckets[key]?.append(item)
            }
        }
        return order.compactMap { key in
            guard let groupItems = buckets[key], !groupItems.isEmpty else { return nil }
            return GroupedFeedSection(key: key, items: groupItems)
        }
    }
}
