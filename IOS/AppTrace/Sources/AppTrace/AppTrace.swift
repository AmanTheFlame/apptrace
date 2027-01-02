import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif


/// Dependency Injection container holding all AppTrace repositories and services.
@MainActor
public final class AppTraceContainer {
    public let logRepository: NetworkLogRepository
    public let eventRepository: TraceEventRepository
    public let mockRuleRepository: MockRuleRepository
    public let localDbRepository: LocalDbRepository
    public let settingsRepository: SettingsRepository
    public let useCases: InspectorUseCases
    public let inspectorStore: InspectorStore

    public init(
        logRepository: NetworkLogRepository = InMemoryNetworkLogRepository(),
        eventRepository: TraceEventRepository = InMemoryTraceEventRepository(),
        mockRuleRepository: MockRuleRepository = InMemoryMockRuleRepository(),
        localDbRepository: LocalDbRepository = InMemoryLocalDbRepository(),
        settingsRepository: SettingsRepository = UserDefaultsSettingsRepository()
    ) {
        self.logRepository = logRepository
        self.eventRepository = eventRepository
        self.mockRuleRepository = mockRuleRepository
        self.localDbRepository = localDbRepository
        self.settingsRepository = settingsRepository
        self.useCases = InspectorUseCases(
            logRepository: logRepository,
            eventRepository: eventRepository,
            mockRuleRepository: mockRuleRepository,
            localDbRepository: localDbRepository,
            settingsRepository: settingsRepository
        )
        self.inspectorStore = InspectorStore()
        wireStoreCallbacks()
    }

    public func syncStore() {
        let snap = useCases.observeSnapshot()
        inspectorStore.logs = snap.logs
        inspectorStore.events = snap.events
        inspectorStore.mockRules = snap.mockRules
        inspectorStore.dbTables = snap.dbTables
        inspectorStore.settings = snap.settings
    }

    private func wireStoreCallbacks() {
        inspectorStore.onSaveMock = { [weak self] rule in
            self?.useCases.saveMockRule(rule); self?.syncStore()
        }
        inspectorStore.onToggleMock = { [weak self] id in
            self?.useCases.toggleMockRule(id); self?.syncStore()
        }
        inspectorStore.onRemoveMock = { [weak self] id in
            self?.useCases.removeMockRule(id); self?.syncStore()
        }
        inspectorStore.onClearAll = { [weak self] in
            self?.useCases.clearFeed()
            self?.inspectorStore.appLogs.removeAll()
            self?.inspectorStore.lifecycleRecords.removeAll()
            self?.syncStore()
        }
        inspectorStore.onRefreshDb = { AppTrace.refreshDbTables() }
        inspectorStore.onSaveDbTable = { [weak self] table in
            self?.localDbRepository.upsert(table)
            self?.syncStore()
        }
        inspectorStore.onPrune = { AppTrace.pruneExpiredLogs() }
        inspectorStore.onExportBackup = { [weak self] in
            guard let self else { return nil }
            let nowMs = Int64(Date().timeIntervalSince1970 * 1000)
            let snapshot = AppTraceBackupSnapshot(
                version: AppTraceConstants.externalBackupVersion,
                packageName: Bundle.main.bundleIdentifier ?? "app",
                createdAtMillis: nowMs,
                networkLogs: self.logRepository.logs,
                traceEvents: self.eventRepository.events,
                dbTables: self.localDbRepository.tables,
                mockRules: self.mockRuleRepository.rules,
                seenItemIds: self.inspectorStore.seenItemIds,
                settings: self.settingsRepository.settings
            )
            let encoded = try? AppTraceBackupCodec.encode(
                snapshot,
                redactSensitiveHeaders: self.settingsRepository.settings.redactSensitiveHeaders,
                extraRedactedHeaders: self.inspectorStore.config.redactedHeaders
            )
            if encoded != nil {
                self.inspectorStore.syncSettings {
                    $0.externalBackupEnabled = true
                    $0.lastBackupTimestampMillis = nowMs
                }
            }
            return encoded
        }
        inspectorStore.onRestoreBackup = { [weak self] rawJson in
            guard let self, let snapshot = AppTraceBackupCodec.decode(rawJson) else { return nil }
            self.logRepository.replaceAll(snapshot.networkLogs)
            self.eventRepository.replaceAll(snapshot.traceEvents)
            self.mockRuleRepository.replaceAll(snapshot.mockRules)
            self.localDbRepository.replaceAll(snapshot.dbTables)
            self.inspectorStore.seenItemIds = snapshot.seenItemIds
            if var restoredSettings = snapshot.settings {
                restoredSettings.externalBackupEnabled = self.settingsRepository.settings.externalBackupEnabled
                restoredSettings.lastBackupTimestampMillis = max(
                    self.settingsRepository.settings.lastBackupTimestampMillis,
                    snapshot.createdAtMillis
                )
                self.settingsRepository.settings = restoredSettings
            }
            self.syncStore()
            return AppTraceBackupCodec.totalItemCount(snapshot)
        }
        inspectorStore.onClearBackup = { [weak self] in
            self?.inspectorStore.syncSettings {
                $0.externalBackupEnabled = false
                $0.lastBackupTimestampMillis = 0
            }
        }
        inspectorStore.onSettingsChanged = { [weak self] next in
            self?.settingsRepository.settings = next
        }
    }
}

