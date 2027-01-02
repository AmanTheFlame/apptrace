import Foundation


/// Zero-config `URLProtocol` capturing HTTP(S) traffic, serving mock rules, and simulating network modes.
/// Uses dependency-injected closures so `AppTraceCoreNetwork` stays decoupled from `AppTraceData`.
public final class AppTraceURLProtocol: URLProtocol, @unchecked Sendable {
    private static let handledKey = "com.apptrace.ios.urlprotocol.handled"
    nonisolated(unsafe) private static var swizzled = false
    private static let lock = NSLock()

    // Injected callbacks wired by the `AppTrace` composition root
    nonisolated(unsafe) public static var configProvider: @Sendable () -> AppTraceConfig = { AppTraceConfig() }
    nonisolated(unsafe) public static var isPausedProvider: @Sendable () -> Bool = { false }
    nonisolated(unsafe) public static var simulationModeProvider: @Sendable () -> NetworkSimulationMode = { .none }
    nonisolated(unsafe) public static var mockMatcher: @Sendable (_ method: String, _ url: String) -> MockRule? = { _, _ in nil }
    nonisolated(unsafe) public static var mockMatcherWithMultipart: (@Sendable (_ method: String, _ url: String, _ multipartParts: [MultipartPartMetadata]) -> MockRule?)?
    nonisolated(unsafe) public static var onCapture: @Sendable (NetworkLog) -> Void = { _ in }

    private var activeTask: URLSessionDataTask?

