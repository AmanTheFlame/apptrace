import Foundation
import zlib


/// Formats multipart, binary, gRPC, and compressed HTTP bodies cleanly without dumping
/// raw binary bytes into inspector logs. Mirrors Android's `MultipartBodyFormatter.kt`.
public enum MultipartBodyFormatter {
    private static let grpcHeaderBytes = 5
    private static let maxHexPreviewBytes = 32
    private static let maxInlineTextPartBytes = 4_096

    public static func headerValue(named target: String, in headers: [String: String]) -> String? {
        headers.first { $0.key.caseInsensitiveCompare(target) == .orderedSame }?.value
    }

    public static func extractBoundary(from contentType: String?) -> String? {
        guard let contentType, contentType.lowercased().contains("multipart/") else { return nil }
        for param in contentType.components(separatedBy: ";") {
            let trimmed = param.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.lowercased().hasPrefix("boundary=") {
                var value = String(trimmed.dropFirst("boundary=".count))
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if value.hasPrefix("\""), value.hasSuffix("\""), value.count >= 2 {
                    value = String(value.dropFirst().dropLast())
                }
                return value.isEmpty ? nil : value
            }
        }
        return nil
    }

    public static func extractParts(data: Data?, contentType: String?) -> [MultipartPartMetadata] {
        guard let data, !data.isEmpty, let boundary = extractBoundary(from: contentType) else {
            return []
        }
        return splitMultipart(data: data, boundary: boundary).map(\.metadata)
    }

    public static func formatSummary(
        data: Data,
        contentType: String?,
        config: AppTraceConfig
    ) -> String {
        let mime = baseMimeType(contentType) ?? AppTraceConstants.mimeMultipartFormData
        guard let boundary = extractBoundary(from: contentType) else {
            return "[\(mime) · \(formatBytes(Int64(data.count)))]"
        }
        let parts = splitMultipart(data: data, boundary: boundary)
        let partWord = parts.count == 1 ? "part" : "parts"
        var lines: [String] = ["[\(mime) · \(parts.count) \(partWord) · boundary=\(boundary)]"]
        for (index, part) in parts.enumerated() {
            let meta = part.metadata
            let nameLabel = (meta.fieldName?.isEmpty == false) ? meta.fieldName! : "part_\(index)"
            let partMime = baseMimeType(meta.contentType)
            let isFile = !(meta.filename?.isEmpty ?? true) || isBinaryMediaType(partMime)
            var details: [String] = []
            if isFile, let filename = meta.filename, !filename.isEmpty {
                details.append("file: \(filename)")
            }
            if let partMime, !partMime.isEmpty {
                details.append(partMime)
            }
            if meta.sizeBytes > 0 {
                details.append(formatBytes(meta.sizeBytes))
            }
            var line = "• \(nameLabel)"
            if !details.isEmpty {
                line += " (\(details.joined(separator: " · ")))"
            }
            if !isFile {
                if part.body.count > maxInlineTextPartBytes {
                    line += " = \"[text part · \(formatBytes(Int64(part.body.count)))]\""
                } else if let text = String(data: part.body, encoding: .utf8) {
                    let sanitized = config.sanitizeBody(text) ?? text
                    line += " = \"\(sanitized)\""
                }
            }
            lines.append(line)
        }
        return lines.joined(separator: "\n")
    }

    public static func isGrpcMediaType(_ contentType: String?) -> Bool {
        guard let base = baseMimeType(contentType)?.lowercased() else { return false }
        return base.hasPrefix("application/grpc")
    }

    public static func isBinaryMediaType(_ contentType: String?) -> Bool {
        guard let base = baseMimeType(contentType)?.lowercased() else { return false }
        let pieces = base.split(separator: "/", maxSplits: 1)
        guard pieces.count == 2 else { return false }
        let type = String(pieces[0])
        let subtype = String(pieces[1])
        if type == "image" || type == "video" || type == "audio" || type == "font" || type == "multipart" {
            return true
        }
        return subtype == "octet-stream"
            || subtype == "pdf"
            || subtype == "zip"
            || subtype == "gzip"
            || subtype == "protobuf"
            || subtype == "x-protobuf"
            || subtype == "msgpack"
            || subtype == "cbor"
            || subtype.hasPrefix("grpc")
            || subtype.hasSuffix("+protobuf")
    }

    public static func formatBinaryBodySummary(
        contentType: String?,
        sizeBytes: Int64,
        label: String = "Binary"
    ) -> String {
        let mimeLabel = baseMimeType(contentType) ?? AppTraceConstants.mimeOctetStream
        return "[\(label) · \(mimeLabel) · \(formatBytes(sizeBytes))]"
    }