/// Public entry point for AppTrace iOS — mirrors the Android & Flutter `AppTrace` API.
@MainActor
public enum AppTrace {
    public static var container: AppTraceContainer = AppTraceContainer()
    public static var config: AppTraceConfig {
        get { container.inspectorStore.config }
        set { container.inspectorStore.config = newValue }
    }

    public static func start(
        config: AppTraceConfig = AppTraceConfig(),
        enableCrashHandler: Bool = true,
        enableHangWatchdog: Bool = true
    ) {
        #if DEBUG
        self.config = config
        container.logRepository.maxLogs = config.maxLogs

        if config.persistCapturedData {
            (container.logRepository as? InMemoryNetworkLogRepository)?.attachPersistence()
            (container.eventRepository as? InMemoryTraceEventRepository)?.attachPersistence()
            (container.localDbRepository as? InMemoryLocalDbRepository)?.attachPersistence()
            pruneExpiredLogs()
        }
        if config.persistMockRules {
            (container.mockRuleRepository as? InMemoryMockRuleRepository)?.attachPersistence()
        }
        container.syncStore()

        // Wire decoupled network & monitoring callbacks (Dependency Inversion)
        AppTraceURLProtocol.configProvider = { MainActor.assumeIsolated { AppTrace.config } }
        AppTraceURLProtocol.isPausedProvider = { MainActor.assumeIsolated { AppTrace.container.inspectorStore.isPaused } }
        AppTraceURLProtocol.simulationModeProvider = { MainActor.assumeIsolated { AppTrace.container.settingsRepository.settings.networkSimulationMode } }
        AppTraceURLProtocol.mockMatcher = { method, url in
            MainActor.assumeIsolated { AppTrace.container.mockRuleRepository.findMatch(method: method, url: url) }
        }
        AppTraceURLProtocol.mockMatcherWithMultipart = { method, url, multipartParts in
            MainActor.assumeIsolated {
                AppTrace.container.mockRuleRepository.findMatch(method: method, url: url, multipartParts: multipartParts)
            }
        }
        AppTraceURLProtocol.onCapture = { log in
            Task { @MainActor in
                AppTrace.container.logRepository.add(log)
                AppTrace.container.syncStore()
            }
        }
        AppTraceCrashHandler.onCrash = { event in
            let existing = AppTraceCryptoStorage.load([TraceEvent].self, from: "trace_events.json") ?? []
            AppTraceCryptoStorage.save([event] + existing, to: "trace_events.json")
        }
        AppTraceHangWatchdog.shared.onHang = { event in
            Task { @MainActor in
                AppTrace.container.eventRepository.add(event)
                AppTrace.container.syncStore()
            }
        }
        #if canImport(UIKit)
        AppTraceScreenTracker.onScreenEvent = { record in
            Task { @MainActor in
                AppTrace.container.inspectorStore.lifecycleRecords.insert(record, at: 0)
            }
        }
        #endif

        guard config.enabled else { return }
        AppTraceURLProtocol.register(swizzleConfigurations: config.autoSwizzleURLSession)
        if enableCrashHandler { AppTraceCrashHandler.install() }
        if enableHangWatchdog { AppTraceHangWatchdog.shared.start(thresholdMs: config.anrThresholdMs) }
        #if canImport(UIKit)
        if config.autoTrackViewControllers { AppTraceScreenTracker.install() }
        #endif
        #else
        // Release build 100% No-Op! iOS developers simply call AppTrace.start()
        #endif
    }

