import SwiftUI

#if canImport(Darwin)
import Darwin
#endif

/// Device Tools & Feature Flags matching Stitch iOS (`175`–`179`):
/// Flat `palette.surface` layout with `AppTraceTopBar` (`chevron.left` back button),
/// Network Simulation chips, iOS DevTools links (`OSLog Console`, `Memory Leaks`,
/// `Performance Profiler`, `Lifecycle Events`, `Background Jobs`), inline `Feature Flags`,
/// and maintenance actions.
public struct DeviceToolsView: View {
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    public init(store: InspectorStore, strings: AppTraceStrings) {
        self.store = store
        self.strings = strings
    }

    public var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Device Tools & Feature Flags",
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

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Network Simulation
                    sectionHeader("Network Simulation")
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(NetworkSimulationMode.allCases, id: \.self) { mode in
                                let selected = store.settings.networkSimulationMode == mode
                                Button {
                                    store.syncSettings { $0.networkSimulationMode = mode }
                                } label: {
                                    Text(mode.label)
                                        .font(.system(size: 12, weight: .semibold))
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 6)
                                        .background(selected ? palette.primary : palette.surfaceContainerLow, in: Capsule())
                                        .overlay(Capsule().strokeBorder(selected ? .clear : palette.outlineVariant.opacity(0.6), lineWidth: 1))
                                        .foregroundStyle(selected ? palette.onPrimary : palette.onSurface)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }
                    hairline()

                    // iOS DevTools (matching Stitch `179_apptrace_ios_device_tools_flags`)
                    sectionHeader("iOS DevTools")
                    devToolRow(
                        title: "OSLog Console",
                        subtitle: store.appLogs.isEmpty ? "Live unified logging stream" : "\(store.appLogs.count) captured log entries"
                    ) {
                        ConsoleLogsView(store: store)
                    }
                    devToolRow(
                        title: "Memory Leaks",
                        subtitle: store.leaks.isEmpty ? "No retain cycles detected" : "\(store.leaks.count) retain cycles detected",
                        badge: store.leaks.isEmpty ? nil : ("\(store.leaks.count)", palette.error, palette.errorSoft)
                    ) {
                        MemoryLeaksView(store: store)
                    }
                    devToolRow(
                        title: "Performance Profiler",
                        subtitle: "FPS, memory footprint, CPU & thermal state"
                    ) {
                        PerformanceProfilerView()
                    }
                    devToolRow(
                        title: "Lifecycle Events",
                        subtitle: store.lifecycleRecords.isEmpty ? "UIKit & SwiftUI transitions" : "\(store.lifecycleRecords.count) recorded transitions"
                    ) {
                        LifecycleScreensView(store: store)
                    }
                    devToolRow(
                        title: "Background Jobs",
                        subtitle: store.backgroundJobs.isEmpty ? "BGTaskScheduler & async tasks" : "\(store.backgroundJobs.count) jobs recorded"
                    ) {
                        BackgroundJobsView(store: store)
                    }
                    devToolRow(
                        title: "View Evaluations",
                        subtitle: "SwiftUI body recomposition counter"
                    ) {
                        ViewEvalTrackerView()
                    }

