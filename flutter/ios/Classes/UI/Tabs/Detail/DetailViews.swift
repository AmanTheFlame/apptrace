import SwiftUI


/// Extracts custom-scheme and web deeplinks from HTTP headers and response body (mirrors Android `DeeplinkExtractor`).
enum SampleDeeplinkExtractor {
    static func extract(from log: NetworkLog) -> [String] {
        var found: [String] = []
        var seen: Set<String> = []

        func scan(_ text: String?) {
            guard let text, !text.isEmpty else { return }
            let pattern = #"[a-zA-Z][a-zA-Z0-9+\-.]*://[^\s"'<>\\]+"#
            guard let regex = try? NSRegularExpression(pattern: pattern) else { return }
            let ns = text as NSString
            let matches = regex.matches(in: text, range: NSRange(location: 0, length: ns.length))
            for match in matches {
                var candidate = ns.substring(with: match.range)
                while let last = candidate.last, ",.;)]}".contains(last) {
                    candidate.removeLast()
                }
                if seen.insert(candidate).inserted {
                    found.append(candidate)
                }
            }
        }

        if let location = log.responseHeaders.first(where: { $0.key.lowercased() == "location" })?.value {
            scan(location)
        }
        scan(log.responseBody)
        return found
    }
}

/// Network Detail screen matching Stitch iOS mockups:
/// 6 tabs: Overview | Request | Response | Mock (n) | Replay | Deeplink (n)
/// with live header redaction, interactive Tree/Text JSON viewer, flat Mock editor,
/// flat Replay editor & response card, flat Deeplink cards, payload search, and Text/cURL/HAR export.
public struct NetworkDetailView: View {
    public let log: NetworkLog
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings

    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var selectedTab = 0
    @State private var showPayloadSearch = false
    @State private var payloadSearchQuery = ""
    @State private var mockEnabled = true
    @State private var mockStatusCodeText = ""
    @State private var mockDelayMsText = "0"
    @State private var mockResponseBody = ""
    @State private var mockPreviousResponseBody = ""
    @State private var mockBodyFormat: MockBodyFormat = .json
    @State private var mockLastJsonBody = ""
    @State private var mockLastNonEmptyStatus = "200"
    @State private var replayMethod = ""
    @State private var replayUrl = ""
    @State private var replayHeaders = ""
    @State private var replayBody = ""
    @State private var replayResult: NetworkReplayClient.ReplayResult?
    @State private var isReplaying = false
    @State private var toastMessage: String?
    @State private var conflictMessage: String?
    @State private var fullscreenJsonPayload: FullscreenJsonPayload?

    private struct FullscreenJsonPayload: Identifiable, Hashable {
        let id = UUID()
        let raw: String
        let sizeLabel: String
    }

    public init(log: NetworkLog, store: InspectorStore, strings: AppTraceStrings) {
        self.log = log; self.store = store; self.strings = strings
    }

    private var displayLog: NetworkLog { store.displayLog(for: log) }
    private var matchingMocks: [MockRule] {
        store.mockRules.filter { $0.matches(requestMethod: log.method, requestUrl: log.url) }
    }
    private var detectedDeeplinks: [String] { SampleDeeplinkExtractor.extract(from: log) }

