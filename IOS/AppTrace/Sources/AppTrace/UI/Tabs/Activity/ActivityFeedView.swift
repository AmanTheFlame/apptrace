import SwiftUI


/// Activity Feed matching Android `FeedContent.kt`, `NetworkFeedCard.kt`, and `EventFeedCard.kt` pixel-for-pixel:
/// - Underline category strip: All | HTTP | Crashes | ANR | Events
/// - Status strip: Live/Paused dot, item count, Unseen filter toggle, Expand/Collapse All
/// - Method filter chips (HTTP) & Source filter chips (Events) with counts
/// - Flat Chucker-style rows with left `2pt` unseen bar, tinted unseen bg, inline dot badge,
///   monospace `METHOD /path`, tabular metadata line, and hairline dividers.
public struct ActivityFeedView<NetworkDest: View, EventDest: View>: View {
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings
    public var externalSearchText: String
    public var onCopy: ((String) -> Void)?
    public let networkDestination: (NetworkLog) -> NetworkDest
    public let eventDestination: (TraceEvent) -> EventDest

    @Environment(\.appTracePalette) private var palette
    @State private var categoryIndex = 0
    @State private var selectedMethod = "ALL"
    @State private var selectedEventSource = "ALL"
    @State private var onlyUnseen = false
    @State private var onlyCached = false
    @State private var expandedGroups: Set<String> = []

    public init(
        store: InspectorStore,
        strings: AppTraceStrings,
        externalSearchText: String = "",
        onCopy: ((String) -> Void)? = nil,
        @ViewBuilder networkDestination: @escaping (NetworkLog) -> NetworkDest,
        @ViewBuilder eventDestination: @escaping (TraceEvent) -> EventDest
    ) {
        self.store = store
        self.strings = strings
        self.externalSearchText = externalSearchText
        self.onCopy = onCopy
        self.networkDestination = networkDestination
        self.eventDestination = eventDestination
    }

    private func methodCount(_ method: String) -> Int {
        if method == "ALL" { return store.logs.count }
        return store.logs.filter { $0.method.uppercased() == method }.count
    }

    private var eventSourceCounts: [String: Int] {
        var counts: [String: Int] = [:]
        for ev in store.events where ev.type == .event {
            let src = ev.meta.isEmpty ? "App" : ev.meta
            counts[src, default: 0] += 1
        }
        return counts
    }

    private var eventSources: [String] {
        let sorted = eventSourceCounts.keys.sorted()
        return sorted.count > 1 ? ["ALL"] + sorted : []
    }

    private var filteredLogs: [NetworkLog] {
        store.logs.filter { log in
            if onlyUnseen && store.seenItemIds.contains(log.id) { return false }
            if onlyCached && !log.isCached { return false }
            if categoryIndex == 1 && selectedMethod != "ALL" && log.method.uppercased() != selectedMethod { return false }
            if !externalSearchText.isEmpty {
                let q = externalSearchText.lowercased()
                let display = store.displayLog(for: log)
                return display.url.lowercased().contains(q)
                    || display.method.lowercased().contains(q)
                    || (display.statusCode.map(String.init)?.contains(q) ?? false)
                    || (display.error?.lowercased().contains(q) ?? false)
                    || display.requestHeaders.contains { $0.key.lowercased().contains(q) || $0.value.lowercased().contains(q) }
                    || display.responseHeaders.contains { $0.key.lowercased().contains(q) || $0.value.lowercased().contains(q) }
            }
            return true
        }
    }

    private var filteredEvents: [TraceEvent] {
        store.events.filter { event in
            if onlyUnseen && store.seenItemIds.contains(event.id) { return false }
            if onlyCached { return false }
            switch categoryIndex {
            case 2: if event.type != .crash { return false }
            case 3: if event.type != .anr { return false }
            case 4:
                if event.type != .event { return false }
                let src = event.meta.isEmpty ? "App" : event.meta
                if selectedEventSource != "ALL" && src != selectedEventSource { return false }
            case 1: return false
            default: break
            }
            if !externalSearchText.isEmpty {
                let q = externalSearchText.lowercased()
                return event.title.lowercased().contains(q)
                    || event.subtitle.lowercased().contains(q)
                    || event.meta.lowercased().contains(q)
                    || (event.details?.lowercased().contains(q) ?? false)
            }
            return true
        }
    }