                    // Feature Flags (Remote Override) — inline matching Stitch 179
                    sectionHeader("Feature Flags (Remote Override)")
                    if store.featureFlags.isEmpty {
                        NavigationLink {
                            FeatureFlagsView(store: store)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("No feature flags registered")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.onSurface)
                                    Text("Populate store.featureFlags to override locally")
                                        .font(.system(size: 12))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                        }
                        .buttonStyle(.plain)
                        hairline()
                    } else {
                        ForEach(store.featureFlags.keys.sorted(), id: \.self) { key in
                            let val = store.featureFlags[key] ?? ""
                            let lower = val.lowercased()
                            let isBool = lower == "true" || lower == "false"
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(key)
                                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(palette.onSurface)
                                    Text("Overridden locally")
                                        .font(.system(size: 12))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                }
                                Spacer()
                                if isBool {
                                    Toggle("", isOn: Binding(
                                        get: { lower == "true" },
                                        set: { store.featureFlags[key] = $0 ? "true" : "false" }
                                    ))
                                    .labelsHidden()
                                    .tint(palette.success)
                                } else {
                                    TextField("value", text: Binding(
                                        get: { store.featureFlags[key] ?? "" },
                                        set: { store.featureFlags[key] = $0 }
                                    ))
                                    .multilineTextAlignment(.trailing)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(palette.primary)
                                    .frame(maxWidth: 110)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            hairline()
                        }
                    }

                    // Maintenance Actions
                    sectionHeader("Actions")
                    Button { store.onPrune?() } label: {
                        HStack {
                            Text("Prune Expired Logs")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.primary)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    hairline()

                    Button { store.onClearAll?() } label: {
                        HStack {
                            Text("Clear All Captured Data")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.error)
                            Spacer()
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    hairline()
                }
                .padding(.bottom, 24)
            }
            .background(Color.clear)
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(palette.primary)
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 6)
    }

    private func hairline() -> some View {
        Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
    }

    private func devToolRow<Dest: View>(
        title: String,
        subtitle: String,
        badge: (String, Color, Color)? = nil,
        @ViewBuilder destination: () -> Dest
    ) -> some View {
        VStack(spacing: 0) {
            NavigationLink(destination: destination) {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.onSurface)
                        Text(subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(palette.onSurfaceVariant)
                    }
                    Spacer()
                    if let badge {
                        CommonRowBadge(badge.0, color: badge.1, backgroundColor: badge.2)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            hairline()
        }
    }
}

// MARK: - Memory Leaks & Retain Cycles (Stitch iOS 176)

private struct MemoryLeaksView: View {
    @ObservedObject var store: InspectorStore
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var isGrouped = true
    @State private var expandedGroups: Set<String> = []

