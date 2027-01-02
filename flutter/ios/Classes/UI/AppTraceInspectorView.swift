import SwiftUI

#if canImport(LocalAuthentication)
import LocalAuthentication
#endif

/// Draggable floating bubble with Event (left-center amber), API (top-right blue),
/// and Crash/ANR (bottom-right red) badges matching AppTrace Android.
public struct AppTraceFloatingBubbleView: View {
    @ObservedObject public var store: InspectorStore
    @State private var offset: CGSize = .zero
    @GestureState private var dragTranslation: CGSize = .zero

    public init(store: InspectorStore) { self.store = store }

    public var body: some View {
        HStack(spacing: 10) {
            if let peek = latestPeekText {
                HStack(spacing: 6) {
                    Circle().fill(peek.isError ? AppTraceColors.error : AppTraceColors.primary).frame(width: 7, height: 7)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(peek.title)
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundStyle(peek.isError ? AppTraceColors.error : .primary)
                            .lineLimit(1)
                        Text(peek.subtitle).font(.system(size: 10)).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.gray.opacity(0.25), lineWidth: 1))
                .frame(maxWidth: 200)
                .shadow(radius: 4, y: 2)
                .onTapGesture { store.isInspectorPresented = true }
            }

            ZStack {
                Circle()
                    .fill(AppTraceColors.primary)
                    .frame(width: 52, height: 52)
                    .overlay(Circle().strokeBorder(Color.white, lineWidth: 2))
                    .shadow(color: .black.opacity(0.22), radius: 6, y: 3)

                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(.white)

                if store.eventCount > 0 {
                    badgePill(icon: "bolt.fill", count: store.eventCount, color: AppTraceColors.warning)
                        .offset(x: -28, y: 0)
                }
                if store.apiCount > 0 {
                    badgePill(icon: "arrow.up.arrow.down", count: store.apiCount, color: AppTraceColors.primary)
                        .offset(x: 20, y: -22)
                }
                if store.issueCount > 0 {
                    badgePill(icon: "ladybug.fill", count: store.issueCount, color: AppTraceColors.error)
                        .offset(x: 20, y: 22)
                }
            }
            .onTapGesture { store.isInspectorPresented = true }
        }
        .offset(x: offset.width + dragTranslation.width, y: offset.height + dragTranslation.height)
        .gesture(
            DragGesture()
                .updating($dragTranslation) { value, state, _ in state = value.translation }
                .onEnded { value in offset.width += value.translation.width; offset.height += value.translation.height }
        )
    }

    private func badgePill(icon: String, count: Int, color: Color) -> some View {
        HStack(spacing: 2) {
            Image(systemName: icon).font(.system(size: 8, weight: .bold))
            Text(count > 99 ? "99+" : "\(count)").font(.system(size: 9, weight: .bold)).monospacedDigit()
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(color, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.white, lineWidth: 1.5))
    }

    private var latestPeekText: (title: String, subtitle: String, isError: Bool)? {
        if let log = store.logs.first {
            let status = log.statusCode.map(String.init) ?? (log.error != nil ? "ERR" : "...")
            let dur = log.durationMs.map { "\($0) ms • " } ?? ""
            let isErr = log.error != nil || (log.statusCode ?? 200) >= 400
            return ("\(status) \(log.method) \(log.path)", "\(dur)Tap to inspect", isErr)
        }
        if let ev = store.events.first {
            return ("\(ev.type.badgeLabel) \(ev.title)", "Tap to inspect", ev.type != .event)
        }
        return nil
    }
}

/// Main 5-tab AppTrace iOS Inspector Hub matching Android `InspectorHubContent.kt` pixel-for-pixel:
/// Solid `#004CCD` (light) / `#191B24` (dark) top app bar with AppTrace logo badge & host subtitle,
/// flat `MinimalBottomNavBar` with `2pt` active top indicator (`Feed | Mocks | DB | cURL | Settings`),
/// and Biometric Lock gate (`LocalAuthentication`).
public struct AppTraceInspectorView: View {
    @ObservedObject public var store: InspectorStore
    @Environment(\.colorScheme) private var systemColorScheme
    @State private var selectedTab = 0
    @State private var isUnlocked = false
    @State private var authError: String?
    @State private var showSearch = false
    @State private var searchQuery = ""
    @State private var confirmClear = false
    @State private var showCopiedToast = false
    @State private var triggerNewMock = false
    @State private var triggerSavedCurls = false

