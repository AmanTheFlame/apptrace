import SwiftUI


/// API Mocks list matching Stitch iOS (`170_apptrace_ios_api_mocks` & `171_apptrace_ios_mock_rule_detail`):
/// Flat `palette.surface` rows with colored status code, monospace `METHOD /path`,
/// subtitle metadata, green-tinted `Toggle`, conflict warning alert, and pushed `MockRuleDetailView`
/// (which hides the outer tab bar & bottom navigation bar).
public struct MocksListView: View {
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings
    public var externalSearchText: String
    public var showNewRuleTrigger: Binding<Bool>?

    @Environment(\.appTracePalette) private var palette
    @State private var expandedGroups: Set<String> = []
    @State private var navigateToNewRule = false
    @State private var pendingConflictItem: MockConflictItem?

    public init(
        store: InspectorStore,
        strings: AppTraceStrings,
        externalSearchText: String = "",
        showNewRuleTrigger: Binding<Bool>? = nil
    ) {
        self.store = store
        self.strings = strings
        self.externalSearchText = externalSearchText
        self.showNewRuleTrigger = showNewRuleTrigger
    }

    private var filteredRules: [MockRule] {
        guard !externalSearchText.isEmpty else { return store.mockRules }
        let q = externalSearchText.lowercased()
        return store.mockRules.filter { rule in
            rule.method.lowercased().contains(q)
                || rule.pathPattern.lowercased().contains(q)
                || String(rule.statusCode).contains(q)
                || rule.responseBody.lowercased().contains(q)
        }
    }

    private var sections: [GroupedFeedSection<MockRule>] {
        FeedGrouping.group(filteredRules, enabled: store.settings.groupMockItemsEnabled, keyFor: { $0.groupKey })
    }

    private var activeCount: Int {
        store.mockRules.filter(\.enabled).count
    }

    private var hasAnyGroups: Bool {
        sections.contains(where: \.isGroup)
    }

    private var allExpanded: Bool {
        let ids = sections.filter(\.isGroup).map(\.id)
        return !ids.isEmpty && ids.allSatisfy { expandedGroups.contains($0) }
    }

