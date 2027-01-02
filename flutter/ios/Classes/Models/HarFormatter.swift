import Foundation


/// Exports captured `NetworkLog` records to HAR 1.2 JSON (compatible with Chrome DevTools / Charles).
public enum HarFormatter {
    public static func toHar(logs: [NetworkLog]) -> String {
        let iso = ISO8601DateFormatter()
        let entries: [[String: Any]] = logs.map { log in
            let started = iso.string(from: Date(timeIntervalSince1970: Double(log.requestTimeMillis) / 1000.0))
            let queryItems = (URLComponents(string: log.url)?.queryItems ?? []).map { item in
                ["name": item.name, "value": item.value ?? ""]
            }
            let reqHeaders = log.requestHeaders.sorted(by: { $0.key < $1.key }).map { ["name": $0.key, "value": $0.value] }
            let resHeaders = log.responseHeaders.sorted(by: { $0.key < $1.key }).map { ["name": $0.key, "value": $0.value] }

            var requestObj: [String: Any] = [
                "method": log.method,
                "url": log.url,
                "httpVersion": log.protocolName ?? "HTTP/1.1",
                "queryString": queryItems,
                "headers": reqHeaders,
                "bodySize": log.requestSizeBytes,
            ]
            if let body = log.requestBody {
                requestObj["postData"] = [
                    "mimeType": log.requestHeaders[AppTraceConstants.headerContentType] ?? AppTraceConstants.mimeJson,
                    "text": body,
                ]
            }

            var contentObj: [String: Any] = [
                "size": log.responseSizeBytes,
                "mimeType": log.contentType ?? log.responseHeaders[AppTraceConstants.headerContentType] ?? "text/plain",
            ]
            if let body = log.responseBody { contentObj["text"] = body }

            return [
                "startedDateTime": started,
                "time": log.durationMs ?? 0,
                "request": requestObj,
                "response": [
                    "status": log.statusCode ?? 0,
                    "statusText": log.statusMessage ?? log.error ?? "",
                    "httpVersion": log.protocolName ?? "HTTP/1.1",
                    "headers": resHeaders,
                    "bodySize": log.responseSizeBytes,
                    "content": contentObj,
                ],
                "timings": ["send": 0, "wait": log.durationMs ?? 0, "receive": 0],
            ]
        }

        let root: [String: Any] = [
            "log": [
                "version": "1.2",
                "creator": ["name": "AppTrace iOS", "version": "1.0.0"],
                "entries": entries,
            ],
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted, .sortedKeys]),
              let string = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return string
    }
}