    public static func refreshDbTables() {

    public static func logEvent(title: String, subtitle: String = "", meta: String = "Analytics", details: String? = nil) {
        container.eventRepository.add(TraceEvent(type: .event, title: title, subtitle: subtitle, meta: meta, details: details))
        container.syncStore()
    }

    public static func logCrash(error: Error, subtitle: String = "", meta: String = "Error") {
        container.eventRepository.add(TraceEvent(
            type: .crash,
            title: String(describing: type(of: error)),
            subtitle: subtitle.isEmpty ? error.localizedDescription : subtitle,
            meta: meta,
            stackTrace: Thread.callStackSymbols.joined(separator: "\n")
        ))
        container.syncStore()
    }

    public static func logAnr(title: String, blockedMs: Int64? = nil, subtitle: String = "", stackTrace: String? = nil) {
        container.eventRepository.add(TraceEvent(
            type: .anr, title: title, subtitle: subtitle, meta: "Watchdog",
            stackTrace: stackTrace ?? Thread.callStackSymbols.joined(separator: "\n"), blockedMs: blockedMs
        ))
        container.syncStore()
    }

    public static func logMessage(_ message: String, level: AppLogEntry.Level = .info, tag: String = "App") {
        container.inspectorStore.appLogs.insert(AppLogEntry(level: level, tag: tag, message: message), at: 0)
    }

    public static func trackScreen(_ name: String, event: String = "APPEARED", source: String = "SwiftUI") {
        container.inspectorStore.lifecycleRecords.insert(LifecycleScreenRecord(screenName: name, event: event, source: source), at: 0)
    }

    public static func reportLeak(
        kind: LeakRecord.Kind = .leak,
        className: String,
        reason: String,
        retainedMb: Double = 0,
        stackTrace: String? = nil
    ) {
        container.inspectorStore.leaks.insert(
            LeakRecord(
                kind: kind,
                className: className,
                reason: reason,
                retainedMb: retainedMb,
                stackTrace: stackTrace ?? Thread.callStackSymbols.joined(separator: "\n")
            ),
            at: 0
        )
    }

    public static func addMockRule(_ rule: MockRule) { container.useCases.saveMockRule(rule); container.syncStore() }
    public static func toggleMockRule(id: String) { container.useCases.toggleMockRule(id); container.syncStore() }
    public static func removeMockRule(id: String) { container.useCases.removeMockRule(id); container.syncStore() }
    public static func registerDbTable(_ table: DbTable) { container.localDbRepository.upsert(table); container.syncStore() }
    public static func clearDbTable(name: String) { container.useCases.clearDbTable(name); container.syncStore() }

    public static func refreshDbTables() {
        Task.detached(priority: .utility) {
            let tables = AppTraceLocalDbScanner.scanAll()
            await MainActor.run {
                for table in tables { container.localDbRepository.upsert(table) }
                container.syncStore()
            }
        }
    }

    public static func pruneExpiredLogs() {
        let cutoff = Int64(Date().timeIntervalSince1970 * 1000) - Int64(container.settingsRepository.settings.logRetentionMinutes) * 60_000
        container.logRepository.prune(olderThanMillis: cutoff)
        container.eventRepository.prune(olderThanMillis: cutoff)
        container.syncStore()
    }

    public static func clearAll() {
        container.useCases.clearFeed()
        container.inspectorStore.appLogs.removeAll()
        container.inspectorStore.lifecycleRecords.removeAll()
        container.syncStore()
    }

    public static func shutdown(clearData: Bool = false) {
        AppTraceHangWatchdog.shared.stop()
        if clearData { clearAll() }
    }

    public static func openInspector() {
        container.inspectorStore.isInspectorPresented = true
        #if os(iOS) && canImport(UIKit)
        AppTraceInspectorWindowPresenter.shared.present(store: container.inspectorStore)
        #endif
    }

    public static func closeInspector() {
        container.inspectorStore.isInspectorPresented = false
        #if os(iOS) && canImport(UIKit)
        AppTraceInspectorWindowPresenter.shared.dismiss()
        #endif
    }
    public static func showFloatingBubble() {
        container.inspectorStore.isBubbleVisible = true
        container.inspectorStore.syncSettings { $0.floatingBubbleEnabled = true }
    }
    public static func hideFloatingBubble() {
        container.inspectorStore.isBubbleVisible = false
        container.inspectorStore.syncSettings { $0.floatingBubbleEnabled = false }
    }
}

#if os(iOS) && canImport(UIKit)
private final class AppTraceHostingController<Content: View>: UIHostingController<Content> {
    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }
    override var prefersStatusBarHidden: Bool { false }
}