    public static func formatGrpcBodySummary(
        data: Data,
        contentType: String?,
        grpcStatus: String? = nil,
        grpcMessage: String? = nil,
        label: String = "gRPC"
    ) -> String {
        let mimeLabel = baseMimeType(contentType) ?? "application/grpc"
        let bytes = Array(data)
        if bytes.count >= grpcHeaderBytes {
            let compressed = bytes[0] != 0
            let frameLength = (UInt32(bytes[1]) << 24)
                | (UInt32(bytes[2]) << 16)
                | (UInt32(bytes[3]) << 8)
                | UInt32(bytes[4])
            var details: [String] = [mimeLabel, "compressed=\(compressed)", "frame=\(frameLength) B"]
            if let grpcStatus, !grpcStatus.isEmpty { details.append("grpc-status=\(grpcStatus)") }
            if let grpcMessage, !grpcMessage.isEmpty { details.append("grpc-message=\(grpcMessage)") }
            var out = "[\(label) · \(details.joined(separator: " · "))]"
            if bytes.count > grpcHeaderBytes {
                let end = min(bytes.count, grpcHeaderBytes + maxHexPreviewBytes)
                let slice = bytes[grpcHeaderBytes..<end]
                let hex = slice.map { String(format: "%02X", $0) }.joined(separator: " ")
                out += "\nhex: \(hex)"
                if bytes.count - grpcHeaderBytes > maxHexPreviewBytes { out += " …" }
                let ascii = String(slice.map { (32...126).contains($0) ? Character(UnicodeScalar($0)) : "." })
                if !ascii.trimmingCharacters(in: .whitespaces).isEmpty {
                    out += "\nascii: \(ascii)"
                }
            }
            return out
        } else {
            var details: [String] = [mimeLabel, formatBytes(Int64(bytes.count))]
            if let grpcStatus, !grpcStatus.isEmpty { details.append("grpc-status=\(grpcStatus)") }
            if let grpcMessage, !grpcMessage.isEmpty { details.append("grpc-message=\(grpcMessage)") }
            return "[\(label) · \(details.joined(separator: " · "))]"
        }
    }

    /// Formats any raw HTTP body (multipart, gRPC, binary, gzip/deflate, or UTF-8 text).
    public static func formatBodyForLog(
        data: Data?,
        contentType: String?,
        headers: [String: String],
        config: AppTraceConfig,
        binaryLabel: String
    ) -> String? {
        guard let data, !data.isEmpty else { return nil }
        if contentType?.lowercased().contains("multipart/") == true {
            return formatSummary(data: data, contentType: contentType, config: config)
        }
        if isGrpcMediaType(contentType) {
            return formatGrpcBodySummary(
                data: data,
                contentType: contentType,
                grpcStatus: headerValue(named: "grpc-status", in: headers),
                grpcMessage: headerValue(named: "grpc-message", in: headers)
            )
        }
        if isBinaryMediaType(contentType) {
            return formatBinaryBodySummary(contentType: contentType, sizeBytes: Int64(data.count), label: binaryLabel)
        }
        let encoding = headerValue(named: "content-encoding", in: headers)
        if let decompressed = tryDecompressEncodedBytes(data: data, contentEncoding: encoding, maxBytes: 2 * 1024 * 1024) {
            return config.sanitizeBody(decompressed)
        }
        if let text = String(data: data, encoding: .utf8) {
            return config.sanitizeBody(text)
        }
        return formatBinaryBodySummary(contentType: contentType, sizeBytes: Int64(data.count), label: binaryLabel)
    }

    /// Safely decompresses `gzip`/`x-gzip` or `deflate` bytes using `zlib`.
    public static func tryDecompressEncodedBytes(
        data: Data,
        contentEncoding: String?,
        maxBytes: Int = 2 * 1024 * 1024
    ) -> String? {
        guard let encoding = contentEncoding?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased(),
              encoding == "gzip" || encoding == "x-gzip" || encoding == "deflate" else {
            return nil
        }
        if data.isEmpty { return "" }

        var stream = z_stream()
        let windowBits: Int32 = (encoding == "deflate") ? MAX_WBITS : (MAX_WBITS + 16)
        guard inflateInit2_(&stream, windowBits, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size)) == Z_OK else {
            return nil
        }
        defer { inflateEnd(&stream) }

        let limit = max(1_024, min(maxBytes, 2 * 1024 * 1024))
        var output = Data()
        let chunkSize = 4_096
        var chunk = [UInt8](repeating: 0, count: chunkSize)
        var status: Int32 = Z_OK
        var truncated = false