    public static func register(swizzleConfigurations: Bool = true) {
        URLProtocol.registerClass(AppTraceURLProtocol.self)
        guard swizzleConfigurations else { return }
        lock.lock()
        defer { lock.unlock() }
        guard !swizzled else { return }
        swizzled = true
        swizzle(selector: #selector(getter: URLSessionConfiguration.default), with: #selector(URLSessionConfiguration.apptrace_default))
        swizzle(selector: #selector(getter: URLSessionConfiguration.ephemeral), with: #selector(URLSessionConfiguration.apptrace_ephemeral))
    }

    private static func swizzle(selector original: Selector, with replacement: Selector) {
        guard let orig = class_getClassMethod(URLSessionConfiguration.self, original),
              let repl = class_getClassMethod(URLSessionConfiguration.self, replacement) else { return }
        method_exchangeImplementations(orig, repl)
    }

    public override class func canInit(with request: URLRequest) -> Bool {
        guard URLProtocol.property(forKey: handledKey, in: request) == nil,
              let scheme = request.url?.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else { return false }
        return true
    }

    public override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    public override func startLoading() {
        guard let mutableRequest = (request as NSURLRequest).mutableCopy() as? NSMutableURLRequest else {
            client?.urlProtocolDidFinishLoading(self); return
        }
        URLProtocol.setProperty(true, forKey: Self.handledKey, in: mutableRequest)
        let req = mutableRequest as URLRequest
        let startMs = Int64(Date().timeIntervalSince1970 * 1000)
        let method = (req.httpMethod ?? "GET").uppercased()
        let urlString = req.url?.absoluteString ?? ""
        let reqHeaders = req.allHTTPHeaderFields ?? [:]
        let reqContentType = MultipartBodyFormatter.headerValue(named: AppTraceConstants.headerContentType, in: reqHeaders)
        let reqBodyData = Self.readBody(from: req)
        let multipartParts = MultipartBodyFormatter.extractParts(data: reqBodyData, contentType: reqContentType)
        let reqSize = Int64(reqBodyData?.count ?? 0)
        let box = UncheckedSendable(self)

        Task {
            let proto = box.value
            let config = Self.configProvider()
            let shouldCapture = config.enabled && !Self.isPausedProvider()
            let reqBody = MultipartBodyFormatter.formatBodyForLog(
                data: reqBodyData,
                contentType: reqContentType,
                headers: reqHeaders,
                config: config,
                binaryLabel: "Binary Request"
            )
            let mockRule: MockRule?
            if config.enabled {
                if let matcher = Self.mockMatcherWithMultipart {
                    mockRule = matcher(method, urlString, multipartParts)
                } else {
                    mockRule = Self.mockMatcher(method, urlString)
                }
            } else {
                mockRule = nil
            }

            if let rule = mockRule {
                if rule.delayMs > 0 { try? await Task.sleep(nanoseconds: rule.delayMs * 1_000_000) }
                let mockContentType = MultipartBodyFormatter.headerValue(
                    named: AppTraceConstants.headerContentType,
                    in: rule.responseHeaders
                ) ?? AppTraceConstants.mimeJson
                let decodedBase64 = rule.responseBodyBase64 ? Base64PayloadCodec.decodeOrNull(rule.responseBody) : nil
                let bodyData = decodedBase64 ?? Data(rule.responseBody.utf8)
                let loggedResponseBody: String?
                if rule.responseBodyBase64, let bytes = decodedBase64 {
                    loggedResponseBody = MultipartBodyFormatter.formatBinaryBodySummary(
                        contentType: mockContentType,
                        sizeBytes: Int64(bytes.count),
                        label: "Base64 Mock"
                    )
                } else {
                    loggedResponseBody = config.sanitizeBody(rule.responseBody)
                }
                let response = HTTPURLResponse(url: req.url!, statusCode: rule.statusCode, httpVersion: "HTTP/1.1", headerFields: rule.responseHeaders)!
                proto.client?.urlProtocol(proto, didReceive: response, cacheStoragePolicy: .notAllowed)
                proto.client?.urlProtocol(proto, didLoad: bodyData)
                proto.client?.urlProtocolDidFinishLoading(proto)
                if shouldCapture {
                    let endMs = Int64(Date().timeIntervalSince1970 * 1000)
                    Self.onCapture(NetworkLog(
                        method: method, url: urlString, requestTimeMillis: startMs, responseTimeMillis: endMs,
                        durationMs: max(0, endMs - startMs), statusCode: rule.statusCode, statusMessage: "MOCKED",
                        requestHeaders: reqHeaders, responseHeaders: rule.responseHeaders,
                        requestBody: reqBody, responseBody: loggedResponseBody,
                        requestSizeBytes: reqSize, responseSizeBytes: Int64(bodyData.count),
                        contentType: mockContentType,
                        isMocked: true, mockRuleId: rule.id
                    ))
                }
                return
            }

            let simMode = config.enabled ? Self.simulationModeProvider() : .none
            if simMode != .none {
                if simMode.latencyMs > 0 { try? await Task.sleep(nanoseconds: simMode.latencyMs * 1_000_000) }
                if simMode.failOffline {
                    proto.client?.urlProtocol(proto, didFailWithError: URLError(.notConnectedToInternet))
                    if shouldCapture {
                        let endMs = Int64(Date().timeIntervalSince1970 * 1000)
                        Self.onCapture(NetworkLog(
                            method: method, url: urlString, requestTimeMillis: startMs, responseTimeMillis: endMs,
                            durationMs: max(0, endMs - startMs), requestHeaders: reqHeaders,
                            requestBody: config.sanitizeBody(reqBody), requestSizeBytes: reqSize,
                            error: "Simulated offline mode"
                        ))
                    }
                    return
                }
                if let code = simMode.failStatusCode {
                    let body = "{\"error\":\"Simulated HTTP \(code) by AppTrace\"}"
                    let data = Data(body.utf8)
                    let headers = [AppTraceConstants.headerContentType: AppTraceConstants.mimeJson]
                    let response = HTTPURLResponse(url: req.url!, statusCode: code, httpVersion: "HTTP/1.1", headerFields: headers)!
                    proto.client?.urlProtocol(proto, didReceive: response, cacheStoragePolicy: .notAllowed)
                    proto.client?.urlProtocol(proto, didLoad: data)
                    proto.client?.urlProtocolDidFinishLoading(proto)
                    if shouldCapture {
                        let endMs = Int64(Date().timeIntervalSince1970 * 1000)
                        Self.onCapture(NetworkLog(
                            method: method, url: urlString, requestTimeMillis: startMs, responseTimeMillis: endMs,
                            durationMs: max(0, endMs - startMs), statusCode: code, statusMessage: "SIMULATED",
                            requestHeaders: reqHeaders, responseHeaders: headers,
                            requestBody: config.sanitizeBody(reqBody), responseBody: body,
                            requestSizeBytes: reqSize, responseSizeBytes: Int64(data.count),
                            contentType: AppTraceConstants.mimeJson
                        ))
                    }
                    return
                }
            }

            let task = URLSession(configuration: .ephemeral).dataTask(with: req) { data, response, error in
                let endMs = Int64(Date().timeIntervalSince1970 * 1000)
                if let error {
                    proto.client?.urlProtocol(proto, didFailWithError: error)
                    if shouldCapture {
                        Self.onCapture(NetworkLog(
                            method: method, url: urlString, requestTimeMillis: startMs, responseTimeMillis: endMs,
                            durationMs: max(0, endMs - startMs), requestHeaders: reqHeaders,
                            requestBody: config.sanitizeBody(reqBody), requestSizeBytes: reqSize,
                            error: error.localizedDescription
                        ))
                    }
                    return
                }
                if let response { proto.client?.urlProtocol(proto, didReceive: response, cacheStoragePolicy: .notAllowed) }
                if let data { proto.client?.urlProtocol(proto, didLoad: data) }
                proto.client?.urlProtocolDidFinishLoading(proto)
                if shouldCapture {
                    let httpResp = response as? HTTPURLResponse
                    var resHeaders: [String: String] = [:]
                    httpResp?.allHeaderFields.forEach { resHeaders[String(describing: $0)] = String(describing: $1) }
                    let resContentType = MultipartBodyFormatter.headerValue(
                        named: AppTraceConstants.headerContentType,
                        in: resHeaders
                    ) ?? httpResp?.mimeType
                    let formattedResponseBody = MultipartBodyFormatter.formatBodyForLog(
                        data: data,
                        contentType: resContentType,
                        headers: resHeaders,
                        config: config,
                        binaryLabel: "Binary Response"
                    )
                    Self.onCapture(NetworkLog(
                        method: method, url: urlString, requestTimeMillis: startMs, responseTimeMillis: endMs,
                        durationMs: max(0, endMs - startMs), statusCode: httpResp?.statusCode,
                        statusMessage: httpResp.map { HTTPURLResponse.localizedString(forStatusCode: $0.statusCode) },
                        requestHeaders: reqHeaders, responseHeaders: resHeaders,
                        requestBody: reqBody,
                        responseBody: formattedResponseBody,
                        requestSizeBytes: reqSize, responseSizeBytes: Int64(data?.count ?? 0),
                        contentType: resContentType
                    ))
                }
            }
            proto.activeTask = task
            task.resume()
        }
    }

    public override func stopLoading() { activeTask?.cancel(); activeTask = nil }

    private static func readBody(from request: URLRequest) -> Data? {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open(); defer { stream.close() }
        var data = Data()
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 4096)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let n = stream.read(buffer, maxLength: 4096)
            if n <= 0 { break }
            data.append(buffer, count: n)
        }
        return data.isEmpty ? nil : data
    }
}