private final class AppTracePresenterViewController: UIViewController {
    var contentToPresent: UIViewController?
    private var didPresent = false

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didPresent, let content = contentToPresent else { return }
        didPresent = true
        contentToPresent = nil
        present(content, animated: true)
    }
}

/// Presents `AppTraceInspectorView` in a dedicated full-screen overlay `UIWindow`
/// using a native modal presentation inside a transparent root controller so it
/// works above any host-app modal/sheet, keeps crisp white status bar icons over
/// the Cobalt / dark top bar, and restores the host key window cleanly on dismiss.
@MainActor
private final class AppTraceInspectorWindowPresenter {
    static let shared = AppTraceInspectorWindowPresenter()

    private var overlayWindow: UIWindow?
    private weak var previousKeyWindow: UIWindow?

    func present(store: InspectorStore) {
        if let existing = overlayWindow {
            existing.isHidden = false
            existing.makeKeyAndVisible()
            return
        }

        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let activeScene = scenes.first { $0.activationState == .foregroundActive }
            ?? scenes.first { $0.activationState == .foregroundInactive }
            ?? scenes.first
        guard let scene = activeScene else { return }

        previousKeyWindow = scene.windows.first { $0.isKeyWindow }

        let hosting = AppTraceHostingController(rootView: AppTraceInspectorView(store: store))
        hosting.modalPresentationStyle = .fullScreen
        hosting.modalPresentationCapturesStatusBarAppearance = true
        hosting.view.backgroundColor = .systemBackground

        let presenterVC = AppTracePresenterViewController()
        presenterVC.contentToPresent = hosting

        let window = UIWindow(windowScene: scene)
        window.frame = scene.coordinateSpace.bounds
        window.windowLevel = .normal + 1
        window.backgroundColor = .clear
        window.rootViewController = presenterVC
        window.isHidden = false
        window.makeKeyAndVisible()
        overlayWindow = window
    }

    func dismiss() {
        guard let window = overlayWindow else { return }
        overlayWindow = nil
        let restoreWindow = previousKeyWindow
        previousKeyWindow = nil

        let finish: () -> Void = {
            window.isHidden = true
            window.rootViewController = nil
            if Self.shared.overlayWindow == nil {
                restoreWindow?.makeKeyAndVisible()
            }
        }

        if let rootVC = window.rootViewController, rootVC.presentedViewController != nil {
            rootVC.dismiss(animated: true, completion: finish)
        } else {
            finish()
        }
    }
}
#endif

private struct AppTraceOverlayModifier: ViewModifier {
    let enabled: Bool
    @ObservedObject private var store: InspectorStore = AppTrace.container.inspectorStore

    func body(content: Content) -> some View {
        #if os(iOS) && canImport(UIKit)
        content
            .overlay(alignment: .bottomTrailing) {
                if enabled && (store.isBubbleVisible || store.settings.floatingBubbleEnabled) && !store.isInspectorPresented {
                    AppTraceFloatingBubbleView(store: store)
                        .padding(.trailing, 18)
                        .padding(.bottom, 28)
                }
            }
            .onChange(of: store.isInspectorPresented) { presented in
                if presented {
                    AppTraceInspectorWindowPresenter.shared.present(store: store)
                } else {
                    AppTraceInspectorWindowPresenter.shared.dismiss()
                }
            }
            .onAppear {
                if store.isInspectorPresented {
                    AppTraceInspectorWindowPresenter.shared.present(store: store)
                }
            }
        #else
        content
            .overlay(alignment: .bottomTrailing) {
                if enabled && (store.isBubbleVisible || store.settings.floatingBubbleEnabled) {
                    AppTraceFloatingBubbleView(store: store)
                        .padding(.trailing, 18)
                        .padding(.bottom, 28)
                }
            }
            .sheet(isPresented: $store.isInspectorPresented) {
                AppTraceInspectorView(store: store)
            }
        #endif
    }
}

public extension View {
    func appTraceOverlay(enabled: Bool = true) -> some View {
        modifier(AppTraceOverlayModifier(enabled: enabled))
    }

    func trackAppTraceScreen(_ name: String) -> some View {
        onAppear { Task { @MainActor in AppTrace.trackScreen(name, event: "APPEARED", source: "SwiftUI") } }
    }
}