    public var body: some View {
        let current = displayLog
        let tabs: [(Int, String)] = [
            (0, strings.detailOverview),
            (1, strings.detailRequest),
            (2, strings.detailResponse),
            (3, matchingMocks.isEmpty ? strings.detailMock : "\(strings.detailMock) (\(matchingMocks.count))"),
            (4, strings.detailReplay),
            (5, detectedDeeplinks.isEmpty ? "Deeplink" : "Deeplink (\(detectedDeeplinks.count))"),
        ]

        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "\(current.method) \(current.path)",
                palette: palette,
                compactTitle: true,
                titleLineLimit: 2,
                leading: {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 28, height: 32)
                    }
                },
                actions: {
                    Button {
                        withAnimation(.easeInOut(duration: 0.15)) {
                            showPayloadSearch.toggle()
                            if !showPayloadSearch { payloadSearchQuery = "" }
                        }
                    } label: {
                        Image(systemName: showPayloadSearch ? "xmark" : "magnifyingglass")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Search payload")
                    Menu {
                        Button("Share as text") { copy(current.toShareText()) }
                        Button("Share as cURL command") { copy(current.toCurl()) }
                        Button("Share as .har file") { copy(HarFormatter.toHar(logs: [current])) }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Share options")
                    Button {
                        selectedTab = 3
                    } label: {
                        Image(systemName: "bookmark.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 32, height: 32)
                    }
                    .accessibilityLabel("Save as API Mock")
                }
            )

            if showPayloadSearch {
                AppTraceSearchField(
                    text: $payloadSearchQuery,
                    placeholder: "Filter headers or keys...",
                    palette: palette
                )
            }

            HeaderUnderlineTabBar(
                tabs: tabs.map(\.1),
                selectedIndex: $selectedTab,
                palette: palette,
                scrollable: true
            )

            Group {
                switch selectedTab {
                case 0: overviewTab(current)
                case 1: payloadTab(title: "Request", headers: current.requestHeaders, body: current.requestBody, error: nil, sizeBytes: current.requestSizeBytes)
                case 2: payloadTab(title: "Response", headers: current.responseHeaders, body: current.responseBody, error: current.error, sizeBytes: current.responseSizeBytes)
                case 3: mockTab(current)
                case 4: replayTab(current)
                default: deeplinksTab
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .liquidGlassShell()
        }
        .liquidGlassShell()
        .navigationDestination(isPresented: Binding(
            get: { fullscreenJsonPayload != nil },
            set: { if !$0 { fullscreenJsonPayload = nil } }
        )) {
            if let payload = fullscreenJsonPayload {
                JsonViewerScreen(raw: payload.raw, sizeLabel: payload.sizeLabel) { copy($0) }
            }
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .overlay(alignment: .bottom) {
            if let toastMessage {
                Text(toastMessage)
                    .font(.caption.bold())
                    .foregroundStyle(palette.onPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(palette.primary, in: Capsule())
                    .padding(.bottom, 16)
            }
        }
        .onAppear {
            if replayUrl.isEmpty {
                replayMethod = log.method
                replayUrl = log.url
                replayHeaders = current.requestHeaders
                    .sorted(by: { $0.key < $1.key })
                    .filter { $0.value != AppTraceConstants.redactedPlaceholder }
                    .map { "\($0.key): \($0.value)" }
                    .joined(separator: "\n")
                replayBody = log.requestBody ?? ""
            }
            if mockStatusCodeText.isEmpty {
                mockStatusCodeText = String(log.statusCode ?? 200)
                mockDelayMsText = "0"
                mockResponseBody = log.responseBody ?? "{}"
            }
        }
    }

    private func overviewTab(_ current: NetworkLog) -> some View {
        let tone = palette.statusTone(code: current.statusCode, hasError: current.error != nil)
        return ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                overviewRow("URL", current.url)
                overviewRow("Method", current.method)
                overviewRow("Protocol", "\(current.protocolName ?? "http/2") · URLSession")
                overviewRow("Status", current.error != nil ? "Failed" : (current.statusCode != nil ? "Complete" : "Pending"))
                overviewRow(
                    "Response",
                    current.statusCode.map { "\($0) \(current.statusMessage ?? "")" } ?? "—",
                    valueColor: palette.toneFg(tone),
                    boldValue: true
                )

                overviewRow("SSL", current.url.lowercased().hasPrefix("https://") ? "Yes" : "No")
                    .padding(.top, 8)
                if current.url.lowercased().hasPrefix("https://") {
                    overviewRow("TLS version", "TLSv1.3")
                }

                overviewRow("Request time", Date(timeIntervalSince1970: Double(current.requestTimeMillis) / 1000).formatted(), monospacedDigits: true)
                    .padding(.top, 8)
                if let resTime = current.responseTimeMillis {
                    overviewRow("Response time", Date(timeIntervalSince1970: Double(resTime) / 1000).formatted(), monospacedDigits: true)
                }
                if let dur = current.durationMs {
                    overviewRow("Duration", "\(dur) ms", monospacedDigits: true)
                }

                overviewRow("Request size", formatOverviewBytes(current.requestSizeBytes), monospacedDigits: true)
                    .padding(.top, 8)
                overviewRow("Response size", formatOverviewBytes(current.responseSizeBytes), monospacedDigits: true)

                if current.isMocked { overviewRow("Mocked", "Yes", valueColor: palette.warning, boldValue: true) }
                if current.isCached { overviewRow("Cached", "Yes", valueColor: palette.info, boldValue: true) }
                if let err = current.error { overviewRow("Error", err, valueColor: palette.error, boldValue: true) }

                let traceKeys = current.requestHeaders.filter {
                    AppTraceConstants.correlationHeaderKeys.contains($0.key.lowercased())
                }
                if !traceKeys.isEmpty {
                    Divider().padding(.vertical, 6)
                    ForEach(traceKeys.sorted(by: { $0.key < $1.key }), id: \.key) { k, v in
                        overviewRow(k, v)
                    }
                }
            }
            .padding(16)
        }
        .background(Color.clear)
    }

    private func overviewRow(
        _ key: String,
        _ value: String,
        valueColor: Color? = nil,
        boldValue: Bool = false,
        monospacedDigits: Bool = false
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(key)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.onSurface)
                .frame(width: 116, alignment: .leading)
            Text(value)
                .font(monospacedDigits
                    ? .system(size: 14, weight: boldValue ? .semibold : .regular).monospacedDigit()
                    : .system(size: 14, weight: boldValue ? .semibold : .regular))
                .foregroundStyle(valueColor ?? palette.onSurfaceVariant)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func formatOverviewBytes(_ bytes: Int64) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        return String(format: "%.1f kB", Double(bytes) / 1024.0)
    }

    private func payloadTab(
        title: String,
        headers: [String: String],
        body: String?,
        error: String?,
        sizeBytes: Int64
    ) -> some View {
        let query = payloadSearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let sortedHeaders = headers
            .sorted(by: { $0.key < $1.key })
            .filter { query.isEmpty || $0.key.lowercased().contains(query) || $0.value.lowercased().contains(query) }
        let bodyMatchesQuery = query.isEmpty || (body?.lowercased().contains(query) ?? false)

        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let error, !error.isEmpty {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Error")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.error)
                        Text(error)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.error)
                            .textSelection(.enabled)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(palette.errorSoft, in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.error.opacity(0.3), lineWidth: 1))
                }

                // Flat Hairline-Divided Headers List (matching Stitch iOS Request & Response JSON)
                if sortedHeaders.isEmpty {
                    Text(headers.isEmpty ? "No \(title.lowercased()) headers" : "No headers match \"\(payloadSearchQuery)\"")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.onSurfaceVariant)
                        .padding(.vertical, 4)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(sortedHeaders.enumerated()), id: \.element.key) { index, pair in
                            HStack(alignment: .firstTextBaseline, spacing: 12) {
                                Text(pair.key)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(palette.onSurface)
                                    .fixedSize(horizontal: true, vertical: false)
                                Spacer(minLength: 8)
                                Text(pair.value)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurfaceVariant)
                                    .multilineTextAlignment(.trailing)
                                    .textSelection(.enabled)
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                            .contextMenu {
                                Button("Copy Value") { copy(pair.value) }
                                Button("Copy Header") { copy("\(pair.key): \(pair.value)") }
                            }
                            if index < sortedHeaders.count - 1 {
                                Rectangle()
                                    .fill(palette.outlineVariant.opacity(0.6))
                                    .frame(height: 0.5)
                            }
                        }
                    }
                }

                Rectangle()
                    .fill(palette.outlineVariant)
                    .frame(height: 0.5)

                // Body Section with Tree/Text/Table switcher, fullscreen button & floating Expand/Copy buttons
                if let body, !body.isEmpty {
                    let computedSize = formatOverviewBytes(max(sizeBytes, Int64(body.utf8.count)))
                    if bodyMatchesQuery {
                        InteractiveJsonCard(
                            raw: body,
                            sizeLabel: computedSize,
                            onOpenFullscreen: {
                                fullscreenJsonPayload = FullscreenJsonPayload(raw: body, sizeLabel: computedSize)
                            },
                            onCopy: { copy($0) }
                        )
                    } else {
                        Text("Body does not contain \"\(payloadSearchQuery)\"")
                            .font(.system(size: 13))
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                } else {
                    Text("No \(title) Body")
                        .font(.system(size: 13))
                        .foregroundStyle(palette.onSurfaceVariant)
                }
            }
            .padding(16)
        }
        .background(Color.clear)
    }

    private func mockTab(_ current: NetworkLog) -> some View {
        let endpointPath = URLComponents(string: current.url)?.path ?? current.path
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Enable URLProtocol Mock")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.onSurface)
                        Text("Intercept matching \(current.method) \(endpointPath) calls")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.onSurfaceVariant)
                            .lineLimit(2)
                    }
                    Spacer()
                    Toggle("", isOn: $mockEnabled)
                        .labelsHidden()
                        .tint(palette.success)
                }
                .padding(.bottom, 10)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(palette.outlineVariant.opacity(0.6))
                        .frame(height: 0.5)
                }

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Status Code")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onSurfaceVariant)
                        TextField("200", text: $mockStatusCodeText)
                            .font(.system(size: 13, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Delay (ms)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onSurfaceVariant)
                        TextField("0", text: $mockDelayMsText)
                            .font(.system(size: 13, design: .monospaced))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                            #if os(iOS)
                            .keyboardType(.numberPad)
                            #endif
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Response Format")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onSurfaceVariant)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(MockBodyFormat.allCases) { fmt in
                                let isSelected = mockBodyFormat == fmt
                                Button {
                                    let res = MockBodyFormatHelper.resolveSwitch(
                                        previousFormat: mockBodyFormat,
                                        targetFormat: fmt,
                                        currentBody: mockResponseBody,
                                        currentStatus: mockStatusCodeText,
                                        lastJsonBody: mockLastJsonBody,
                                        lastNonEmptyStatus: mockLastNonEmptyStatus
                                    )
                                    mockBodyFormat = res.format
                                    mockResponseBody = res.body
                                    mockStatusCodeText = res.status
                                    mockLastJsonBody = res.lastJsonBody
                                    mockLastNonEmptyStatus = res.lastNonEmptyStatus
                                } label: {
                                    Text(fmt.label)
                                        .font(.system(size: 11, weight: .semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(
                                            isSelected ? palette.primary : palette.surfaceContainerLow.opacity(palette.isDark ? 0.65 : 0.8),
                                            in: Capsule()
                                        )
                                        .overlay(Capsule().strokeBorder(isSelected ? .clear : palette.outlineVariant.opacity(0.6), lineWidth: 1))
                                        .foregroundStyle(isSelected ? palette.onPrimary : palette.onSurfaceVariant)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if mockBodyFormat != .empty {
                        let base64Check: (valid: Bool, bytes: Int) = {
                            guard mockBodyFormat == .base64 else { return (true, 0) }
                            if let data = Base64PayloadCodec.decodeOrNull(mockResponseBody) {
                                return (true, data.count)
                            }
                            return (false, 0)
                        }()
                        HStack {
                            Text("Mock Response Body (\(mockBodyFormat.label))")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.onSurfaceVariant)
                            Spacer()
                            if mockBodyFormat == .base64 {
                                Text(base64Check.valid ? "\(base64Check.bytes) B decoded" : "Invalid Base64")
                                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(base64Check.valid ? palette.success : palette.error)
                            } else if mockBodyFormat != .text {
                                Button("Format") {
                                    mockResponseBody = MockBodyFormatHelper.format(raw: mockResponseBody, format: mockBodyFormat)
                                }
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(palette.primary)
                            }
                        }
                        TextEditor(text: $mockResponseBody)
                            .font(.system(size: 12, design: .monospaced))
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 150)
                            .padding(6)
                            .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.6 : 0.72), in: RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(mockBodyFormat == .base64 && !base64Check.valid ? palette.error : palette.outlineVariant, lineWidth: 1)
                            )
                            .onChange(of: mockResponseBody) { updated in
                                let formatted = MockBodyFormatHelper.formatOnPaste(
                                    previous: mockPreviousResponseBody,
                                    updated: updated,
                                    format: mockBodyFormat
                                )
                                mockPreviousResponseBody = formatted
                                if formatted != updated {
                                    mockResponseBody = formatted
                                }
                            }
                    } else {
                        Text("Empty body (HTTP 204 default).")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.onSurfaceVariant)
                            .padding(10)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .liquidGlassCard(cornerRadius: 8)
                    }
                }

                if let conflictMessage {
                    Label(conflictMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.warning)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(palette.warningSoft, in: RoundedRectangle(cornerRadius: 8))
                }

                CommonButton("Save Mock Rule") {
                    let parsedStatus = Int(mockStatusCodeText.trimmingCharacters(in: .whitespaces))
                        ?? (mockBodyFormat == .empty ? 204 : (current.statusCode ?? 200))
                    let parsedDelay = UInt64(mockDelayMsText.trimmingCharacters(in: .whitespaces)) ?? 0
                    let headers: [String: String] = mockBodyFormat.defaultContentType.map {
                        [AppTraceConstants.headerContentType: $0]
                    } ?? [:]
                    let rule = MockRule(
                        method: current.method,
                        pathPattern: endpointPath,
                        statusCode: parsedStatus,
                        delayMs: parsedDelay,
                        responseBody: mockBodyFormat == .empty ? "" : mockResponseBody,
                        responseHeaders: headers,
                        enabled: mockEnabled,
                        responseBodyBase64: mockBodyFormat == .base64
                    )
                    let conflicts = findConflictingActiveMocks(in: store.mockRules, for: rule)
                    conflictMessage = conflicts.isEmpty ? nil : "Overlaps with \(conflicts.count) active mock rule(s)."
                    store.onSaveMock?(rule)
                    showToast("Mock saved")
                }

                if !matchingMocks.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("MATCHING RULES (\(matchingMocks.count))")
                            .font(.system(size: 12, weight: .semibold))
                            .tracking(0.4)
                            .foregroundStyle(palette.primary)
                            .padding(.top, 6)
                        VStack(spacing: 0) {
                            ForEach(Array(matchingMocks.enumerated()), id: \.element.id) { index, rule in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(rule.method) \(rule.pathPattern)")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(palette.onSurface)
                                        Text("HTTP \(rule.statusCode) • \(rule.delayMs) ms")
                                            .font(.system(size: 12).monospacedDigit())
                                            .foregroundStyle(palette.onSurfaceVariant)
                                    }
                                    Spacer()
                                    Toggle("", isOn: Binding(
                                        get: { rule.enabled },
                                        set: { _ in store.onToggleMock?(rule.id) }
                                    ))
                                    .labelsHidden()
                                    .tint(palette.success)
                                }
                                .padding(.vertical, 10)
                                if index < matchingMocks.count - 1 {
                                    Rectangle()
                                        .fill(palette.outlineVariant.opacity(0.6))
                                        .frame(height: 0.5)
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Color.clear)
    }

    private var deeplinksTab: some View {
        Group {
            if detectedDeeplinks.isEmpty {
                CommonEmptyStateView(
                    systemImage: "link",
                    title: "No deeplinks detected",
                    subtitle: "Custom scheme links and URLs found in Location header or response body appear here."
                )
                .background(Color.clear)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        ForEach(detectedDeeplinks, id: \.self) { link in
                            let parsed = URLComponents(string: link)
                            let isUniversal = parsed?.scheme?.lowercased() == "https" || parsed?.scheme?.lowercased() == "http"
                            VStack(alignment: .leading, spacing: 12) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(isUniversal ? "iOS Universal Link" : "Custom URL Scheme")
                                        .font(.system(size: 11, weight: .semibold))
                                        .textCase(.uppercase)
                                        .tracking(0.4)
                                        .foregroundStyle(palette.primary)
                                    Text(link)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(palette.onSurface)
                                        .textSelection(.enabled)
                                    HStack(spacing: 8) {
                                        if let url = URL(string: link) {
                                            Button { openURL(url) } label: {
                                                Text("Open in App")
                                                    .font(.system(size: 14, weight: .semibold))
                                                    .foregroundStyle(palette.onPrimary)
                                                    .frame(maxWidth: .infinity)
                                                    .padding(.vertical, 9)
                                                    .background(palette.primary, in: RoundedRectangle(cornerRadius: 8))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                        Button { copy(link) } label: {
                                            Text("Copy URL")
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundStyle(palette.onSurface)
                                                .padding(.horizontal, 14)
                                                .padding(.vertical, 9)
                                                .background(palette.surface, in: RoundedRectangle(cornerRadius: 8))
                                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.top, 4)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)

                                if let parsed {
                                    VStack(spacing: 0) {
                                        if let scheme = parsed.scheme, !scheme.isEmpty {
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text("Scheme")
                                                        .font(.system(size: 14, weight: .semibold))
                                                        .foregroundStyle(palette.onSurface)
                                                    Text("\(scheme)://")
                                                        .font(.system(size: 12, design: .monospaced))
                                                        .foregroundStyle(palette.onSurfaceVariant)
                                                }
                                                Spacer()
                                                Text(isUniversal ? "WEB" : "CUSTOM")
                                                    .font(.system(size: 11, weight: .semibold))
                                                    .foregroundStyle(palette.info)
                                            }
                                            .padding(.vertical, 8)
                                        }
                                        if let host = parsed.host, !host.isEmpty {
                                            Rectangle()
                                                .fill(palette.outlineVariant.opacity(0.6))
                                                .frame(height: 0.5)
                                            HStack {
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text("Host")
                                                        .font(.system(size: 14, weight: .semibold))
                                                        .foregroundStyle(palette.onSurface)
                                                    Text(host)
                                                        .font(.system(size: 12, design: .monospaced))
                                                        .foregroundStyle(palette.onSurfaceVariant)
                                                }
                                                Spacer()
                                            }
                                            .padding(.vertical, 8)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .background(Color.clear)
            }
        }
    }

    private func replayTab(_ current: NetworkLog) -> some View {
        let methods = ["GET", "POST", "PUT", "PATCH", "DELETE", "HEAD"]
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 8) {
                    Menu {
                        ForEach(methods, id: \.self) { m in
                            Button(m) { replayMethod = m }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(replayMethod.isEmpty ? current.method : replayMethod)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.onSurface)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        .frame(minWidth: 74)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                    }

                    TextField("https://...", text: $replayUrl)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(palette.onSurface)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Editable Headers")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onSurfaceVariant)
                        Spacer()
                        Button("+ Add Header") {
                            if replayHeaders.isEmpty {
                                replayHeaders = "Header-Name: value"
                            } else {
                                replayHeaders += "\nHeader-Name: value"
                            }
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.primary)
                        .buttonStyle(.plain)
                    }
                    TextEditor(text: $replayHeaders)
                        .font(.system(size: 12, design: .monospaced))
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 84)
                        .padding(6)
                        .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                }

                if replayMethod.uppercased() != "GET" && replayMethod.uppercased() != "HEAD" {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Request Body")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onSurfaceVariant)
                        TextEditor(text: $replayBody)
                            .font(.system(size: 12, design: .monospaced))
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 100)
                            .padding(6)
                            .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                    }
                }

                CommonButton(
                    isReplaying ? "Sending..." : "Replay via URLSession",
                    systemImage: "arrow.clockwise",
                    isLoading: isReplaying,
                    isDisabled: replayUrl.isEmpty
                ) {
                    Task { await sendReplay() }
                }

                if let res = replayResult {
                    let resTone = palette.statusTone(code: res.statusCode, hasError: res.error != nil)
                    let resColor = palette.toneFg(resTone)
                    let resSize = formatOverviewBytes(Int64(res.body.utf8.count))
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("\(res.statusCode.map(String.init) ?? "ERR") · \(res.durationMs) ms")
                                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                                .foregroundStyle(resColor)
                            Spacer()
                            Text(resSize)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        if let err = res.error {
                            Text(err)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(palette.error)
                                .textSelection(.enabled)
                        } else if !res.body.isEmpty {
                            ScrollView(.horizontal, showsIndicators: true) {
                                Text(res.body)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                    .textSelection(.enabled)
                            }
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
                }
            }
            .padding(16)
        }
        .liquidGlassShell()
    }

    private func sendReplay() async {
        isReplaying = true
        defer { isReplaying = false }
        var headers: [String: String] = [:]
        for line in replayHeaders.components(separatedBy: .newlines) {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if !key.isEmpty { headers[key] = value }
        }
        replayResult = await NetworkReplayClient.replay(
            method: replayMethod,
            url: replayUrl,
            headers: headers,
            body: replayBody.isEmpty ? nil : replayBody
        )
    }

    private func copy(_ text: String) {
        AppTraceClipboard.copy(text)
        showToast("Copied")
    }

    private func showToast(_ message: String) {
        toastMessage = message
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            if toastMessage == message { toastMessage = nil }
        }
    }
}