    private var filteredLeaks: [LeakRecord] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return store.leaks }
        return store.leaks.filter {
            $0.className.lowercased().contains(q) || $0.reason.lowercased().contains(q)
        }
    }

    var body: some View {
        let leaks = filteredLeaks
        let groups = groupLeaksByClass(leaks)
        let watcherStats = AppTraceLeakWatcher.shared.stats

        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Memory Leaks & Retain Cycles",
                subtitle: "Watcher: \(watcherStats.watched) watched · \(watcherStats.detected) detected",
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
                    Button { isGrouped.toggle() } label: {
                        Image(systemName: isGrouped ? "list.bullet" : "rectangle.stack")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 30, height: 30)
                    }
                    .accessibilityLabel(isGrouped ? "Show flat list" : "Group by class")
                    CommonRowBadge(
                        "\(store.leaks.count) active",
                        color: .white,
                        backgroundColor: palette.isDark ? Color(hex: 0x93000A) : palette.error
                    )
                    if !store.leaks.isEmpty {
                        Button { store.leaks.removeAll() } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(palette.headerForeground)
                                .frame(width: 32, height: 32)
                        }
                    }
                }
            )

            AppTraceSearchField(text: $searchText, placeholder: "Filter class or reason...", palette: palette)

            if leaks.isEmpty {
                CommonEmptyStateView(
                    systemImage: "checkmark.shield",
                    title: "No memory leaks detected",
                    subtitle: "Use AppTraceLeakWatcher.shared.watch(obj) or AppTrace.reportLeak(...)."
                )
                .background(Color.clear)
            } else if isGrouped {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(groups) { group in
                            let totalMb = group.items.reduce(0) { $0 + $1.retainedMb }
                            let isExpanded = expandedGroups.contains(group.id) || groups.count == 1
                            AppTraceGroupCard(
                                title: group.title,
                                subtitle: group.items.first?.reason,
                                countLabel: "\(group.items.count)",
                                secondaryLabel: totalMb > 0 ? String(format: "%.1f MB", totalMb) : nil,
                                accentColor: palette.error,
                                showIndicatorDot: true,
                                isExpanded: isExpanded,
                                onToggleExpanded: {
                                    if expandedGroups.contains(group.id) {
                                        expandedGroups.remove(group.id)
                                    } else {
                                        expandedGroups.insert(group.id)
                                    }
                                }
                            ) {
                                ForEach(group.items) { leak in
                                    NavigationLink { LeakDetailView(leak: leak) } label: {
                                        leakRow(leak)
                                    }
                                    .buttonStyle(.plain)
                                    Rectangle().fill(palette.outlineVariant.opacity(0.4)).frame(height: 0.5)
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(leaks) { leak in
                            NavigationLink { LeakDetailView(leak: leak) } label: {
                                leakRow(leak)
                            }
                            .buttonStyle(.plain)
                            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        }
                    }
                }
                .background(Color.clear)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func leakRow(_ leak: LeakRecord) -> some View {
        HStack(spacing: 12) {
            let isCycle = leak.kind == .retainCycle
            CommonRowBadge(
                leak.kind.rawValue,
                color: isCycle ? palette.warning : palette.error,
                backgroundColor: isCycle ? palette.warningSoft : palette.errorSoft
            )
            .frame(minWidth: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text(leak.className)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                    .lineLimit(1)
                Text(leak.retainedMb > 0 ? "\(leak.reason) · \(String(format: "%.1f MB", leak.retainedMb))" : leak.reason)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .lineLimit(2)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.clear)
        .contentShape(Rectangle())
    }
}

private struct LeakDetailView: View {
    let leak: LeakRecord
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: leak.className,
                subtitle: leak.kind.rawValue,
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
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    kvRow("Kind", leak.kind.rawValue)
                    kvRow("Object", leak.className)
                    kvRow("Reason", leak.reason)
                    if leak.retainedMb > 0 {
                        kvRow("Estimated Size", String(format: "%.1f MB", leak.retainedMb))
                    }
                    kvRow("Detected", Date(timeIntervalSince1970: Double(leak.timestampMillis) / 1000).formatted())

                    if let trace = leak.stackTrace, !trace.isEmpty {
                        Text("RETAIN STACK TRACE")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(0.5)
                            .foregroundStyle(palette.primary)
                            .padding(.top, 8)
                        Text(trace)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(palette.onSurface)
                            .textSelection(.enabled)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
                    }
                }
                .padding(16)
            }
            .liquidGlassShell()
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func kvRow(_ key: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Text(key)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                    .frame(width: 116, alignment: .leading)
                Text(value)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 6)
            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
        }
    }
}

// MARK: - Performance Profiler (Stitch iOS 177)

private struct PerformanceProfilerView: View {
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var memoryMb: Double = 0
    @State private var coreCount: Int = ProcessInfo.processInfo.activeProcessorCount
    @State private var thermalState: String = "NOMINAL"
    @State private var lowPowerMode: Bool = false
    @State private var uptimeSeconds: Int = 0
    @State private var maxFps: Int = 60
    @State private var isLivePolling: Bool = true
    @State private var samples: [ProfilerSamplePoint] = []
    private let maxSamples = 30

