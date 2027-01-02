import Foundation

#if canImport(OSLog)
import OSLog
#endif

// MARK: - Live Profiler Timeline

public struct ProfilerSamplePoint: Identifiable, Sendable, Equatable {
    public let id = UUID()
    public let timestampMillis: Int64
    public let fps: Double
    public let memoryMb: Double

    public init(timestampMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000), fps: Double, memoryMb: Double) {
        self.timestampMillis = timestampMillis
        self.fps = fps
        self.memoryMb = memoryMb
    }
}

public struct ProfilerStats: Sendable, Equatable {
    public let minMemoryMb: Double
    public let avgMemoryMb: Double
    public let maxMemoryMb: Double
    public let avgFps: Double

    public init(samples: [ProfilerSamplePoint]) {
        guard !samples.isEmpty else {
            minMemoryMb = 0
            avgMemoryMb = 0
            maxMemoryMb = 0
            avgFps = 0
            return
        }
        let mems = samples.map(\.memoryMb)
        minMemoryMb = mems.min() ?? 0
        maxMemoryMb = mems.max() ?? 0
        avgMemoryMb = mems.reduce(0, +) / Double(mems.count)
        avgFps = samples.map(\.fps).reduce(0, +) / Double(samples.count)
    }
}

// MARK: - Weak-Reference Leak Watcher

/// Lightweight retain-cycle / leak watcher that tracks weak references and reports
/// objects still alive after a grace period following expected deallocation.
public final class AppTraceLeakWatcher: @unchecked Sendable {
    public static let shared = AppTraceLeakWatcher()

    private let lock = NSLock()
    private var watchedCount = 0
    private var detectedCount = 0
    public var onLeakDetected: (@Sendable (LeakRecord) -> Void)?

    public init() {}

    public var stats: (watched: Int, detected: Int) {
        lock.lock()
        defer { lock.unlock() }
        return (watchedCount, detectedCount)
    }

    public func watch(
        _ object: AnyObject,
        name: String? = nil,
        reason: String = "Object remained alive after expected deallocation",
        delaySeconds: TimeInterval = 2.0
    ) {
        let className = name ?? String(describing: type(of: object))
        weak var weakRef = object

        lock.lock()
        watchedCount += 1
        lock.unlock()

        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + max(0.05, delaySeconds)) { [weak self] in
            guard weakRef != nil, let self else { return }
            self.lock.lock()
            self.detectedCount += 1
            let callback = self.onLeakDetected
            self.lock.unlock()

            let record = LeakRecord(
                kind: .leak,
                className: className,
                reason: reason,
                retainedMb: 0,
                stackTrace: Thread.callStackSymbols.joined(separator: "\n")
            )
            callback?(record)
        }
    }
}

// MARK: - OSLogStore Reader

public enum AppTraceOSLogReader {
    public static func readRecentEntries(
        sinceSecondsAgo: TimeInterval = 300,
        maxEntries: Int = 200
    ) -> [AppLogEntry] {
        #if canImport(OSLog)
        if #available(iOS 15.0, macOS 12.0, *) {
            do {
                let store = try OSLogStore(scope: .currentProcessIdentifier)
                let position = store.position(date: Date().addingTimeInterval(-sinceSecondsAgo))
                let rawEntries = try store.getEntries(at: position)
                var result: [AppLogEntry] = []
                result.reserveCapacity(min(maxEntries, 128))
                for entry in rawEntries {
                    guard let log = entry as? OSLogEntryLog else { continue }
                    let level: AppLogEntry.Level
                    switch log.level {
                    case .fault: level = .error
                    case .error: level = .error
                    case .notice: level = .warning
                    case .info: level = .info
                    case .debug: level = .debug
                    default: level = .verbose
                    }
                    let tag = log.category.isEmpty ? log.subsystem : log.category
                    result.append(AppLogEntry(
                        level: level,
                        tag: tag.isEmpty ? "OSLog" : tag,
                        message: log.composedMessage,
                        timestampMillis: Int64(log.date.timeIntervalSince1970 * 1000)
                    ))
                }
                if result.count > maxEntries {
                    return Array(result.suffix(maxEntries).reversed())
                }
                return result.reversed()
            } catch {
                return [
                    AppLogEntry(
                        level: .warning,
                        tag: "OSLogStore",
                        message: "Unable to read OSLogStore: \(error.localizedDescription)"
                    )
                ]
            }
        }
        #endif
        return []
    }
}

// MARK: - SwiftUI View Evaluation Tracker (Recomposition Analog)

public struct ViewEvalStat: Identifiable, Sendable, Equatable {
    public let id: String
    public let viewName: String
    public let count: Int
    public let lastUpdatedMillis: Int64
}

public final class AppTraceViewEvalTracker: @unchecked Sendable {
    public static let shared = AppTraceViewEvalTracker()

    private let lock = NSLock()
    private var counts: [String: (count: Int, lastMillis: Int64)] = [:]

    public init() {}

    public func record(_ viewName: String) {
        let now = Int64(Date().timeIntervalSince1970 * 1000)
        lock.lock()
        let prev = counts[viewName]?.count ?? 0
        counts[viewName] = (prev + 1, now)
        lock.unlock()
    }

    public func snapshot() -> [ViewEvalStat] {
        lock.lock()
        defer { lock.unlock() }
        return counts.map { key, val in
            ViewEvalStat(id: key, viewName: key, count: val.count, lastUpdatedMillis: val.lastMillis)
        }
        .sorted { $0.count > $1.count }
    }

    public func reset() {
        lock.lock()
        counts.removeAll()
        lock.unlock()
    }
}

// MARK: - Grouping Helpers

public struct DeviceToolGroup<Item: Identifiable & Sendable>: Identifiable, Sendable {
    public let id: String
    public let title: String
    public let items: [Item]
}

public func groupLeaksByClass(_ leaks: [LeakRecord]) -> [DeviceToolGroup<LeakRecord>] {
    let grouped = Dictionary(grouping: leaks, by: \.className)
    return grouped.keys.sorted { a, b in
        let aMb = (grouped[a] ?? []).reduce(0) { $0 + $1.retainedMb }
        let bMb = (grouped[b] ?? []).reduce(0) { $0 + $1.retainedMb }
        if aMb != bMb { return aMb > bMb }
        return a < b
    }.map { key in
        DeviceToolGroup(id: key, title: key, items: (grouped[key] ?? []).sorted { $0.timestampMillis > $1.timestampMillis })
    }
}

public func groupLifecycleByScreen(_ records: [LifecycleScreenRecord]) -> [DeviceToolGroup<LifecycleScreenRecord>] {
    let grouped = Dictionary(grouping: records, by: \.screenName)
    return grouped.keys.sorted { a, b in
        let aTs = grouped[a]?.first?.timestampMillis ?? 0
        let bTs = grouped[b]?.first?.timestampMillis ?? 0
        return aTs > bTs
    }.map { key in
        DeviceToolGroup(id: key, title: key, items: (grouped[key] ?? []).sorted { $0.timestampMillis > $1.timestampMillis })
    }
}

public func groupLogsByTag(_ logs: [AppLogEntry]) -> [DeviceToolGroup<AppLogEntry>] {
    let grouped = Dictionary(grouping: logs, by: \.tag)
    return grouped.keys.sorted().map { key in
        DeviceToolGroup(id: key, title: key, items: (grouped[key] ?? []).sorted { $0.timestampMillis > $1.timestampMillis })
    }
}
