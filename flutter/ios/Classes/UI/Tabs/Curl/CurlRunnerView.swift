import SwiftUI


/// cURL Runner matching Stitch iOS (`172_apptrace_ios_curl_runner` & `173_apptrace_ios_saved_curls`):
/// Flat `palette.surface` editor, side-by-side `Run cURL` + `Save` buttons, live response card,
/// and pushed `SavedCurlsView` (triggered from the top-bar `Saved (N)` pill, hiding outer bars).
public struct CurlRunnerView: View {
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings
    public var showSavedTrigger: Binding<Bool>?
    public var onCopy: ((String) -> Void)?

    @Environment(\.appTracePalette) private var palette
    @State private var input = "curl -X GET 'https://httpbin.org/get' -H 'Accept: application/json'"
    @State private var lastResult: NetworkReplayClient.ReplayResult?
    @State private var isRunning = false
    @State private var parseError: String?
    @State private var navigateToSaved = false

    public init(
        store: InspectorStore,
        strings: AppTraceStrings,
        showSavedTrigger: Binding<Bool>? = nil,
        onCopy: ((String) -> Void)? = nil
    ) {
        self.store = store
        self.strings = strings
        self.showSavedTrigger = showSavedTrigger
        self.onCopy = onCopy
    }

    private var isSaved: Bool {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.savedCurls.contains { $0.command.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed }
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("PASTE CURL COMMAND")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(0.5)
                        .foregroundStyle(palette.onSurfaceVariant)

                    TextEditor(text: $input)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(palette.onSurface)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 152)
                        .padding(8)
                        .background(palette.surfaceContainerLow, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(palette.outlineVariant, lineWidth: 1))
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        #endif
                }

                if let parseError {
                    Text(parseError)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.error)
                }

                HStack(spacing: 10) {
                    CommonButton(
                        isRunning ? "Running..." : "Run cURL",
                        systemImage: "play.fill",
                        isLoading: isRunning
                    ) {
                        Task { await runCurl() }
                    }

                    Button {
                        if isSaved {
                            store.removeCurl(command: input)
                        } else if CurlParser.parse(input) != nil {
                            store.saveCurl(command: input, state: "saved")
                        } else {
                            parseError = "Could not parse cURL command. Make sure it contains a valid URL."
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                                .font(.system(size: 13, weight: .semibold))
                            Text(isSaved ? "Saved" : "Save")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundStyle(palette.onSurface)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .liquidGlassCard(cornerRadius: 8)
                    }
                    .buttonStyle(.plain)
                }

                if let res = lastResult {
                    responseCard(res)
                }
            }
            .padding(16)
        }
        .background(Color.clear)
        .navigationDestination(isPresented: $navigateToSaved) {
            SavedCurlsView(
                store: store,
                onCopy: onCopy,
                onSelectAndRun: { cmd in
                    input = cmd
                    navigateToSaved = false
                    Task { await runCurl() }
                }
            )
        }
        .onChange(of: showSavedTrigger?.wrappedValue ?? false) { triggered in
            if triggered {
                showSavedTrigger?.wrappedValue = false
                navigateToSaved = true
            }
        }
    }

    private func responseCard(_ res: NetworkReplayClient.ReplayResult) -> some View {
        let tone = palette.statusTone(code: res.statusCode, hasError: res.error != nil)
        let statusColor = palette.toneFg(tone)
        let byteCount = Int64(res.body.utf8.count)
        let sizeLabel = byteCount >= 1024 ? String(format: "%.1f kB", Double(byteCount) / 1024.0) : "\(byteCount) B"
        let statusText: String = {
            guard let code = res.statusCode else { return "ERR" }
            let phrase = code == 200 ? "OK" : HTTPURLResponse.localizedString(forStatusCode: code).capitalized
            return "\(code) \(phrase)"
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text("\(statusText) · \(res.durationMs) ms")
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(statusColor)
                Spacer()
                Text(sizeLabel)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(palette.onSurfaceVariant)
                Button {
                    let text = res.error ?? res.body
                    if let onCopy {
                        onCopy(text)
                    } else {
                        AppTraceClipboard.copy(text)
                    }
                } label: {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.primary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Copy response")
            }

            if let err = res.error {
                Text(err)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(palette.error)
                    .textSelection(.enabled)
            } else if !res.body.isEmpty {
                InteractiveJsonCard(
                    raw: res.body,
                    sizeLabel: sizeLabel,
                    onCopy: { text in
                        if let onCopy {
                            onCopy(text)
                        } else {
                            AppTraceClipboard.copy(text)
                        }
                    }
                )
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
    }

    private func runCurl() async {
        guard let parsed = CurlParser.parse(input) else {
            parseError = "Could not parse cURL command. Make sure it contains a valid URL."
            return
        }
        parseError = nil
        isRunning = true
        defer { isRunning = false }
        store.saveCurl(command: input, state: "executed")
        lastResult = await NetworkReplayClient.replay(
            method: parsed.method,
            url: parsed.url,
            headers: parsed.headers,
            body: parsed.body
        )
    }
}

/// Pushed Saved cURLs screen matching Stitch iOS (`173_apptrace_ios_saved_curls`):
/// Own top bar with `chevron.left`, `Saved cURLs`, inline search, and card list with `Run` + `Copy` actions.
public struct SavedCurlsView: View {
    @ObservedObject public var store: InspectorStore
    public var onCopy: ((String) -> Void)?
    public var onSelectAndRun: (String) -> Void

    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var expandedGroups: Set<String> = []

    public init(
        store: InspectorStore,
        onCopy: ((String) -> Void)? = nil,
        onSelectAndRun: @escaping (String) -> Void
    ) {
        self.store = store
        self.onCopy = onCopy
        self.onSelectAndRun = onSelectAndRun
    }

    private var filteredSaved: [StoredCurlRequest] {
        guard !searchText.isEmpty else { return store.savedCurls }
        let q = searchText.lowercased()
        return store.savedCurls.filter { $0.command.lowercased().contains(q) }
    }

    public var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Saved cURLs",
                palette: palette,
                compactTitle: true,
                leading: {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 28, height: 32)
                    }
                }
            )

            if !store.savedCurls.isEmpty {
                AppTraceSearchField(
                    text: $searchText,
                    placeholder: "Search saved cURLs...",
                    palette: palette
                )
            }

            if filteredSaved.isEmpty {
                CommonEmptyStateView(
                    systemImage: "bookmark",
                    title: searchText.isEmpty ? "No saved cURL requests" : "No matching cURL requests",
                    subtitle: "Bookmark or execute a cURL command in the runner to see it here."
                )
                .background(Color.clear)
            } else {
                ScrollView {
                    let sections = FeedGrouping.group(filteredSaved, enabled: true, keyFor: { item in
                        guard let parsed = CurlParser.parse(item.command) else { return "SINGLE:\(item.id)" }
                        let path = URLComponents(string: parsed.url)?.path ?? parsed.url
                        return "\(parsed.method) \(path.isEmpty ? "/" : path)"
                    })
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(sections) { section in
                            if section.isGroup, let first = section.items.first {
                                let isExpanded = expandedGroups.contains(section.id)
                                let parsed = CurlParser.parse(first.command)
                                let host = parsed.flatMap { URL(string: $0.url)?.host }
                                AppTraceGroupCard(
                                    title: section.key,
                                    subtitle: host,
                                    countLabel: "\(section.count) SAVED",
                                    secondaryLabel: first.state.uppercased(),
                                    isExpanded: isExpanded,
                                    onToggleExpanded: {
                                        if isExpanded { expandedGroups.remove(section.id) }
                                        else { expandedGroups.insert(section.id) }
                                    }
                                ) {
                                    VStack(spacing: 10) {
                                        ForEach(section.items) { item in
                                            savedCurlCard(item)
                                        }
                                    }
                                    .padding(12)
                                }
                            } else if let item = section.items.first {
                                savedCurlCard(item)
                            }
                        }
                    }
                    .padding(16)
                }
                .liquidGlassShell()
            }
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func savedCurlCard(_ item: StoredCurlRequest) -> some View {
        let parsed = CurlParser.parse(item.command)
        let method = parsed?.method ?? "REQ"
        let title = parsed.flatMap { URL(string: $0.url)?.path }.flatMap { $0.isEmpty ? nil : $0 } ?? (item.state == "saved" ? "Saved Request" : "Executed Request")

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                    .lineLimit(1)
                Spacer()
                Text(method)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.methodColor(method))
                Text(item.state.uppercased())
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(item.state == "saved" ? palette.primary : palette.success)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(item.state == "saved" ? palette.primaryTint : palette.successSoft, in: RoundedRectangle(cornerRadius: 4))
            }

            Text(item.command)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.onSurfaceVariant)
                .lineLimit(4)
                .textSelection(.enabled)

            HStack(spacing: 8) {
                Button {
                    onSelectAndRun(item.command)
                } label: {
                    Text("Run")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(palette.primary, in: RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)

                Button {
                    if let onCopy {
                        onCopy(item.command)
                    } else {
                        AppTraceClipboard.copy(item.command)
                    }
                } label: {
                    Text("Copy")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onSurface)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .liquidGlassCard(cornerRadius: 6)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    store.removeCurl(command: item.command)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.error)
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Delete saved cURL")
            }
        }
        .padding(14)
        .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
    }
}