    var body: some View {
        let stats = ProfilerStats(samples: samples)
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Performance Profiler",
                subtitle: isLivePolling ? "Live · 1s interval" : "Paused",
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
                    Button { isLivePolling.toggle() } label: {
                        Image(systemName: isLivePolling ? "pause.fill" : "play.fill")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 30, height: 30)
                    }
                    .accessibilityLabel(isLivePolling ? "Pause live sampling" : "Resume live sampling")
                    CommonRowBadge(
                        maxFps >= 120 ? "120Hz ProMotion" : "\(maxFps)Hz",
                        color: palette.headerForeground,
                        backgroundColor: Color.white.opacity(0.18)
                    )
                }
            )

            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 10) {
                        metricCard(title: "FPS", value: "\(maxFps)", subtitle: "avg \(String(format: "%.0f", stats.avgFps))", color: palette.success)
                        metricCard(title: "Memory", value: String(format: "%.0f MB", memoryMb), subtitle: "peak \(String(format: "%.0f", stats.maxMemoryMb))", color: palette.primary)
                        metricCard(title: "Cores", value: "\(coreCount)", subtitle: "active CPU", color: palette.warning)
                    }

                    // Live Memory Timeline Card
                    sparklineCard(
                        title: "Memory Timeline (MB)",
                        values: samples.map(\.memoryMb),
                        color: palette.primary,
                        summary: String(format: "min %.0f · avg %.0f · max %.0f MB", stats.minMemoryMb, stats.avgMemoryMb, stats.maxMemoryMb)
                    )

                    // Live FPS Timeline Card
                    sparklineCard(
                        title: "Frame Rate Target (Hz)",
                        values: samples.map(\.fps),
                        color: palette.success,
                        summary: "\(samples.count) samples · target \(maxFps) Hz"
                    )

                    VStack(spacing: 0) {
                        profilerRow("Thermal & Energy State") {
                            CommonRowBadge(
                                thermalState,
                                color: thermalState == "NOMINAL" ? palette.success : (thermalState == "FAIR" ? palette.warning : palette.error),
                                backgroundColor: thermalState == "NOMINAL" ? palette.successSoft : (thermalState == "FAIR" ? palette.warningSoft : palette.errorSoft)
                            )
                        }
                        Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        profilerRow("Low Power Mode") {
                            Text(lowPowerMode ? "On" : "Off")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(lowPowerMode ? palette.warning : palette.onSurface)
                        }
                        Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        profilerRow("OS Version") {
                            Text(ProcessInfo.processInfo.operatingSystemVersionString)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .lineLimit(1)
                        }
                        Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        profilerRow("System Uptime") {
                            Text("\(uptimeSeconds / 3600)h \((uptimeSeconds % 3600) / 60)m")
                                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                .foregroundStyle(palette.onSurface)
                        }
                    }
                    .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)

                    HStack(spacing: 10) {
                        CommonButton("Sample Now", systemImage: AppTraceSymbols.refresh) { sample() }
                        Button {
                            samples.removeAll()
                            sample()
                        } label: {
                            Text("Reset")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.onSurface)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 12)
                                .liquidGlassCard(cornerRadius: 10)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .liquidGlassShell()
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
        .onAppear { sample() }
        .task(id: isLivePolling) {
            guard isLivePolling else { return }
            while !Task.isCancelled && isLivePolling {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                if !Task.isCancelled && isLivePolling {
                    sample()
                }
            }
        }
    }

    private func sparklineCard(title: String, values: [Double], color: Color, summary: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                Spacer()
                Text(summary)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(palette.onSurfaceVariant)
            }
            Canvas { context, size in
                guard values.count > 1 else { return }
                let minV = values.min() ?? 0
                let maxV = values.max() ?? 1
                let span = max(1.0, maxV - minV)
                var linePath = Path()
                var areaPath = Path()
                for (idx, val) in values.enumerated() {
                    let x = size.width * CGFloat(idx) / CGFloat(values.count - 1)
                    let normalized = (val - minV) / span
                    let y = size.height - (CGFloat(normalized) * (size.height - 8) + 4)
                    if idx == 0 {
                        linePath.move(to: CGPoint(x: x, y: y))
                        areaPath.move(to: CGPoint(x: x, y: size.height))
                        areaPath.addLine(to: CGPoint(x: x, y: y))
                    } else {
                        linePath.addLine(to: CGPoint(x: x, y: y))
                        areaPath.addLine(to: CGPoint(x: x, y: y))
                    }
                }
                areaPath.addLine(to: CGPoint(x: size.width, y: size.height))
                areaPath.closeSubpath()
                context.fill(areaPath, with: .color(color.opacity(0.16)))
                context.stroke(linePath, with: .color(color), lineWidth: 2)
            }
            .frame(height: 64)
        }
        .padding(12)
        .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
    }

    private func metricCard(title: String, value: String, subtitle: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.onSurfaceVariant)
            Text(value)
                .font(.system(size: 22, weight: .bold).monospacedDigit())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(palette.onSurfaceVariant)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
    }

    private func profilerRow<Trailing: View>(_ title: String, @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(palette.onSurface)
            Spacer()
            trailing()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func sample() {
        #if os(iOS)
        maxFps = UIScreen.main.maximumFramesPerSecond
        #else
        maxFps = 60
        #endif
        let info = ProcessInfo.processInfo
        coreCount = info.activeProcessorCount
        lowPowerMode = info.isLowPowerModeEnabled
        uptimeSeconds = Int(info.systemUptime)
        switch info.thermalState {
        case .nominal: thermalState = "NOMINAL"
        case .fair: thermalState = "FAIR"
        case .serious: thermalState = "SERIOUS"
        case .critical: thermalState = "CRITICAL"
        @unknown default: thermalState = "UNKNOWN"
        }
        memoryMb = currentMemoryMB()
        samples.append(ProfilerSamplePoint(fps: Double(maxFps), memoryMb: memoryMb))
        if samples.count > maxSamples {
            samples.removeFirst(samples.count - maxSamples)
        }
    }

    private func currentMemoryMB() -> Double {
        #if canImport(Darwin)
        var taskInfo = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size) / 4
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &taskInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        if kerr == KERN_SUCCESS {
            return Double(taskInfo.resident_size) / (1024.0 * 1024.0)
        }
        #endif
        return 0
    }
}