private struct UncheckedSendable<T>: @unchecked Sendable { let value: T; init(_ value: T) { self.value = value } }

private extension URLSessionConfiguration {
    @objc class func apptrace_default() -> URLSessionConfiguration {
        let config = apptrace_default()
        var classes = config.protocolClasses ?? []
        if !classes.contains(where: { $0 == AppTraceURLProtocol.self }) {
            classes.insert(AppTraceURLProtocol.self, at: 0)
            config.protocolClasses = classes
        }
        return config
    }

    @objc class func apptrace_ephemeral() -> URLSessionConfiguration {
        let config = apptrace_ephemeral()
        var classes = config.protocolClasses ?? []
        if !classes.contains(where: { $0 == AppTraceURLProtocol.self }) {
            classes.insert(AppTraceURLProtocol.self, at: 0)
            config.protocolClasses = classes
        }
        return config
    }
}

/// Replays captured requests or parsed cURL commands through `URLSession`.
public enum NetworkReplayClient {
    public struct ReplayResult: Sendable {
        public let statusCode: Int?
        public let body: String
        public let durationMs: Int64
        public let error: String?
    }

    public static func replay(method: String, url urlString: String, headers: [String: String], body: String?) async -> ReplayResult {
        guard let url = URL(string: urlString) else {
            return ReplayResult(statusCode: nil, body: "", durationMs: 0, error: "Invalid URL")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method.uppercased()
        for (key, value) in headers {
            if value == AppTraceConstants.redactedPlaceholder { continue }
            let lower = key.lowercased()
            if lower == "host" || lower == "content-length" || lower == "accept-encoding" { continue }
            request.setValue(value, forHTTPHeaderField: key)
        }
        if let body, !body.isEmpty, request.httpMethod != "GET", request.httpMethod != "HEAD" {
            request.httpBody = Data(body.utf8)
        }
        let start = Int64(Date().timeIntervalSince1970 * 1000)
        do {
            let config = URLSessionConfiguration.default
            let (data, response) = try await URLSession(configuration: config).data(for: request)
            let elapsed = max(0, Int64(Date().timeIntervalSince1970 * 1000) - start)
            return ReplayResult(
                statusCode: (response as? HTTPURLResponse)?.statusCode,
                body: String(data: data, encoding: .utf8) ?? "",
                durationMs: elapsed,
                error: nil
            )
        } catch {
            return ReplayResult(
                statusCode: nil,
                body: "",
                durationMs: max(0, Int64(Date().timeIntervalSince1970 * 1000) - start),
                error: error.localizedDescription
            )
        }
    }
}
