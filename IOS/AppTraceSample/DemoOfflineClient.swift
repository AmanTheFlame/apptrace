import Foundation
import AppTrace

/// Offline demo client mirroring Android's `demoClient` OkHttp interceptor.
/// Checks AppTrace mock rules and network simulation mode before returning local
/// demo responses, then records the captured `NetworkLog` in AppTrace.
@MainActor
enum DemoOfflineClient {
    private static let jsonContentType = "application/json; charset=utf-8"
    private static var cachedMaxAgeTimestamp: Int64 = 0
    private static var cachedMaxAgeBody: String?

    static func send(
        label: String,
        method: String,
        url: String,
        headers: [String: String] = [:],
        body: String? = nil
    ) async -> String {
        let upperMethod = method.uppercased()
        let startMs = Int64(Date().timeIntervalSince1970 * 1000)
        let reqSize = Int64(body?.utf8.count ?? 0)
        // AppTrace container-specific capture disabled in this build.

        // 3. Build offline demo response matching Android MainActivity.kt
        let path = URLComponents(string: url)?.path ?? url
        let response = buildDemoResponse(path: path, requestHeaders: headers, now: startMs)
        let endMs = Int64(Date().timeIntervalSince1970 * 1000)

        if let error = response.error {
            return "\(label) → Error: \(error)"
        }
        return "\(label) → HTTP \(response.statusCode ?? 0) \(response.statusMessage ?? "")"
    }

    private struct DemoResponse {
        var statusCode: Int?
        var statusMessage: String?
        var headers: [String: String] = [:]
        var body: String?
        var error: String?
        var isCached: Bool = false
    }