        data.withUnsafeBytes { rawInput in
            guard let baseAddress = rawInput.bindMemory(to: UInt8.self).baseAddress else { return }
            stream.next_in = UnsafeMutablePointer(mutating: baseAddress)
            stream.avail_in = uInt(data.count)

            while status == Z_OK {
                if output.count >= limit {
                    truncated = true
                    break
                }
                let remaining = min(chunkSize, limit - output.count)
                chunk.withUnsafeMutableBytes { rawOut in
                    stream.next_out = rawOut.bindMemory(to: UInt8.self).baseAddress
                    stream.avail_out = uInt(remaining)
                    status = inflate(&stream, Z_NO_FLUSH)
                }
                let produced = remaining - Int(stream.avail_out)
                if produced > 0 {
                    output.append(contentsOf: chunk[0..<produced])
                }
            }
        }

        guard status == Z_STREAM_END || truncated else { return nil }
        guard let decoded = String(data: output, encoding: .utf8) else { return nil }
        return truncated ? "\(decoded)\n… [truncated decompressed \(encoding) body]" : decoded
    }

    private struct ParsedPart {
        let metadata: MultipartPartMetadata
        let body: Data
    }

    private static func splitMultipart(data: Data, boundary: String) -> [ParsedPart] {
        let delimiter = Data("--\(boundary)".utf8)
        let crlfCrlf = Data("\r\n\r\n".utf8)
        let lfLf = Data("\n\n".utf8)

        var parts: [ParsedPart] = []
        var searchStart = data.startIndex

        while let startRange = data.range(of: delimiter, in: searchStart..<data.endIndex) {
            var partStart = startRange.upperBound
            if partStart + 1 < data.endIndex, data[partStart] == 0x2D, data[partStart + 1] == 0x2D {
                break // closing --boundary--
            }
            if partStart + 1 < data.endIndex, data[partStart] == 0x0D, data[partStart + 1] == 0x0A {
                partStart += 2
            } else if partStart < data.endIndex, data[partStart] == 0x0A {
                partStart += 1
            }
            guard let nextRange = data.range(of: delimiter, in: partStart..<data.endIndex) else {
                break
            }
            var partEnd = nextRange.lowerBound
            if partEnd >= 2, data[partEnd - 2] == 0x0D, data[partEnd - 1] == 0x0A {
                partEnd -= 2
            } else if partEnd >= 1, data[partEnd - 1] == 0x0A {
                partEnd -= 1
            }
            let partSlice = data[partStart..<partEnd]
            let headerSeparator: Range<Data.Index>?
            if let sep = partSlice.range(of: crlfCrlf) {
                headerSeparator = sep
            } else {
                headerSeparator = partSlice.range(of: lfLf)
            }
            if let sep = headerSeparator {
                let headerText = String(data: partSlice[partSlice.startIndex..<sep.lowerBound], encoding: .utf8) ?? ""
                let bodyData = Data(partSlice[sep.upperBound..<partSlice.endIndex])
                var disposition = ""
                var partContentType: String?
                for line in headerText.components(separatedBy: .newlines) {
                    let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                    if trimmed.lowercased().hasPrefix("content-disposition:") {
                        disposition = String(trimmed.dropFirst("content-disposition:".count))
                    } else if trimmed.lowercased().hasPrefix("content-type:") {
                        partContentType = String(trimmed.dropFirst("content-type:".count))
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
                let fieldName = extractDispositionParam("name", from: disposition)
                let filename = extractDispositionParam("filename", from: disposition)
                parts.append(
                    ParsedPart(
                        metadata: MultipartPartMetadata(
                            fieldName: fieldName,
                            filename: filename,
                            contentType: partContentType,
                            sizeBytes: Int64(bodyData.count)
                        ),
                        body: bodyData
                    )
                )
            }
            searchStart = nextRange.lowerBound
        }
        return parts
    }

    private static func extractDispositionParam(_ name: String, from disposition: String) -> String? {
        let pattern = "\\b\(name)\\s*=\\s*\"([^\"]*)\""
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else {
            return nil
        }
        let ns = disposition as NSString
        guard let match = regex.firstMatch(in: disposition, range: NSRange(location: 0, length: ns.length)),
              match.numberOfRanges > 1 else {
            return nil
        }
        return ns.substring(with: match.range(at: 1))
    }

    private static func baseMimeType(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let base = raw.split(separator: ";", maxSplits: 1).first?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (base?.isEmpty == false) ? base : nil
    }

    private static func formatBytes(_ bytes: Int64) -> String {
        if bytes < 1_024 { return "\(bytes) B" }
        if bytes < 1_024 * 1_024 {
            return String(format: "%.1f kB", Double(bytes) / 1_024.0)
        }
        return String(format: "%.2f MB", Double(bytes) / (1_024.0 * 1_024.0))
    }
}