    private var httpSections: [GroupedFeedSection<NetworkLog>] {
        FeedGrouping.group(filteredLogs, enabled: store.settings.groupHttpItemsEnabled, keyFor: { $0.normalizedGroupKey })
    }

    private var eventSections: [GroupedFeedSection<TraceEvent>] {
        FeedGrouping.group(filteredEvents, enabled: true, keyFor: { event in
            let title = event.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            switch event.type {
            case .crash:
                return store.settings.groupCrashItemsEnabled ? "CRASH:\(title)" : "SINGLE:\(event.id)"
            case .anr:
                return store.settings.groupAnrItemsEnabled ? "ANR:\(title)" : "SINGLE:\(event.id)"
            case .event:
                return store.settings.groupEventItemsEnabled ? "EVT:\(title):\(event.meta.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())" : "SINGLE:\(event.id)"
            }
        })
    }

    private var hasAnyGroups: Bool {
        let httpGrouped = (categoryIndex == 0 || categoryIndex == 1) && httpSections.contains(where: \.isGroup)
        let eventGrouped = categoryIndex != 1 && eventSections.contains(where: \.isGroup)
        return httpGrouped || eventGrouped
    }

    private var allGroupIds: Set<String> {
        var ids: Set<String> = []
        if categoryIndex == 0 || categoryIndex == 1 {
            ids.formUnion(httpSections.filter(\.isGroup).map(\.id))
        }
        if categoryIndex != 1 {
            ids.formUnion(eventSections.filter(\.isGroup).map(\.id))
        }
        return ids
    }

    private var allGroupsExpanded: Bool {
        let ids = allGroupIds
        return !ids.isEmpty && ids.allSatisfy { expandedGroups.contains($0) }
    }

    private var displayedCount: Int {
        switch categoryIndex {
        case 1: return filteredLogs.count
        case 2, 3, 4: return filteredEvents.count
        default: return filteredLogs.count + filteredEvents.count
        }
    }