    private static func buildDemoResponse(path: String, requestHeaders: [String: String], now: Int64) -> DemoResponse {
        if path.hasSuffix("/demo/timeout") {
            return DemoResponse(error: "Simulated connect timeout after 10000ms")
        }
        if path.hasSuffix("/demo/offline") {
            return DemoResponse(error: "Unable to resolve host api.example.com")
        }
        if path.hasSuffix("/demo/reset") {
            return DemoResponse(error: "Connection reset by peer")
        }
        if path.hasSuffix("/demo/xml") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: ["Content-Type": "application/xml; charset=utf-8"],
                body: #"<?xml version="1.0" encoding="UTF-8"?><catalog><item id="1"><name>Starter Plan</name><price>19</price></item></catalog>"#
            )
        }
        if path.hasSuffix("/demo/html") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: ["Content-Type": "text/html; charset=utf-8"],
                body: "<!DOCTYPE html><html><body><h1>AppTrace Demo</h1><p>Sample HTML response.</p></body></html>"
            )
        }
        if path.hasSuffix("/demo/plain") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: ["Content-Type": "text/plain; charset=utf-8"],
                body: "OK - plain text response body from AppTrace demo"
            )
        }
        if path.hasSuffix("/demo/broken-json") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: ["Content-Type": "application/json"],
                body: #"{"broken":true,"missing_quote:123"#
            )
        }
        if path.contains("/demo/status/") {
            let code = Int(path.split(separator: "/").last ?? "") ?? 500
            let msg = statusMessage(for: code)
            var headers = ["Content-Type": "application/json"]
            if code == 429 { headers["Retry-After"] = "30" }
            if code == 304 { headers["Cache-Control"] = "max-age=300" }
            let body = code == 304 ? "" : #"{"status":\#(code),"message":"\#(msg)","traceId":"tr-demo-\#(code)"}"#
            return DemoResponse(statusCode: code, statusMessage: msg, headers: headers, body: body)
        }
        if path.hasSuffix("/demo/many-res-headers-no-body") {
            var headers: [String: String] = [:]
            for i in 1...20 {
                headers["X-Res-Header-\(i)"] = "response-sample-value-\(i)-abcdefghijklmnopqrstuvwxyz"
            }
            return DemoResponse(statusCode: 204, statusMessage: "No Content", headers: headers, body: "")
        }
        if path.hasSuffix("/demo/many-both-headers-body") {
            var headers: [String: String] = ["Content-Type": jsonContentType]
            for i in 1...20 {
                headers["X-Res-Header-\(i)"] = "response-sample-value-\(i)-abcdefghijklmnopqrstuvwxyz"
            }
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: headers,
                body: #"{"status":true,"message":"Many headers + body demo","items":[1,2,3,4,5],"meta":{"page":1,"total":20}}"#
            )
        }
        if path.hasSuffix("/demo/empty-204") {
            return DemoResponse(statusCode: 204, statusMessage: "No Content", body: "")
        }
        if path.hasSuffix("/demo/no-headers-body") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                body: #"{"nonce":"9f41b2c8-77d1-4a0e","expiresIn":300,"mocked":true}"#
            )
        }
        if path.hasSuffix("/demo/error-406") {
            return DemoResponse(
                statusCode: 406,
                statusMessage: "Not Acceptable",
                headers: [
                    "Content-Type": jsonContentType,
                    "Cache-Control": "no-cache, no-store",
                    "X-Trace-Id": "46628681830876872",
                ],
                body: #"{"status":false,"code":"406.101.002","message":"Invalid username or password!"}"#
            )
        }
        if path.hasSuffix("/demo/cached-max-age") {
            let headers = [
                "Content-Type": jsonContentType,
                "Cache-Control": "public, max-age=60",
            ]
            if let existing = cachedMaxAgeBody, (now - cachedMaxAgeTimestamp) < 60_000 {
                return DemoResponse(statusCode: 200, statusMessage: "OK", headers: headers, body: existing, isCached: true)
            }
            let fresh = #"{"status":true,"cacheMaxAgeSec":60,"servedAtMillis":\#(now),"items":["alpha","beta"]}"#
            cachedMaxAgeTimestamp = now
            cachedMaxAgeBody = fresh
            return DemoResponse(statusCode: 200, statusMessage: "OK", headers: headers, body: fresh, isCached: false)
        }
        if path.hasSuffix("/demo/auth-profile") {
            let hasAuth = requestHeaders["Authorization"] != nil
            let hasApiKey = requestHeaders["X-Api-Key"] != nil
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: [
                    "Content-Type": jsonContentType,
                    "Set-Cookie": "apptrace_session=demo-secret-cookie-42; Path=/; HttpOnly",
                    "X-Request-Id": "req-auth-demo-001",
                ],
                body: #"{"user":"demo","hasAuthHeader":\#(hasAuth),"hasApiKey":\#(hasApiKey)}"#
            )
        }
        if path.hasSuffix("/demo/large-catalog") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: DemoSeedData.largeCatalogResponseHeaders,
                body: DemoSeedData.buildLargeCatalogJson()
            )
        }
        if path.hasSuffix("/demo/multipart-upload") {
            return DemoResponse(
                statusCode: 201,
                statusMessage: "Created",
                headers: ["Content-Type": jsonContentType],
                body: #"{"uploaded":true,"field":"avatar","filename":"avatar.png","bytes":2048,"mime":"image/png"}"#
            )
        }
        if path.hasSuffix("/demo/grpc-orders") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: [
                    "Content-Type": "application/grpc+proto",
                    "grpc-status": "0",
                    "grpc-message": "OK",
                ],
                body: "[gRPC · application/grpc+proto · compressed=false · frame=24 B · grpc-status=0 · grpc-message=OK]\nhex: 0A 12 4F 52 44 2D 32 30 32 37 2D 30 30 31 10 01 18 C8 01\nascii: ..ORD-2027-001....."
            )
        }
        if path.hasSuffix("/demo/base64-badge") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: ["Content-Type": "image/png"],
                body: "[Base64 Mock · image/png · 68 B]"
            )
        }
        if path.hasSuffix("/demo/deeplinks") {
            return DemoResponse(
                statusCode: 200,
                statusMessage: "OK",
                headers: [
                    "Content-Type": jsonContentType,
                    "Location": "apptrace://sample/details?id=777",
                ],
                body: #"{"status":"success","redirect_url":"apptrace://sample/checkout?orderId=9901","promo_link":"apptrace://offer/summer_deal","web_link":"https://example.com/products/42"}"#
            )
        }
        return DemoResponse(
            statusCode: 200,
            statusMessage: "OK",
            headers: [
                "Content-Type": jsonContentType,
                "X-Request-Id": "req-918273645",
            ],
            body: #"{"deviceId":"c8a91f02-99b4-41d0","status":"verified","appVersion":"1.0.4-demo"}"#
        )
    }

    private static func statusMessage(for code: Int) -> String {
        switch code {
        case 201: return "Created"
        case 304: return "Not Modified"
        case 400: return "Bad Request"
        case 401: return "Unauthorized"
        case 403: return "Forbidden"
        case 404: return "Not Found"
        case 422: return "Unprocessable Entity"
        case 429: return "Too Many Requests"
        case 500: return "Internal Server Error"
        case 502: return "Bad Gateway"
        case 503: return "Service Unavailable"
        default: return "Status \(code)"
        }
    }
}