    public var body: some View {
        VStack(spacing: 0) {
            if !store.mockRules.isEmpty {
                HStack(spacing: 8) {
                    Text("\(activeCount) active · \(store.mockRules.count) total")
                        .font(.system(size: 12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(palette.onSurfaceVariant)
                    Spacer()
                    if hasAnyGroups {
                        Button {
                            if allExpanded {
                                expandedGroups.removeAll()
                            } else {
                                expandedGroups = Set(sections.filter(\.isGroup).map(\.id))
                            }
                        } label: {
                            Image(systemName: allExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }
                        .buttonStyle(.plain)
                    }
                    NavigationLink {
                        MockRuleDetailView(existingRule: nil, store: store)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("New")
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.primary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(palette.surfaceContainerLow)
                Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)
            }

            if filteredRules.isEmpty {
                CommonEmptyStateView(
                    systemImage: "flask",
                    title: externalSearchText.isEmpty ? "No mock rules yet" : "No matching mock rules",
                    subtitle: externalSearchText.isEmpty
                        ? "Create a rule to intercept matching HTTP requests and return custom responses."
                        : "Try a different search query.",
                    actionTitle: externalSearchText.isEmpty ? "Add Mock Rule" : nil,
                    action: externalSearchText.isEmpty ? { navigateToNewRule = true } : nil
                )
                .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(sections) { section in
                            mockSectionView(section)
                        }
                    }
                    .padding(.bottom, 16)
                }
                .background(Color.clear)
            }
        }
        .background(Color.clear)
        .navigationDestination(isPresented: $navigateToNewRule) {
            MockRuleDetailView(existingRule: nil, store: store)
        }
        .onChange(of: showNewRuleTrigger?.wrappedValue ?? false) { triggered in
            if triggered {
                showNewRuleTrigger?.wrappedValue = false
                navigateToNewRule = true
            }
        }
        .sheet(item: $pendingConflictItem) { item in
            MockConflictSheet(
                candidate: item.candidate,
                conflicts: item.conflicts,
                onEnableAnyway: {
                    store.onSaveMock?(item.candidate)
                    pendingConflictItem = nil
                },
                onDisableConflictsAndEnable: {
                    for conflict in item.conflicts {
                        store.onToggleMock?(conflict.id)
                    }
                    store.onSaveMock?(item.candidate)
                    pendingConflictItem = nil
                },
                onCancel: {
                    pendingConflictItem = nil
                }
            )
            .environment(\.appTracePalette, palette)
        }
    }

    @ViewBuilder
    private func mockSectionView(_ section: GroupedFeedSection<MockRule>) -> some View {
        if section.isGroup {
            let isExpanded = expandedGroups.contains(section.id)
            let first = section.items.first
            let activeInGroup = section.items.filter { $0.enabled }.count
            let hasMultipart = section.items.contains { $0.hasMultipartCriteria }
            let hasBase64 = section.items.contains { $0.responseBodyBase64 }
            let secondaryBadge = hasMultipart ? "MULTIPART" : (hasBase64 ? "BASE64" : "MOCK")
            AppTraceGroupCard(
                title: "\(first?.method ?? "ANY") \(first?.pathPattern ?? section.key)",
                subtitle: activeInGroup > 0 ? "Intercepting matching requests" : "All rules paused",
                countLabel: "\(activeInGroup) ACTIVE · \(section.count) RULES",
                secondaryLabel: secondaryBadge,
                accentColor: activeInGroup > 0 ? palette.primary : palette.onSurfaceVariant,
                showIndicatorDot: activeInGroup > 0,
                isExpanded: isExpanded,
                onToggleExpanded: {
                    if isExpanded {
                        expandedGroups.remove(section.id)
                    } else {
                        expandedGroups.insert(section.id)
                    }
                }
            ) {
                ForEach(section.items) { rule in
                    mockRowLink(rule)
                }
            }
        } else if let rule = section.items.first {
            mockRowLink(rule)
        }
    }

    private func mockRowLink(_ rule: MockRule) -> some View {
        let tone = palette.statusTone(code: rule.statusCode, hasError: false)
        let statusColor = palette.toneFg(tone)
        let subtitle: String = {
            var parts: [String] = []
            if rule.delayMs > 0 {
                parts.append("\(rule.delayMs) ms delay")
            } else {
                parts.append("0 ms")
            }
            if !rule.responseHeaders.isEmpty {
                parts.append("\(rule.responseHeaders.count) hdr")
            }
            if rule.hasMultipartCriteria {
                parts.append("multipart(\(rule.multipartSpecificity))")
            }
            if rule.responseBodyBase64 {
                parts.append("base64")
            }
            return parts.joined(separator: " · ")
        }()

        return VStack(spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                NavigationLink {
                    MockRuleDetailView(existingRule: rule, store: store)
                } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("\(rule.statusCode)")
                                .font(.system(size: 13, weight: .bold).monospacedDigit())
                                .foregroundStyle(statusColor)
                            Text("\(rule.method) \(rule.pathPattern)")
                                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                .foregroundStyle(palette.onSurface)
                                .lineLimit(1)
                        }
                        Text(subtitle)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.onSurfaceVariant)
                            .lineLimit(1)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Toggle("", isOn: Binding(
                    get: { rule.enabled },
                    set: { enabled in
                        if enabled {
                            var candidate = rule
                            candidate.enabled = true
                            let conflicts = findConflictingActiveMocks(in: store.mockRules, for: candidate)
                            if !conflicts.isEmpty {
                                pendingConflictItem = MockConflictItem(candidate: candidate, conflicts: conflicts)
                                return
                            }
                        }
                        store.onToggleMock?(rule.id)
                    }
                ))
                .labelsHidden()
                .tint(palette.success)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.clear)
            .contextMenu {
                Button(role: .destructive) { store.onRemoveMock?(rule.id) } label: {
                    Label("Delete Rule", systemImage: "trash")
                }
            }
            Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)
        }
    }
}

/// Pushed Mock Rule Editor matching Stitch iOS (`171_apptrace_ios_mock_rule_detail`):
/// Own top bar with `chevron.left` back button, title, delete action, flat form inputs,
/// and full-width cobalt `Save Changes` button.
public struct MockRuleDetailView: View {
    public let existingRule: MockRule?
    @ObservedObject public var store: InspectorStore

    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @State private var method: String
    @State private var pathPattern: String
    @State private var statusCode: String
    @State private var delayMs: String
    @State private var responseHeadersText: String
    @State private var responseBody: String
    @State private var enabled: Bool
    @State private var bodyFormat: MockBodyFormat
    @State private var lastJsonBody: String
    @State private var lastNonEmptyStatus: String
    @State private var multipartExpanded: Bool
    @State private var multipartFieldPattern: String
    @State private var multipartFilenamePattern: String
    @State private var multipartContentTypePattern: String
    @State private var previousResponseBody: String

