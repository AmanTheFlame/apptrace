import Foundation
import SQLite3

#if canImport(UIKit)
import UIKit
#endif

/// Captures uncaught `NSException`s via callback (zero coupling to `AppTraceData`).
public enum AppTraceCrashHandler {
    nonisolated(unsafe) private static var previousHandler: NSUncaughtExceptionHandler?
    nonisolated(unsafe) private static var installed = false
    nonisolated(unsafe) public static var onCrash: (@Sendable (TraceEvent) -> Void)?

    public static func install() {
        guard !installed else { return }
        installed = true
        previousHandler = NSGetUncaughtExceptionHandler()
        NSSetUncaughtExceptionHandler { exception in
            let event = TraceEvent(
                type: .crash,
                title: exception.name.rawValue,
                subtitle: exception.reason ?? "",
                meta: "NSException",
                stackTrace: exception.callStackSymbols.joined(separator: "\n")
            )
            AppTraceCrashHandler.onCrash?(event)
            AppTraceCrashHandler.previousHandler?(exception)
        }
    }
}

/// Main-thread hang (ANR) watchdog.
public final class AppTraceHangWatchdog: @unchecked Sendable {
    public static let shared = AppTraceHangWatchdog()
    private var timer: DispatchSourceTimer?
    private var thresholdMs: Int64 = 3_000
    private var lastPingResponded = true
    public var onHang: (@Sendable (TraceEvent) -> Void)?

    public func start(thresholdMs: Int64 = 3_000) {
        stop()
        self.thresholdMs = max(500, thresholdMs)
        let queue = DispatchQueue(label: "com.apptrace.ios.watchdog", qos: .utility)
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + .milliseconds(Int(self.thresholdMs)), repeating: .milliseconds(Int(self.thresholdMs)))
        timer.setEventHandler { [weak self] in
            guard let self else { return }
            if !self.lastPingResponded {
                self.onHang?(TraceEvent(
                    type: .anr,
                    title: "Main Thread Hang Detected",
                    subtitle: "Blocked for > \(self.thresholdMs) ms",
                    meta: "Watchdog",
                    stackTrace: Thread.callStackSymbols.joined(separator: "\n"),
                    blockedMs: self.thresholdMs
                ))
            }
            self.lastPingResponded = false
            DispatchQueue.main.async { self.lastPingResponded = true }
        }
        self.timer = timer
        timer.resume()
    }

    public func stop() {
        timer?.cancel()
        timer = nil
        lastPingResponded = true
    }
}

/// Auto-discovers `UserDefaults.standard` and readable `.sqlite` / `.db` files.
public enum AppTraceLocalDbScanner {
    public static func scanAll() -> [DbTable] {
        [scanUserDefaults()] + scanSqliteFiles()
    }

    public static func scanUserDefaults() -> DbTable {
        let dict = UserDefaults.standard.dictionaryRepresentation()
        let rows: [[String: String?]] = dict.keys.sorted().map { key in
            ["key": key, "value": dict[key].map { String(describing: $0) }]
        }
        return DbTable(name: "UserDefaults.standard", type: .userDefaults, columns: ["key", "value"], rows: rows)
    }

    public static func scanSqliteFiles() -> [DbTable] {
        var tables: [DbTable] = []
        let fm = FileManager.default
        let roots = [
            fm.urls(for: .documentDirectory, in: .userDomainMask).first,
            fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
        ].compactMap { $0 }
        for root in roots {
            guard let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: nil) else { continue }
            for case let fileURL as URL in enumerator {
                let ext = fileURL.pathExtension.lowercased()
                guard ext == "sqlite" || ext == "sqlite3" || ext == "db" else { continue }
                tables.append(contentsOf: readSqliteTables(at: fileURL))
            }
        }
        return tables
    }

    private static func readSqliteTables(at url: URL) -> [DbTable] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else { return [] }
        defer { sqlite3_close(db) }
        var tableNames: [String] = []
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'", -1, &stmt, nil) == SQLITE_OK {
            while sqlite3_step(stmt) == SQLITE_ROW {
                if let cStr = sqlite3_column_text(stmt, 0) { tableNames.append(String(cString: cStr)) }
            }
        }
        sqlite3_finalize(stmt)
        return tableNames.map { tableName in
            var rows: [[String: String?]] = []
            var columns: [String] = []
            var q: OpaquePointer?
            if sqlite3_prepare_v2(db, "SELECT * FROM \"\(tableName)\" LIMIT 100", -1, &q, nil) == SQLITE_OK {
                let count = sqlite3_column_count(q)
                columns = (0..<count).map { String(cString: sqlite3_column_name(q, $0)) }
                while sqlite3_step(q) == SQLITE_ROW {
                    var row: [String: String?] = [:]
                    for col in 0..<count {
                        row[columns[Int(col)]] = sqlite3_column_text(q, col).map { String(cString: $0) }
                    }
                    rows.append(row)
                }
            }
            sqlite3_finalize(q)
            return DbTable(name: "\(url.lastPathComponent): \(tableName)", type: .sqlite, columns: columns, rows: rows)
        }
    }
}

#if canImport(UIKit)
public enum AppTraceScreenTracker {
    nonisolated(unsafe) private static var swizzled = false
    nonisolated(unsafe) public static var onScreenEvent: (@Sendable (LifecycleScreenRecord) -> Void)?

    public static func install() {
        guard !swizzled else { return }
        swizzled = true
        guard let orig = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.viewDidAppear(_:))),
              let repl = class_getInstanceMethod(UIViewController.self, #selector(UIViewController.apptrace_viewDidAppear(_:))) else { return }
        method_exchangeImplementations(orig, repl)
    }
}

private extension UIViewController {
    @objc func apptrace_viewDidAppear(_ animated: Bool) {
        apptrace_viewDidAppear(animated)
        let name = String(describing: type(of: self))
        guard !name.hasPrefix("UI"), !name.hasPrefix("_") else { return }
        AppTraceScreenTracker.onScreenEvent?(LifecycleScreenRecord(screenName: name, event: "APPEARED", source: "UIKit"))
    }
}
#endif