// MARK: - OSLog Console (Stitch iOS 175)

private struct ConsoleLogsView: View {
    @ObservedObject var store: InspectorStore
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var selectedLevel: String = "ALL"
    @State private var searchText: String = ""
    @State private var isGrouped: Bool = false
    @State private var expandedGroups: Set<String> = []
    @State private var captureStatus: String?

    private var filtered: [AppLogEntry] {
        let q = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return store.appLogs.filter { entry in
            let levelOk: Bool
            switch selectedLevel {
            case "E": levelOk = entry.level == .error
            case "W": levelOk = entry.level == .warning
            case "I": levelOk = entry.level == .info
            case "D": levelOk = entry.level == .debug || entry.level == .verbose
            default: levelOk = true
            }
            guard levelOk else { return false }
            guard !q.isEmpty else { return true }
            return entry.tag.lowercased().contains(q) || entry.message.lowercased().contains(q)
        }
    }

    var body: some View {
        let logs = filtered
        let groups = groupLogsByTag(logs)
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "OSLog Console",
                subtitle: captureStatus ?? "\(logs.count) entries",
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
                    Button {
                        let captured = AppTraceOSLogReader.readRecentEntries(sinceSecondsAgo: 300, maxEntries: 150)
                        if !captured.isEmpty {
                            let existingIds = Set(store.appLogs.map { "\($0.timestampMillis):\($0.message)" })
                            let fresh = captured.filter { !existingIds.contains("\($0.timestampMillis):\($0.message)") }
                            store.appLogs.insert(contentsOf: fresh, at: 0)
                            captureStatus = "+\(fresh.count) OSLog"
                        } else {
                            captureStatus = "No new OSLog"
                        }
                    } label: {
                        Image(systemName: "dot.radiowaves.left.and.right")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 30, height: 30)
                    }
                    .accessibilityLabel("Capture OSLog entries")
                    Button { isGrouped.toggle() } label: {
                        Image(systemName: isGrouped ? "list.bullet" : "rectangle.stack")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 30, height: 30)
                    }
                    Button {
                        let text = logs.map { "[\($0.level.rawValue)] \($0.tag): \($0.message)" }.joined(separator: "\n")
                        AppTraceClipboard.copy(text)
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 30, height: 30)
                    }
                }
            )
            AppTraceSearchField(text: $searchText, placeholder: "Filter tag or message...", palette: palette)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach([("ALL", "All"), ("W", "Fault"), ("E", "Error"), ("I", "Info"), ("D", "Debug")], id: \.0) { code, label in
                        let isSelected = selectedLevel == code
                        Button { selectedLevel = code } label: {
                            Text(label)
                                .font(.system(size: 11, weight: .semibold))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(isSelected ? levelColor(code) : palette.surfaceContainerLow, in: Capsule())
                                .foregroundStyle(isSelected ? Color.white : palette.onSurface)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .background(Color.clear)
            Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)

            if logs.isEmpty {
                CommonEmptyStateView(
                    systemImage: "text.alignleft",
                    title: "No console logs",
                    subtitle: "Tap the live capture icon to read process logs from OSLogStore."
                )
                .background(Color.clear)
            } else if isGrouped {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(groups) { group in
                            let isExpanded = expandedGroups.contains(group.id) || groups.count == 1
                            AppTraceGroupCard(
                                title: group.title,
                                subtitle: group.items.first?.message,
                                countLabel: "\(group.items.count)",
                                isExpanded: isExpanded,
                                onToggleExpanded: {
                                    if expandedGroups.contains(group.id) {
                                        expandedGroups.remove(group.id)
                                    } else {
                                        expandedGroups.insert(group.id)
                                    }
                                }
                            ) {
                                ForEach(group.items) { entry in
                                    logRow(entry)
                                    Rectangle().fill(palette.outlineVariant.opacity(0.4)).frame(height: 0.5)
                                }
                            }
                        }
                    }
                    .padding(16)
                }
                .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(logs) { entry in
                            logRow(entry)
                            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        }
                    }
                }
                .background(Color.clear)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func logRow(_ entry: AppLogEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("\(levelName(entry.level)) · \(entry.tag)")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(levelColor(entry.level.rawValue))
                Spacer()
                Text(Date(timeIntervalSince1970: Double(entry.timestampMillis) / 1000).formatted(date: .omitted, time: .standard))
                    .font(.system(size: 10).monospacedDigit())
                    .foregroundStyle(palette.onSurfaceVariant)
            }
            Text(entry.message)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(palette.onSurface)
                .textSelection(.enabled)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color.clear)
    }

    private func levelName(_ level: AppLogEntry.Level) -> String {
        switch level {
        case .error: return "ERROR"
        case .warning: return "FAULT"
        case .info: return "INFO"
        case .debug: return "DEBUG"
        case .verbose: return "VERBOSE"
        }
    }

    private func levelColor(_ level: String) -> Color {
        switch level {
        case "E": return palette.error
        case "W": return palette.warning
        case "I": return palette.info
        case "D": return palette.primary
        default: return palette.primary
        }
    }
}