    public init(existingRule: MockRule?, store: InspectorStore) {
        self.existingRule = existingRule
        self.store = store
        let initialBody = existingRule?.responseBody ?? "{\n  \"status\": \"mocked\"\n}"
        let initialHeaders = existingRule?.responseHeaders ?? [
            "Content-Type": AppTraceConstants.mimeJson,
            "X-Mock-Source": "AppTrace-URLProtocol",
        ]
        let initialStatus = existingRule.map { String($0.statusCode) } ?? "200"
        let detected = MockBodyFormatHelper.detect(
            body: initialBody,
            headers: initialHeaders,
            isBase64: existingRule?.responseBodyBase64 ?? false
        )
        _method = State(initialValue: existingRule?.method ?? "GET")
        _pathPattern = State(initialValue: existingRule?.pathPattern ?? "/api/v1/")
        _statusCode = State(initialValue: initialStatus)
        _delayMs = State(initialValue: existingRule.map { String($0.delayMs) } ?? "0")
        _responseHeadersText = State(initialValue: initialHeaders.sorted(by: { $0.key < $1.key }).map { "\($0.key): \($0.value)" }.joined(separator: "\n"))
        _responseBody = State(initialValue: initialBody)
        _enabled = State(initialValue: existingRule?.enabled ?? true)
        _bodyFormat = State(initialValue: detected)
        _lastJsonBody = State(initialValue: detected == .json ? initialBody : "{\n  \"status\": \"mocked\"\n}")
        _lastNonEmptyStatus = State(initialValue: initialStatus == "204" ? "200" : initialStatus)
        _multipartExpanded = State(initialValue: existingRule?.hasMultipartCriteria ?? false)
        _multipartFieldPattern = State(initialValue: existingRule?.multipartFieldPattern ?? "")
        _multipartFilenamePattern = State(initialValue: existingRule?.multipartFilenamePattern ?? "")
        _multipartContentTypePattern = State(initialValue: existingRule?.multipartContentTypePattern ?? "")
        _previousResponseBody = State(initialValue: initialBody)
    }

    private var base64Validation: (valid: Bool, byteCount: Int) {
        guard bodyFormat == .base64 else { return (true, 0) }
        if let bytes = Base64PayloadCodec.decodeOrNull(responseBody) {
            return (true, bytes.count)
        }
        return (false, 0)
    }