    public var body: some View {
        let allLabel = strings.language == .english ? "All" : strings.filterAll
        let tabLabels = [
            "\(allLabel) (\(store.logs.count + store.events.count))",
            "\(strings.filterHttp) (\(store.logs.count))",
            "\(strings.filterCrashes) (\(store.crashCount))",
            "Hangs (\(store.anrCount))",
            "\(strings.filterEvents) (\(store.eventCount))",
        ]

        VStack(spacing: 0) {
            // Primary Category Pill Filter Bar: All | HTTP | Crashes | Hangs | Events (exact Stitch iOS)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Array(tabLabels.enumerated()), id: \.offset) { idx, label in
                            let isSelected = categoryIndex == idx
                            Button { categoryIndex = idx } label: {
                                Text(label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 5)
                                    .background(isSelected ? palette.primary : palette.surfaceContainer, in: Capsule())
                                    .foregroundStyle(isSelected ? palette.onPrimary : palette.onSurfaceVariant)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .background(palette.surface.opacity(palette.isDark ? 0.45 : 0.55))
                Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)

                if categoryIndex == 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(AppTraceConstants.httpMethods, id: \.self) { method in
                                let count = methodCount(method)
                                if method == "ALL" || count > 0 || selectedMethod == method {
                                    let isSelected = selectedMethod == method
                                    Button { selectedMethod = method } label: {
                                        Text("\(method) (\(count))")
                                            .font(.system(size: 11, weight: .semibold))
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(isSelected ? palette.primary : palette.surfaceContainerLow, in: Capsule())
                                            .overlay(Capsule().strokeBorder(isSelected ? .clear : palette.outlineVariant.opacity(0.6), lineWidth: 1))
                                            .foregroundStyle(isSelected ? palette.onPrimary : palette.onSurface)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                    .background(palette.surface.opacity(palette.isDark ? 0.45 : 0.55))
                    Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 1)
                }

                if categoryIndex == 4 && !eventSources.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(eventSources, id: \.self) { source in
                                let count = source == "ALL" ? store.eventCount : (eventSourceCounts[source] ?? 0)
                                let isSelected = selectedEventSource == source
                                Button { selectedEventSource = source } label: {
                                    Text("\(source) (\(count))")
                                        .font(.system(size: 11, weight: .semibold))
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 5)
                                        .background(isSelected ? palette.info : palette.surfaceContainerLow, in: Capsule())
                                        .overlay(Capsule().strokeBorder(isSelected ? .clear : palette.outlineVariant.opacity(0.6), lineWidth: 1))
                                        .foregroundStyle(isSelected ? Color.white : palette.onSurface)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                    .background(palette.surface.opacity(palette.isDark ? 0.45 : 0.55))
                    Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 1)
                }

                // Feed Status Strip matching Stitch iOS (`X unseen` + unseen/cached/mark-all actions)
                let unseenCount = store.logs.filter { !store.seenItemIds.contains($0.id) }.count + store.events.filter { !store.seenItemIds.contains($0.id) }.count
                HStack(spacing: 10) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(store.isPaused ? palette.warning : palette.primary)
                            .frame(width: 7, height: 7)
                        Text(store.isPaused ? "PAUSED" : "\(unseenCount) unseen")
                            .font(.system(size: 12, weight: .semibold).monospacedDigit())
                            .foregroundStyle(store.isPaused ? palette.warning : palette.onSurfaceVariant)
                    }
                    Spacer()
                    Button { onlyUnseen.toggle() } label: {
                        Image(systemName: onlyUnseen ? "envelope.badge.fill" : "envelope.badge")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(onlyUnseen ? palette.primary : palette.onSurfaceVariant)
                            .frame(width: 26, height: 26)
                            .background(onlyUnseen ? palette.primaryTint : .clear, in: RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Unseen only")
                    Button { onlyCached.toggle() } label: {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(onlyCached ? palette.primary : palette.onSurfaceVariant)
                            .frame(width: 26, height: 26)
                            .background(onlyCached ? palette.primaryTint : .clear, in: RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Cached only")
                    Button { store.markAllSeen() } label: {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(unseenCount > 0 ? palette.primary : palette.onSurfaceVariant.opacity(0.45))
                            .frame(width: 26, height: 26)
                    }
                    .buttonStyle(.plain)
                    .disabled(unseenCount == 0)
                    .accessibilityLabel("Mark all seen")
                    Button { store.isPaused.toggle() } label: {
                        Image(systemName: store.isPaused ? "play.fill" : "pause.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(store.isPaused ? palette.warning : palette.onSurfaceVariant)
                            .frame(width: 24, height: 26)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(store.isPaused ? "Resume capture" : "Pause capture")
                    Menu {
                        Button("Mark All Seen") { store.markAllSeen() }
                        Button("Copy Session HAR") {
                            let displayed = store.logs.map { store.displayLog(for: $0) }
                            let har = HarFormatter.toHar(logs: displayed)
                            if let onCopy { onCopy(har) } else { AppTraceClipboard.copy(har) }
                        }
                        Button("Copy Session Text") {
                            let text = store.logs.map { store.displayLog(for: $0).toShareText() }.joined(separator: "\n\n---\n\n")
                            if let onCopy { onCopy(text) } else { AppTraceClipboard.copy(text) }
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.onSurfaceVariant.opacity((store.logs.isEmpty && store.events.isEmpty) ? 0.4 : 1))
                            .frame(width: 24, height: 26)
                    }
                    .disabled(store.logs.isEmpty && store.events.isEmpty)
                    .accessibilityLabel("Share session")
                    if hasAnyGroups {
                        Button {
                            if allGroupsExpanded {
                                expandedGroups.removeAll()
                            } else {
                                expandedGroups = allGroupIds
                            }
                        } label: {
                            Image(systemName: allGroupsExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .frame(width: 24, height: 26)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 5)
                .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.55 : 0.68))
                Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)

                if displayedCount == 0 {
                    CommonEmptyStateView(
                        systemImage: categoryIndex == 2 || categoryIndex == 3 ? "ladybug" : (categoryIndex == 4 ? "bolt" : "arrow.up.arrow.down"),
                        title: externalSearchText.isEmpty ? "No captured items yet" : "No matching results",
                        subtitle: externalSearchText.isEmpty
                            ? "Trigger HTTP requests, events, crashes, or hangs to inspect them here."
                            : "Try clearing your search or changing filters."
                    )
                    .background(Color.clear)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            if categoryIndex == 0 || categoryIndex == 1 {
                                ForEach(httpSections) { section in
                                    if section.isGroup, let first = section.items.first {
                                        let isExpanded = expandedGroups.contains(section.id)
                                        let statusCodes = Array(Set(section.items.compactMap { log in
                                            log.statusCode.map(String.init) ?? (log.error != nil ? "ERROR" : nil)
                                        })).sorted().prefix(2)
                                        let secondaryLabel: String? = {
                                            if statusCodes.count == 1 && first.statusCode == 200 { return "200 OK" }
                                            return statusCodes.isEmpty ? nil : statusCodes.joined(separator: " / ")
                                        }()
                                        let durations = section.items.compactMap(\.durationMs)
                                        let avgText: String? = durations.isEmpty ? nil : "Average: \(durations.reduce(0, +) / Int64(durations.count)) ms"
                                        let hasError = section.items.contains { $0.error != nil || ($0.statusCode ?? 0) >= 400 }
                                        let hasUnseen = section.items.contains { !store.seenItemIds.contains($0.id) }
                                        AppTraceGroupCard(
                                            title: "\(first.method) \(first.path.components(separatedBy: "?").first ?? first.path)",
                                            subtitle: first.host.isEmpty ? nil : first.host,
                                            countLabel: "\(section.count) CALLS",
                                            secondaryLabel: secondaryLabel,
                                            statsLabel: avgText,
                                            accentColor: hasError ? palette.error : palette.primary,
                                            showIndicatorDot: hasUnseen,
                                            isExpanded: isExpanded,
                                            onToggleExpanded: {
                                                if isExpanded { expandedGroups.remove(section.id) }
                                                else { expandedGroups.insert(section.id) }
                                            }
                                        ) {
                                            ForEach(section.items) { log in
                                                NavigationLink(destination: networkDestination(log).onAppear { store.markSeen(id: log.id) }) {
                                                    networkFeedCard(log)
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    } else if let log = section.items.first {
                                        NavigationLink(destination: networkDestination(log).onAppear { store.markSeen(id: log.id) }) {
                                            networkFeedCard(log)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            if categoryIndex != 1 {
                                ForEach(eventSections) { section in
                                    if section.isGroup, let first = section.items.first {
                                        let isExpanded = expandedGroups.contains(section.id)
                                        let blockedValues = section.items.compactMap(\.blockedMs)
                                        let maxBlocked = blockedValues.max()
                                        let isCrashlyticsWarning = first.type == .event && (
                                            first.meta.localizedCaseInsensitiveContains("crashlytics")
                                                || first.title.localizedCaseInsensitiveContains("non_fatal")
                                        )
                                        let accent: Color = {
                                            switch first.type {
                                            case .crash: return palette.error
                                            case .anr: return palette.warning
                                            case .event: return isCrashlyticsWarning ? palette.warning : palette.info
                                            }
                                        }()
                                        let secondaryLabel: String? = {
                                            switch first.type {
                                            case .crash: return first.secondaryLabel
                                            case .anr: return "ANR"
                                            case .event: return first.meta.isEmpty ? nil : first.meta
                                            }
                                        }()
                                        let hasUnseen = section.items.contains { !store.seenItemIds.contains($0.id) }
                                        AppTraceGroupCard(
                                            title: first.title.isEmpty ? first.type.badgeLabel : first.title,
                                            subtitle: first.subtitle.isEmpty ? (first.meta.isEmpty ? nil : first.meta) : first.subtitle,
                                            countLabel: "\(section.count) \(first.type.badgeLabel)",
                                            secondaryLabel: secondaryLabel,
                                            statsLabel: maxBlocked.map { "max \($0) ms" },
                                            accentColor: accent,
                                            showIndicatorDot: hasUnseen,
                                            isExpanded: isExpanded,
                                            onToggleExpanded: {
                                                if isExpanded { expandedGroups.remove(section.id) }
                                                else { expandedGroups.insert(section.id) }
                                            }
                                        ) {
                                            ForEach(section.items) { event in
                                                NavigationLink(destination: eventDestination(event).onAppear { store.markSeen(id: event.id) }) {
                                                    eventFeedCard(event)
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    } else if let event = section.items.first {
                                        NavigationLink(destination: eventDestination(event).onAppear { store.markSeen(id: event.id) }) {
                                            eventFeedCard(event)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .background(Color.clear)
                }
            }
    }

    private func networkFeedCard(_ log: NetworkLog) -> some View {
        let isSeen = store.seenItemIds.contains(log.id)
        let tone = palette.statusTone(code: log.statusCode, hasError: log.error != nil)
        let statusColor = palette.toneFg(tone)
        let badge = log.statusCode.map(String.init) ?? (log.error != nil ? "ERR" : "...")
        let pathColor = (log.isServerOrNetworkError || log.isClientError) ? statusColor : palette.onSurface
        let rowBg = !isSeen ? palette.primaryTint.opacity(palette.isDark ? 0.38 : 0.50) : palette.surface.opacity(palette.isDark ? 0.16 : 0.42)
        let timeText = formattedTime(log.requestTimeMillis)
        let durText = log.durationMs.map { "\($0) ms" } ?? "—"
        let sizeText = formatBytes(log.requestSizeBytes + log.responseSizeBytes)
        let hostOrTag = log.isMocked ? "MOCKED" : (log.isCached ? "\(log.host) • CACHED" : log.host)

        return HStack(spacing: 0) {
            Rectangle()
                .fill(!isSeen ? palette.primary : .clear)
                .frame(width: 2)
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 12) {
                    // Left status column: 44pt in Compact (`162`), 52pt in Standard (`157`)
                    HStack(spacing: 5) {
                        if !isSeen {
                            Circle()
                                .fill(palette.primary)
                                .frame(width: 7, height: 7)
                        }
                        Text(badge)
                            .font(.system(size: store.settings.compactFeedEnabled ? 14 : 16, weight: .semibold).monospacedDigit())
                            .foregroundStyle(statusColor)
                    }
                    .frame(width: store.settings.compactFeedEnabled ? 44 : 52, alignment: .leading)
                    .frame(maxHeight: .infinity, alignment: store.settings.compactFeedEnabled ? .center : .top)
                    .padding(.top, store.settings.compactFeedEnabled ? 0 : 2)

                    VStack(alignment: .leading, spacing: store.settings.compactFeedEnabled ? 2 : 4) {
                        Text("\(log.method) \(log.path)")
                            .font(store.settings.compactFeedEnabled ? AppTraceFonts.title(13, weight: .semibold) : AppTraceFonts.title(14, weight: .semibold))
                            .foregroundStyle(pathColor)
                            .lineLimit(store.settings.compactFeedEnabled ? 1 : 2)

                        if store.settings.compactFeedEnabled {
                            Text("\(timeText) · \(durText) · \(sizeText)")
                                .font(AppTraceFonts.monoSm.monospacedDigit())
                                .foregroundStyle(palette.onSurfaceVariant)
                                .lineLimit(1)
                        } else {
                            HStack(spacing: 4) {
                                if log.url.lowercased().hasPrefix("https://") {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(palette.info)
                                }
                                Text(hostOrTag)
                                    .font(.system(size: 12))
                                    .foregroundStyle(log.isCached ? palette.info : palette.onSurfaceVariant)
                                    .lineLimit(1)
                            }

                            HStack {
                                Text(timeText)
                                Spacer()
                                Text(durText)
                                Spacer()
                                Text(sizeText)
                            }
                            .font(AppTraceFonts.monoSm.monospacedDigit())
                            .foregroundStyle(palette.onSurfaceVariant)
                            .padding(.top, 2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: AppTraceSymbols.forward)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.55))
                }
                .padding(.horizontal, AppTraceChromeMetrics.gutterLg)
                .padding(.vertical, store.settings.compactFeedEnabled ? 9 : 12)

                Rectangle()
                    .fill(palette.outlineVariant.opacity(0.5))
                    .frame(height: 0.5)
            }
        }
        .background(rowBg)
    }

    private func eventFeedCard(_ event: TraceEvent) -> some View {
        let isSeen = store.seenItemIds.contains(event.id)
        let rowBg = !isSeen ? palette.primaryTint.opacity(palette.isDark ? 0.38 : 0.50) : palette.surface.opacity(palette.isDark ? 0.16 : 0.42)
        let timeText = formattedTime(event.timestampMillis)
        let frameCount = (event.stackTrace ?? "")
            .components(separatedBy: .newlines)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
            .count

        return HStack(spacing: 0) {
            Rectangle()
                .fill(!isSeen ? palette.primary : .clear)
                .frame(width: 2)
            VStack(spacing: 0) {
                HStack(alignment: .center, spacing: 12) {
                    // Left 52pt column matching Stitch iOS Crash / Hang / Event rows
                    Group {
                        switch event.type {
                        case .crash:
                            Text("CRASH")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.error)
                        case .anr:
                            Text("HANG")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(palette.warning)
                        case .event:
                            Text("EVT")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(palette.info)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(palette.infoSoft, in: RoundedRectangle(cornerRadius: 5))
                        }
                    }
                    .frame(width: 52, alignment: .leading)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 4) {
                        if event.type == .event {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Text(event.title)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(palette.onSurface)
                                    .lineLimit(store.settings.compactFeedEnabled ? 1 : 2)
                                Spacer(minLength: 4)
                                if !event.meta.isEmpty {
                                    Text(event.meta)
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(palette.info)
                                        .lineLimit(1)
                                }
                            }
                            if !event.subtitle.isEmpty {
                                Text(event.subtitle)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurfaceVariant)
                                    .lineLimit(store.settings.compactFeedEnabled ? 1 : 2)
                            }
                            if !store.settings.compactFeedEnabled {
                                Text(timeText)
                                    .font(.system(size: 12).monospacedDigit())
                                    .foregroundStyle(palette.onSurfaceVariant)
                                    .padding(.top, 2)
                            }
                        } else {
                            let isCrash = event.type == .crash
                            let titleColor = isCrash ? palette.error : palette.warning
                            let rightMeta = isCrash
                                ? (frameCount > 0 ? "\(frameCount) frames" : event.meta)
                                : (event.blockedMs.map { String(format: "%.2fs", Double($0) / 1000.0) } ?? "Thread 0")
                            let middleMeta = isCrash ? "Fatal" : (event.meta.isEmpty ? "Main Thread" : event.meta)

                            Text(event.title)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(titleColor)
                                .lineLimit(store.settings.compactFeedEnabled ? 1 : 2)
                            if !event.subtitle.isEmpty {
                                Text(event.subtitle)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.onSurfaceVariant)
                                    .lineLimit(1)
                            }
                            if !store.settings.compactFeedEnabled {
                                HStack {
                                    Text(timeText)
                                    Spacer()
                                    Text(middleMeta)
                                    Spacer()
                                    Text(rightMeta)
                                }
                                .font(.system(size: 12).monospacedDigit())
                                .foregroundStyle(palette.onSurfaceVariant)
                                .padding(.top, 2)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.55))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, store.settings.compactFeedEnabled ? 9 : 12)

                Rectangle()
                    .fill(palette.outlineVariant.opacity(0.5))
                    .frame(height: 0.5)
            }
        }
        .background(rowBg)
    }

    private func formattedTime(_ epochMs: Int64) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter.string(from: Date(timeIntervalSince1970: Double(epochMs) / 1000))
    }

    private func formatBytes(_ bytes: Int64) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        return String(format: "%.1f kB", Double(bytes) / 1024.0)
    }
}