    public init(store: InspectorStore? = nil) {
        self.store = store ?? MainActor.assumeIsolated { AppTrace.container.inspectorStore }
    }

    private var strings: AppTraceStrings { AppTraceStrings(language: store.settings.language) }

    private var resolvedPalette: AppTracePalette {
        switch store.settings.themeMode {
        case .light: return .light
        case .dark: return .dark
        case .system: return AppTracePalette.forScheme(systemColorScheme)
        }
    }

    private var hostAppName: String {
        let bundle = Bundle.main
        if let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String, !name.isEmpty {
            return name
        }
        if let name = bundle.object(forInfoDictionaryKey: "CFBundleName") as? String, !name.isEmpty {
            return name
        }
        return "App Trace"
    }

    private var navItems: [MinimalBottomNavBarItem] {
        [
            MinimalBottomNavBarItem(id: 0, label: strings.tabActivity, systemImage: "arrow.up.arrow.down"),
            MinimalBottomNavBarItem(id: 1, label: strings.tabMocks, systemImage: "flask"),
            MinimalBottomNavBarItem(id: 2, label: "Storage", systemImage: "cylinder.split.1x2"),
            MinimalBottomNavBarItem(id: 3, label: strings.tabCurl, systemImage: "paperplane"),
            MinimalBottomNavBarItem(id: 4, label: strings.tabSettings, systemImage: "slider.horizontal.3"),
        ]
    }

    private var headerSubtitle: String {
        switch selectedTab {
        case 0:
            if store.settings.compactFeedEnabled { return "\(hostAppName) · Compact" }
            if store.settings.groupHttpItemsEnabled { return "\(hostAppName) · Grouped" }
            return "\(hostAppName) · iOS"
        case 1: return "API Mocks · URLProtocol"
        case 2: return "Storage · UserDefaults & SwiftData"
        case 3: return "cURL Runner · URLSession"
        default: return "\(hostAppName) • Settings"
        }
    }

    private var searchPlaceholder: String {
        switch selectedTab {
        case 1: return "Search mocks..."
        case 2: return "Search tables or keys..."
        default: return strings.searchPlaceholder
        }
    }