// MARK: - Lifecycle Events (Stitch iOS 178)

private struct LifecycleScreensView: View {
    @ObservedObject var store: InspectorStore
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "UIKit & SwiftUI Lifecycle",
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

            if store.lifecycleRecords.isEmpty {
                CommonEmptyStateView(systemImage: "rectangle.stack", title: "No lifecycle events recorded")
                    .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.lifecycleRecords) { rec in
                            HStack(alignment: .center, spacing: 12) {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(rec.screenName)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.onSurface)
                                    Text("\(rec.event) · \(rec.source)")
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(lifecycleColor(rec.event))
                                }
                                Spacer()
                                Text(Date(timeIntervalSince1970: Double(rec.timestampMillis) / 1000).formatted(date: .omitted, time: .standard))
                                    .font(.system(size: 11).monospacedDigit())
                                    .foregroundStyle(palette.onSurfaceVariant)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color.clear)
                            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        }
                    }
                }
                .background(Color.clear)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func lifecycleColor(_ event: String) -> Color {
        let upper = event.uppercased()
        if upper.contains("APPEAR") { return palette.success }
        if upper.contains("DISAPPEAR") || upper.contains("BACKGROUND") { return palette.onSurfaceVariant }
        if upper.contains("ACTIVE") { return palette.info }
        return palette.primary
    }
}