    public var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: existingRule == nil ? "New Mock Rule" : "Edit Mock Rule",
                palette: palette,
                compactTitle: true,
                leading: {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 28, height: 32)
                    }
                },
                actions: {
                    if let existing = existingRule {
                        Button {
                            store.onRemoveMock?(existing.id)
                            dismiss()
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(palette.headerForeground)
                                .frame(width: 34, height: 34)
                        }
                        .accessibilityLabel("Delete rule")
                    }
                }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("HTTP Method")
                        Menu {
                            ForEach(AppTraceConstants.mockHttpMethods, id: \.self) { m in
                                Button(m) { method = m }
                            }
                        } label: {
                            HStack {
                                Text(method)
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(palette.methodColor(method))
                                Spacer()
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("Endpoint Pattern")
                        TextField("/api/v1/resource", text: $pathPattern)
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundStyle(palette.onSurface)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            #endif
                    }

                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 6) {
                            fieldLabel("HTTP Status")
                            TextField("200", text: $statusCode)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(palette.onSurface)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                                #if os(iOS)
                                .keyboardType(.numberPad)
                                #endif
                        }
                        VStack(alignment: .leading, spacing: 6) {
                            fieldLabel("Latency (ms)")
                            TextField("0", text: $delayMs)
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(palette.onSurface)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 6))
                                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                                #if os(iOS)
                                .keyboardType(.numberPad)
                                #endif
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        fieldLabel("Response Headers")
                        TextEditor(text: $responseHeadersText)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.onSurface)
                            .scrollContentBackground(.hidden)
                            .frame(minHeight: 72)
                            .padding(6)
                            .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 6))
                            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        fieldLabel("Response Format")
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(MockBodyFormat.allCases) { fmt in
                                    let isSelected = bodyFormat == fmt
                                    Button {
                                        let result = MockBodyFormatHelper.resolveSwitch(
                                            previousFormat: bodyFormat,
                                            targetFormat: fmt,
                                            currentBody: responseBody,
                                            currentStatus: statusCode,
                                            lastJsonBody: lastJsonBody,
                                            lastNonEmptyStatus: lastNonEmptyStatus
                                        )
                                        bodyFormat = result.format
                                        responseBody = result.body
                                        statusCode = result.status
                                        lastJsonBody = result.lastJsonBody
                                        lastNonEmptyStatus = result.lastNonEmptyStatus
                                        let updatedHeaders = MockBodyFormatHelper.applyContentTypeHeader(
                                            for: fmt,
                                            headers: parseHeaders(responseHeadersText)
                                        )
                                        responseHeadersText = updatedHeaders
                                            .sorted(by: { $0.key < $1.key })
                                            .map { "\($0.key): \($0.value)" }
                                            .joined(separator: "\n")
                                    } label: {
                                        Text(fmt.label)
                                            .font(.system(size: 11, weight: .semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(
                                                isSelected ? palette.primary : palette.surfaceContainerLow.opacity(palette.isDark ? 0.65 : 0.8),
                                                in: Capsule()
                                            )
                                            .overlay(
                                                Capsule().strokeBorder(isSelected ? .clear : palette.outlineVariant.opacity(0.6), lineWidth: 1)
                                            )
                                            .foregroundStyle(isSelected ? palette.onPrimary : palette.onSurfaceVariant)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        if bodyFormat != .empty {
                            HStack {
                                fieldLabel("Response \(bodyFormat.label) Body")
                                Spacer()
                                if bodyFormat == .base64 {
                                    let check = base64Validation
                                    Text(check.valid ? "\(check.byteCount) B decoded" : "Invalid Base64")
                                        .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                        .foregroundStyle(check.valid ? palette.success : palette.error)
                                } else if bodyFormat != .text {
                                    Button("Format") {
                                        responseBody = MockBodyFormatHelper.format(raw: responseBody, format: bodyFormat)
                                    }
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(palette.primary)
                                }
                            }

                            TextEditor(text: $responseBody)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(palette.onSurface)
                                .scrollContentBackground(.hidden)
                                .frame(minHeight: 140)
                                .padding(6)
                                .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.6 : 0.72), in: RoundedRectangle(cornerRadius: 8))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(bodyFormat == .base64 && !base64Validation.valid ? palette.error : palette.outlineVariant, lineWidth: 1)
                                )
                                .onChange(of: responseBody) { updated in
                                    let formatted = MockBodyFormatHelper.formatOnPaste(
                                        previous: previousResponseBody,
                                        updated: updated,
                                        format: bodyFormat
                                    )
                                    previousResponseBody = formatted
                                    if formatted != updated {
                                        responseBody = formatted
                                    }
                                }
                        } else {
                            Text("No response body will be sent (HTTP 204 default).")
                                .font(.system(size: 12))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .padding(10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .liquidGlassCard(cornerRadius: 8)
                        }
                    }

                    // Collapsible Multipart Matching Criteria
                    VStack(alignment: .leading, spacing: 8) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                multipartExpanded.toggle()
                            }
                        } label: {
                            HStack {
                                fieldLabel("Multipart Matching (Optional)")
                                Spacer()
                                Image(systemName: multipartExpanded ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            .padding(.vertical, 4)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if multipartExpanded {
                            VStack(spacing: 10) {
                                TextField("Field name (e.g. avatar)", text: $multipartFieldPattern)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.6 : 0.72), in: RoundedRectangle(cornerRadius: 6))
                                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                                TextField("Filename (e.g. .png)", text: $multipartFilenamePattern)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.6 : 0.72), in: RoundedRectangle(cornerRadius: 6))
                                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                                TextField("Content-Type (e.g. image/)", text: $multipartContentTypePattern)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 8)
                                    .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.6 : 0.72), in: RoundedRectangle(cornerRadius: 6))
                                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                            }
                        }
                    }

                    HStack {
                        Text("Rule Enabled")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.onSurface)
                        Spacer()
                        Toggle("", isOn: $enabled)
                            .labelsHidden()
                            .tint(palette.success)
                    }
                    .padding(.vertical, 4)

                    CommonButton(existingRule == nil ? "Create Mock Rule" : "Save Changes") {
                        save()
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .liquidGlassShell()
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(0.5)
            .foregroundStyle(palette.onSurfaceVariant)
    }

    private func parseHeaders(_ text: String) -> [String: String] {
        var headers: [String: String] = [:]
        for line in text.components(separatedBy: .newlines) {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let key = line[..<colon].trimmingCharacters(in: .whitespaces)
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if !key.isEmpty { headers[key] = value }
        }
        return headers
    }

    private func save() {
        let headers = parseHeaders(responseHeadersText)
        let cleanedField = multipartFieldPattern.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedFile = multipartFilenamePattern.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedMime = multipartContentTypePattern.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedHeaders: [String: String]
        if !headers.isEmpty {
            resolvedHeaders = headers
        } else if let defaultMime = bodyFormat.defaultContentType {
            resolvedHeaders = [AppTraceConstants.headerContentType: defaultMime]
        } else {
            resolvedHeaders = [:]
        }
        let rule = MockRule(
            id: existingRule?.id ?? UUID().uuidString,
            method: method,
            pathPattern: pathPattern,
            statusCode: Int(statusCode) ?? (bodyFormat == .empty ? 204 : 200),
            delayMs: UInt64(delayMs) ?? 0,
            responseBody: bodyFormat == .empty ? "" : responseBody,
            responseHeaders: resolvedHeaders,
            enabled: enabled,
            multipartFieldPattern: cleanedField.isEmpty ? nil : cleanedField,
            multipartFilenamePattern: cleanedFile.isEmpty ? nil : cleanedFile,
            multipartContentTypePattern: cleanedMime.isEmpty ? nil : cleanedMime,
            responseBodyBase64: bodyFormat == .base64
        )
        store.onSaveMock?(rule)
        dismiss()
    }
}
private struct MockConflictItem: Identifiable {
    let id = UUID()
    let candidate: MockRule
    let conflicts: [MockRule]
}