    public var body: some View {
        let palette = resolvedPalette
        Group {
            if store.settings.biometricLockEnabled && !isUnlocked {
                faceIdLockScreen(palette: palette)
            } else {
                NavigationStack {
                    VStack(spacing: 0) {
                        AppTraceTopBar(
                            title: strings.appName,
                            subtitle: headerSubtitle,
                            palette: palette,
                            leading: {
                                AppTraceLogoBadge(size: 36)
                            },
                            actions: {
                                if selectedTab == 0 {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            showSearch.toggle()
                                            if !showSearch { searchQuery = "" }
                                        }
                                    } label: {
                                        Image(systemName: showSearch ? "xmark" : "magnifyingglass")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 30, height: 32)
                                    }
                                    .accessibilityLabel("Search activity")
                                    Button {
                                        store.syncSettings { $0.compactFeedEnabled.toggle() }
                                    } label: {
                                        Image(systemName: store.settings.compactFeedEnabled ? AppTraceSymbols.compactDensity : AppTraceSymbols.standardDensity)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 30, height: 30)
                                            .background(store.settings.compactFeedEnabled ? Color.white.opacity(0.20) : .clear, in: Circle())
                                    }
                                    .accessibilityLabel("Compact density")
                                    Button {
                                        store.syncSettings { $0.groupHttpItemsEnabled.toggle() }
                                    } label: {
                                        Image(systemName: store.settings.groupHttpItemsEnabled ? AppTraceSymbols.grouped : AppTraceSymbols.ungrouped)
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 30, height: 30)
                                            .background(store.settings.groupHttpItemsEnabled ? Color.white.opacity(0.20) : .clear, in: Circle())
                                    }
                                    .accessibilityLabel("Grouped view")
                                    Button {
                                        if store.settings.confirmBeforeClear { confirmClear = true } else { store.onClearAll?() }
                                    } label: {
                                        Image(systemName: "trash")
                                            .font(.system(size: 14, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground.opacity((store.logs.isEmpty && store.events.isEmpty) ? 0.4 : 1))
                                            .frame(width: 30, height: 32)
                                    }
                                    .disabled(store.logs.isEmpty && store.events.isEmpty)
                                    .accessibilityLabel("Clear feed")
                                } else if selectedTab == 1 {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            showSearch.toggle()
                                            if !showSearch { searchQuery = "" }
                                        }
                                    } label: {
                                        Image(systemName: showSearch ? "xmark" : "magnifyingglass")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 30, height: 32)
                                    }
                                    .accessibilityLabel("Search mocks")
                                    Button { triggerNewMock = true } label: {
                                        Image(systemName: "plus")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 32, height: 32)
                                            .background(Color.white.opacity(0.16), in: Circle())
                                    }
                                    .accessibilityLabel("New mock rule")
                                } else if selectedTab == 2 {
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.15)) {
                                            showSearch.toggle()
                                            if !showSearch { searchQuery = "" }
                                        }
                                    } label: {
                                        Image(systemName: showSearch ? "xmark" : "magnifyingglass")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 30, height: 32)
                                    }
                                    .accessibilityLabel("Search storage")
                                    Button { store.onRefreshDb?() } label: {
                                        Image(systemName: "arrow.clockwise")
                                            .font(.system(size: 15, weight: .semibold))
                                            .foregroundStyle(palette.headerForeground)
                                            .frame(width: 32, height: 32)
                                    }
                                    .accessibilityLabel("Refresh storage")
                                } else if selectedTab == 3 {
                                    Button { triggerSavedCurls = true } label: {
                                        Text("Saved (\(store.savedCurls.count))")
                                            .font(.system(size: 11, weight: .semibold).monospacedDigit())
                                            .foregroundStyle(palette.headerForeground)
                                            .padding(.horizontal, 9)
                                            .padding(.vertical, 5)
                                            .background(Color.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 6))
                                    }
                                    .buttonStyle(.plain)
                                }
                                Button { store.isInspectorPresented = false } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .font(.system(size: 18))
                                        .foregroundStyle(palette.headerForeground.opacity(0.9))
                                        .frame(width: 32, height: 32)
                                }
                            }
                        )

                        if (selectedTab == 0 || selectedTab == 1 || selectedTab == 2) && showSearch {
                            AppTraceSearchField(
                                text: $searchQuery,
                                placeholder: searchPlaceholder,
                                palette: palette
                            )
                        }

                        Group {
                            switch selectedTab {
                            case 0:
                                ActivityFeedView(
                                    store: store,
                                    strings: strings,
                                    externalSearchText: searchQuery,
                                    onCopy: { copy($0) },
                                    networkDestination: { NetworkDetailView(log: $0, store: store, strings: strings) },
                                    eventDestination: { EventDetailView(event: $0, strings: strings) }
                                )
                            case 1:
                                MocksListView(
                                    store: store,
                                    strings: strings,
                                    externalSearchText: searchQuery,
                                    showNewRuleTrigger: $triggerNewMock
                                )
                            case 2:
                                DatabaseInspectorView(
                                    store: store,
                                    strings: strings,
                                    externalSearchText: searchQuery
                                )
                            case 3:
                                CurlRunnerView(
                                    store: store,
                                    strings: strings,
                                    showSavedTrigger: $triggerSavedCurls,
                                    onCopy: { copy($0) }
                                )
                            default:
                                AppTraceSettingsView(store: store, strings: strings) {
                                    DeviceToolsView(store: store, strings: strings)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)

                        MinimalBottomNavBar(
                            items: navItems,
                            selection: $selectedTab,
                            palette: palette
                        )
                    }
                    .liquidGlassShell()
                    .overlay(alignment: .bottom) {
                        if showCopiedToast {
                            Text("Copied")
                                .font(.caption.bold())
                                .foregroundStyle(palette.onPrimary)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 7)
                                .background(palette.primary, in: Capsule())
                                .padding(.bottom, 68)
                        }
                    }
                    .alert(strings.clearFeedTitle, isPresented: $confirmClear) {
                        Button("Clear", role: .destructive) { store.onClearAll?() }
                        Button("Cancel", role: .cancel) {}
                    }
                    #if os(iOS)
                    .toolbar(.hidden, for: .navigationBar)
                    #endif
                }
            }
        }
        .environment(\.appTracePalette, palette)
        .preferredColorScheme(store.settings.themeMode.colorScheme)
        .onChange(of: selectedTab) { _ in
            if showSearch {
                showSearch = false
                searchQuery = ""
            }
        }
        .onAppear {
            if store.settings.biometricLockEnabled && !isUnlocked { authenticate() } else { isUnlocked = true }
        }
    }

    private func copy(_ text: String) {
        AppTraceClipboard.copy(text)
        showCopiedToast = true
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            showCopiedToast = false
        }
    }

    private func faceIdLockScreen(palette: AppTracePalette) -> some View {
        let activeMocks = store.mockRules.filter(\.enabled).count
        let bundleId = Bundle.main.bundleIdentifier ?? "com.apptrace.app"
        let tokens = palette.tokens
        return VStack(spacing: 0) {
            AppTraceTopBar(
                title: strings.appName,
                subtitle: "\(hostAppName) · iOS",
                palette: palette,
                leading: { AppTraceLogoBadge(size: 36) },
                actions: {
                    CommonRowBadge("Locked", color: palette.headerForeground, backgroundColor: Color.white.opacity(0.18))
                }
            )
            Spacer()
            VStack(spacing: 18) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(tokens.primarySoft.opacity(tokens.isDark ? 0.85 : 0.95))
                    .frame(width: 82, height: 82)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .strokeBorder(tokens.primary.opacity(0.28), lineWidth: 1)
                    )
                    .overlay(
                        Image(systemName: AppTraceSymbols.faceId)
                            .font(.system(size: 38, weight: .regular))
                            .foregroundStyle(tokens.primary)
                    )
                    .shadow(color: tokens.brandCobalt.opacity(tokens.isDark ? 0.28 : 0.12), radius: 12, x: 0, y: 4)

                VStack(spacing: 6) {
                    Text("Inspector Locked")
                        .font(AppTraceFonts.headline(20, weight: .bold))
                        .foregroundStyle(tokens.onSurface)
                    Text("Authenticate with Face ID or device passcode to inspect captured requests, tokens, and local storage.")
                        .font(AppTraceFonts.body(14))
                        .foregroundStyle(tokens.onSurfaceVariant)
                        .multilineTextAlignment(.center)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("LocalAuthentication")
                            .font(AppTraceFonts.label(11, weight: .semibold))
                            .textCase(.uppercase)
                            .tracking(0.5)
                            .foregroundStyle(tokens.onSurfaceVariant)
                        Spacer()
                        Text("PROTECTED")
                            .font(AppTraceFonts.label(11, weight: .semibold))
                            .foregroundStyle(tokens.success)
                    }
                    Text(bundleId)
                        .font(AppTraceFonts.monoMd)
                        .foregroundStyle(tokens.onSurface)
                    Text("\(store.apiCount) requests · \(store.crashCount) crashes · \(activeMocks) active mocks buffered")
                        .font(AppTraceFonts.body(12))
                        .foregroundStyle(tokens.onSurfaceVariant)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .liquidGlassCard(cornerRadius: 12)

                if let authError {
                    Text(authError)
                        .font(AppTraceFonts.body(12))
                        .foregroundStyle(tokens.error)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: 10) {
                    CommonButton("Unlock with Face ID", systemImage: AppTraceSymbols.faceId) { authenticate(passcodeFallback: false) }
                    Button {
                        authenticate(passcodeFallback: true)
                    } label: {
                        Text("Use Passcode")
                            .font(AppTraceFonts.title(14, weight: .semibold))
                            .foregroundStyle(tokens.onSurface)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .liquidGlassCard(cornerRadius: 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .liquidGlassShell()
    }

    private func authenticate(passcodeFallback: Bool = true) {
        #if canImport(LocalAuthentication)
        let ctx = LAContext()
        var error: NSError?
        let policy: LAPolicy = passcodeFallback ? .deviceOwnerAuthentication : .deviceOwnerAuthenticationWithBiometrics
        if ctx.canEvaluatePolicy(policy, error: &error) {
            ctx.evaluatePolicy(policy, localizedReason: "Unlock AppTrace Inspector") { success, err in
                Task { @MainActor in
                    if success { isUnlocked = true; authError = nil }
                    else { authError = err?.localizedDescription }
                }
            }
        } else if passcodeFallback {
            isUnlocked = true
        } else {
            authError = error?.localizedDescription ?? "Face ID is unavailable on this device."
        }
        #else
        isUnlocked = true
        #endif
    }
}