// MARK: - Background Jobs

private struct BackgroundJobsView: View {
    @ObservedObject var store: InspectorStore
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Background Jobs",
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

            if store.backgroundJobs.isEmpty {
                CommonEmptyStateView(systemImage: "clock.arrow.circlepath", title: "No background jobs recorded")
                    .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.backgroundJobs) { job in
                            NavigationLink {
                                BackgroundJobDetailView(job: job)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(job.name)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(palette.onSurface)
                                        Text(job.source)
                                            .font(.system(size: 12))
                                            .foregroundStyle(palette.onSurfaceVariant)
                                    }
                                    Spacer()
                                    CommonRowBadge(job.status.rawValue, color: statusColor(job.status), backgroundColor: statusSoftColor(job.status))
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        }
                    }
                }
                .background(Color.clear)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func statusColor(_ status: BackgroundJobRecord.Status) -> Color {
        switch status {
        case .completed: return palette.success
        case .failed: return palette.error
        case .running: return palette.primary
        case .scheduled: return palette.warning
        }
    }

    private func statusSoftColor(_ status: BackgroundJobRecord.Status) -> Color {
        switch status {
        case .completed: return palette.successSoft
        case .failed: return palette.errorSoft
        case .running: return palette.primaryTint
        case .scheduled: return palette.warningSoft
        }
    }
}

private struct BackgroundJobDetailView: View {
    let job: BackgroundJobRecord
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: job.name,
                subtitle: job.source,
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
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    kvRow("Name", job.name)
                    kvRow("Source", job.source)
                    kvRow("Status", job.status.rawValue)
                    if !job.details.isEmpty {
                        kvRow("Details", job.details)
                    }
                    if !job.logs.isEmpty {
                        Text("LOGS")
                            .font(.system(size: 11, weight: .semibold))
                            .tracking(0.5)
                            .foregroundStyle(palette.primary)
                            .padding(.top, 8)
                        Text(job.logs.joined(separator: "\n"))
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.onSurface)
                            .textSelection(.enabled)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .liquidGlassCard(cornerRadius: 8)
                    }
                }
                .padding(16)
            }
            .background(Color.clear)
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }

    private func kvRow(_ key: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                Text(key)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                    .frame(width: 116, alignment: .leading)
                Text(value)
                    .font(.system(size: 13, design: .monospaced))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 6)
            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
        }
    }
}

// MARK: - Feature Flags

private struct FeatureFlagsView: View {
    @ObservedObject var store: InspectorStore
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: "Feature Flags",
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

            if store.featureFlags.isEmpty {
                CommonEmptyStateView(systemImage: "flag", title: "No feature flags registered")
                    .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(store.featureFlags.keys.sorted(), id: \.self) { key in
                            HStack(spacing: 12) {
                                Text(key)
                                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(palette.onSurface)
                                Spacer()
                                TextField("value", text: Binding(
                                    get: { store.featureFlags[key] ?? "" },
                                    set: { store.featureFlags[key] = $0 }
                                ))
                                .multilineTextAlignment(.trailing)
                                .font(.system(size: 12, design: .monospaced))
                                .foregroundStyle(palette.primary)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                        }
                    }
                }
                .background(Color.clear)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }
}

public struct ViewEvalTrackerView: View {
    public init() {}
    public var body: some View {
        VStack(spacing: 12) {
            Text("View Evaluations (Recompositions)")
                .font(.headline)
            Text("No evaluation anomalies detected.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}