/// Dedicated conflict comparison sheet mirroring Android's `MockConflictSheet`.
/// Shows the candidate rule alongside every overlapping active rule with clear resolution actions.
private struct MockConflictSheet: View {
    let candidate: MockRule
    let conflicts: [MockRule]
    let onEnableAnyway: () -> Void
    let onDisableConflictsAndEnable: () -> Void
    let onCancel: () -> Void

    @Environment(\.appTracePalette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Conflicting Active Mocks",
                subtitle: "\(conflicts.count) overlapping rule(s)",
                palette: palette,
                compactTitle: true,
                leading: {
                    Button("Cancel", action: onCancel)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.headerForeground)
                }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Enabling this rule", systemImage: "exclamationmark.triangle.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(palette.warning)
                        mockSummaryCard(rule: candidate, highlight: palette.warning)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("OVERLAPS WITH ACTIVE RULES")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(0.5)
                            .foregroundStyle(palette.onSurfaceVariant)
                        ForEach(conflicts) { conflict in
                            mockSummaryCard(rule: conflict, highlight: palette.outlineVariant)
                        }
                    }

                    VStack(spacing: 10) {
                        CommonButton("Disable Conflicts & Enable") {
                            onDisableConflictsAndEnable()
                        }
                        Button(action: onEnableAnyway) {
                            Text("Enable Anyway")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.warning)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .liquidGlassCard(cornerRadius: 10)
                        }
                        .buttonStyle(.plain)
                        Button("Cancel", action: onCancel)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(palette.onSurfaceVariant)
                            .padding(.top, 2)
                    }
                    .padding(.top, 6)
                }
                .padding(16)
            }
            .liquidGlassShell()
        }
    }

    private func mockSummaryCard(rule: MockRule, highlight: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Text(rule.method)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(palette.primary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(palette.tokens.primarySoft, in: Capsule())
                Text("HTTP \(rule.statusCode)")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundStyle(palette.onSurfaceVariant)
                Spacer()
                if rule.hasMultipartCriteria {
                    Text("MULTIPART")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.primary)
                }
                if rule.responseBodyBase64 {
                    Text("BASE64")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.warning)
                }
            }
            Text(rule.pathPattern)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(palette.onSurface)
                .textSelection(.enabled)
            if rule.delayMs > 0 {
                Text("Delay: \(rule.delayMs) ms")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.onSurfaceVariant)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassCard(cornerRadius: 10)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .strokeBorder(highlight.opacity(0.65), lineWidth: 1)
        )
    }
}

