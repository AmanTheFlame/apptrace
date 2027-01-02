import Foundation


/// Stores large HTTP request/response bodies in individual AES-GCM encrypted files under
/// `apptrace/network_bodies/` so `network_logs.json` stays tiny (metadata only) and loads instantly.
/// Mirrors Android's `NetworkBodyStore`.
public enum NetworkBodyStore {
    private static let dirName = "network_bodies"

    public static func defaultDirectory() -> URL {
        directory(under: AppTraceCryptoStorage.storageDirectory())
    }

    public static func directory(under rootDir: URL) -> URL {
        rootDir.appendingPathComponent(dirName, isDirectory: true)
    }

    private static func safeId(for id: String) -> String {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._-"))
        return String(id.unicodeScalars.map { allowed.contains($0) ? Character($0) : "_" })
    }

    private static func bodyFile(in dir: URL, id: String, isRequest: Bool) -> URL {
        let ext = isRequest ? "req" : "res"
        return dir.appendingPathComponent("\(safeId(for: id)).\(ext)")
    }

    public static func writeBodies(to dir: URL = defaultDirectory(), for log: NetworkLog) {
        let hasReq = !(log.requestBody?.isEmpty ?? true)
        let hasRes = !(log.responseBody?.isEmpty ?? true)
        guard hasReq || hasRes else { return }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let req = log.requestBody, !req.isEmpty {
            let encrypted = AppTraceCryptoStorage.encrypt(Data(req.utf8))
            try? encrypted.write(to: bodyFile(in: dir, id: log.id, isRequest: true), options: .atomic)
        }
        if let res = log.responseBody, !res.isEmpty {
            let encrypted = AppTraceCryptoStorage.encrypt(Data(res.utf8))
            try? encrypted.write(to: bodyFile(in: dir, id: log.id, isRequest: false), options: .atomic)
        }
    }

    public static func readBody(in dir: URL = defaultDirectory(), id: String, isRequest: Bool) -> String? {
        let url = bodyFile(in: dir, id: id, isRequest: isRequest)
        guard let data = try? Data(contentsOf: url), !data.isEmpty else { return nil }
        let decrypted = AppTraceCryptoStorage.decrypt(data)
        return decrypted.isEmpty ? nil : String(data: decrypted, encoding: .utf8)
    }

    public static func hydrate(_ log: NetworkLog, from dir: URL = defaultDirectory()) -> NetworkLog {
        let req = log.requestBody ?? readBody(in: dir, id: log.id, isRequest: true)
        let res = log.responseBody ?? readBody(in: dir, id: log.id, isRequest: false)
        if req == log.requestBody && res == log.responseBody { return log }
        return NetworkLog(
            id: log.id,
            method: log.method,
            url: log.url,
            requestTimeMillis: log.requestTimeMillis,
            responseTimeMillis: log.responseTimeMillis,
            durationMs: log.durationMs,
            statusCode: log.statusCode,
            statusMessage: log.statusMessage,
            requestHeaders: log.requestHeaders,
            responseHeaders: log.responseHeaders,
            requestBody: req,
            responseBody: res,
            requestSizeBytes: log.requestSizeBytes,
            responseSizeBytes: log.responseSizeBytes,
            error: log.error,
            protocolName: log.protocolName,
            contentType: log.contentType,
            isMocked: log.isMocked,
            mockRuleId: log.mockRuleId,
            isCached: log.isCached
        )
    }

    public static func stripBodies(from log: NetworkLog) -> NetworkLog {
        guard log.requestBody != nil || log.responseBody != nil else { return log }
        return NetworkLog(
            id: log.id,
            method: log.method,
            url: log.url,
            requestTimeMillis: log.requestTimeMillis,
            responseTimeMillis: log.responseTimeMillis,
            durationMs: log.durationMs,
            statusCode: log.statusCode,
            statusMessage: log.statusMessage,
            requestHeaders: log.requestHeaders,
            responseHeaders: log.responseHeaders,
            requestBody: nil,
            responseBody: nil,
            requestSizeBytes: log.requestSizeBytes,
            responseSizeBytes: log.responseSizeBytes,
            error: log.error,
            protocolName: log.protocolName,
            contentType: log.contentType,
            isMocked: log.isMocked,
            mockRuleId: log.mockRuleId,
            isCached: log.isCached
        )
    }

    public static func deleteBodies(in dir: URL = defaultDirectory(), ids: some Sequence<String>) {
        let fm = FileManager.default
        guard fm.fileExists(atPath: dir.path) else { return }
        for id in ids {
            try? fm.removeItem(at: bodyFile(in: dir, id: id, isRequest: true))
            try? fm.removeItem(at: bodyFile(in: dir, id: id, isRequest: false))
        }
    }

    public static func cleanOrphanBodies(in dir: URL = defaultDirectory(), validLogIds: Set<String>) {
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else {
            return
        }
        let safeValid = Set(validLogIds.map(safeId))
        for url in entries {
            let ext = url.pathExtension.lowercased()
            guard ext == "req" || ext == "res" else { continue }
            let stem = url.deletingPathExtension().lastPathComponent
            if !safeValid.contains(stem) {
                try? fm.removeItem(at: url)
            }
        }
    }

    public static func clearAll(in dir: URL = defaultDirectory()) {
        try? FileManager.default.removeItem(at: dir)
    }
}