/// Smart Event / Crash / ANR Detail screen matching Android `EventDetailContent.kt`:
/// - Normal `EVENT`: Summary only (hides Stack Trace & Threads)
/// - `CRASH` / `ANR`: Summary | Stack Trace (with App Frames Only toggle) | Threads
public struct EventDetailView: View {
    public let event: TraceEvent
    public let strings: AppTraceStrings
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab = 0
    @State private var appFramesOnly = false

    public init(event: TraceEvent, strings: AppTraceStrings) {
        self.event = event; self.strings = strings
    }

    private var stackLines: [String] {
        (event.stackTrace ?? "")
            .components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private var filteredStackLines: [String] {
        guard appFramesOnly else { return stackLines }
        return stackLines.filter { !$0.contains("SwiftUI") && !$0.contains("UIKitCore") && !$0.contains("CoreFoundation") && !$0.contains("libdyld") }
    }

    public var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: event.showsDiagnosticsTabs && selectedTab == 1 ? "Thread 0 · Stack Trace" : "\(event.type.badgeLabel) · \(event.title)",
                palette: palette,
                compactTitle: true,
                titleLineLimit: 2,
                leading: {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 28, height: 32)
                    }
                },
                actions: {
                    Button { AppTraceClipboard.copy(event.stackTrace ?? event.toShareText()) } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 34, height: 34)
                    }
                }
            )
            if event.showsDiagnosticsTabs {
                HeaderUnderlineTabBar(
                    tabs: ["Summary", "Stack Trace", "Threads"],
                    selectedIndex: $selectedTab,
                    palette: palette,
                    scrollable: false
                )
            }

            if selectedTab == 1 && event.showsDiagnosticsTabs {
                VStack(spacing: 0) {
                    HStack {
                        Toggle("App frames only", isOn: $appFramesOnly)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onSurface)
                            .tint(palette.success)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(palette.surfaceContainerLow)
                    Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 12) {
                            if filteredStackLines.isEmpty {
                                CommonEmptyStateView(
                                    systemImage: "list.bullet.rectangle",
                                    title: "No matching frames",
                                    subtitle: "Turn off App frames only to view system frames."
                                )
                            } else {
                                ForEach(Array(filteredStackLines.enumerated()), id: \.offset) { idx, line in
                                    let isTop = idx == 0
                                    let isSecond = idx == 1
                                    let parts = splitStackFrame(line)
                                    VStack(alignment: .leading, spacing: 3) {
                                        Text(parts.header)
                                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundStyle(isTop ? palette.error : (isSecond ? palette.primary : palette.onSurfaceVariant))
                                            .textSelection(.enabled)
                                        if !parts.symbol.isEmpty {
                                            Text(parts.symbol)
                                                .font(.system(size: 12, design: .monospaced))
                                                .foregroundStyle(isTop ? palette.onSurface : palette.onSurfaceVariant)
                                                .textSelection(.enabled)
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(10)
                                    .background(
                                        isTop ? palette.errorSoft.opacity(0.75) : palette.surface.opacity(palette.isDark ? 0.55 : 0.88),
                                        in: RoundedRectangle(cornerRadius: 8)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(isTop ? palette.error.opacity(0.35) : palette.outlineVariant.opacity(0.65), lineWidth: 1)
                                    )
                                }
                            }
                        }
                        .padding(16)
                    }
                    .background(Color.clear)
                }
            } else if selectedTab == 2 && event.showsDiagnosticsTabs {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(spacing: 0) {
                            eventSectionHeader("Main Thread")
                            eventKeyValueRow("State", event.type == .anr ? "BLOCKED" : "RUNNING", valueColor: event.type == .anr ? palette.warning : palette.success, monospaced: true)
                            if let blocked = event.blockedMs {
                                eventDivider()
                                eventKeyValueRow("Blocked", "\(blocked) ms", monospaced: true)
                            }
                            eventDivider()
                            eventKeyValueRow("Frames", "\(stackLines.count)", monospaced: true)
                        }

                        if !stackLines.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                eventSectionHeader("Captured Call Stack")
                                Text(stackLines.prefix(12).joined(separator: "\n"))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                    .textSelection(.enabled)
                                    .padding(12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant.opacity(0.6), lineWidth: 1))
                            }
                        }
                    }
                    .padding(16)
                }
                .background(Color.clear)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Hero signal banner matching Stitch iOS (`168_apptrace_ios_crash_hang_detail`)
                        let accentColor = event.type == .crash ? palette.error : (event.type == .anr ? palette.warning : palette.primary)
                        let bannerBg = event.type == .crash ? palette.errorSoft : (event.type == .anr ? palette.warningSoft : palette.primaryTint)
                        let bannerEyebrow = event.type == .crash ? "Fatal Signal · \(event.meta.isEmpty ? "CRASH" : event.meta)" : (event.type == .anr ? "Hang Watchdog · Main Thread" : "Event · \(event.meta.isEmpty ? "App" : event.meta)")
                        VStack(alignment: .leading, spacing: 4) {
                            Text(bannerEyebrow)
                                .font(.system(size: 11, weight: .semibold))
                                .textCase(.uppercase)
                                .tracking(0.4)
                                .foregroundStyle(accentColor)
                            Text(event.title)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(accentColor)
                                .textSelection(.enabled)
                            if !event.subtitle.isEmpty {
                                Text(event.subtitle)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                    .textSelection(.enabled)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .liquidGlassCard(cornerRadius: 10, borderOpacity: 0.55)
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(accentColor.opacity(0.32), lineWidth: 1))
                        .background(bannerBg.opacity(0.55), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                        // 2-column <dl> grid matching Stitch (`116pt` key column)
                        VStack(spacing: 0) {
                            eventKeyValueRow("Type", event.type.badgeLabel)
                            if !event.meta.isEmpty {
                                eventDivider()
                                eventKeyValueRow("Source", event.meta)
                            }
                            if let blocked = event.blockedMs {
                                eventDivider()
                                eventKeyValueRow("Blocked", "\(blocked) ms", monospaced: true)
                            }
                            eventDivider()
                            eventKeyValueRow("Thread", event.showsDiagnosticsTabs ? "Thread 0 (main)" : "App Context")
                            eventDivider()
                            eventKeyValueRow("Timestamp", Date(timeIntervalSince1970: Double(event.timestampMillis) / 1000).formatted(date: .abbreviated, time: .standard), monospaced: true)
                        }

                        if let details = event.details, !details.isEmpty {
                            switch EventPropertiesParser.parse(details) {
                            case .json(let json):
                                VStack(alignment: .leading, spacing: 6) {
                                    eventSectionHeader("Payload (JSON)")
                                    InteractiveJsonCard(raw: json)
                                }
                            case .properties(let pairs):
                                VStack(spacing: 0) {
                                    eventSectionHeader("Properties (\(pairs.count))")
                                    ForEach(Array(pairs.enumerated()), id: \.offset) { idx, pair in
                                        if idx > 0 { eventDivider() }
                                        eventKeyValueRow(pair.key, pair.value, monospaced: true)
                                    }
                                }
                            case .plainText(let text):
                                VStack(alignment: .leading, spacing: 6) {
                                    eventSectionHeader("Details")
                                    Text(text)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(palette.onSurface)
                                        .textSelection(.enabled)
                                        .padding(12)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 8))
                                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant.opacity(0.6), lineWidth: 1))
                                }
                            }
                        }

                        if event.showsDiagnosticsTabs && !stackLines.isEmpty {
                            CommonButton(
                                "View Symbolicated Stack Trace (\(stackLines.count) frames)",
                                systemImage: "list.bullet.indent"
                            ) {
                                selectedTab = 1
                            }
                        }
                    }
                    .padding(16)
                }
                .background(Color.clear)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func splitStackFrame(_ line: String) -> (header: String, symbol: String) {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        // Typical iOS format: "0   AppName   0x0000000104a8c310 symbol + 142"
        let tokens = trimmed.split(whereSeparator: { $0.isWhitespace })
        if tokens.count >= 4 && tokens[2].hasPrefix("0x") {
            let header = "\(tokens[0]) \(tokens[1]) \(tokens[2])"
            let symbol = tokens.dropFirst(3).joined(separator: " ")
            return (header, symbol)
        }
        return (trimmed, "")
    }

    private func eventSectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.5)
            .foregroundStyle(palette.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 6)
    }

    private func eventDivider() -> some View {
        Rectangle()
            .fill(palette.outlineVariant.opacity(0.55))
            .frame(height: 0.5)
    }

    private func eventKeyValueRow(
        _ key: String,
        _ value: String,
        valueColor: Color? = nil,
        monospaced: Bool = false
    ) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(key)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.onSurface)
                .frame(width: 116, alignment: .leading)
            Text(value)
                .font(monospaced ? .system(size: 12, design: .monospaced) : .system(size: 14))
                .foregroundStyle(valueColor ?? palette.onSurfaceVariant)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 8)
    }
}
