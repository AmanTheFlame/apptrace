import Foundation


// MARK: - Compact Node Types & Flags (1:1 Port of Android CompactJsonTreeIndex)

private let compactBlockSize = AppTraceConstants.compactJsonBlockSize // 16_384
private let compactBlockMask = compactBlockSize - 1
private let compactBlockShift = 14

public enum CompactJsonNodeType: UInt8, Sendable {
    case object = 0
    case array = 1
    case string = 2
    case number = 3
    case boolean = 4
    case null = 5
    case maxDepth = 6
}

private let compactTypeMask: UInt8 = 0x07
private let compactFlagObjectArray: UInt8 = 0x08
private let compactFlagHasEscapes: UInt8 = 0x10
private let compactFlagBoolTrue: UInt8 = 0x20

// MARK: - Text Row Kinds (Formatted Collapsible JSON Text View)

public enum CompactTextRowKind: UInt8, Sendable {
    case node = 0
    case nodeWithComma = 1
    case closeObject = 2
    case closeObjectWithComma = 3
    case closeArray = 4
    case closeArrayWithComma = 5
}

public struct CompactTextRows: Sendable {
    public let nodeIndices: [Int32]
    public let rowKinds: [UInt8]
    public let depths: [UInt8]

    public var count: Int { nodeIndices.count }
    public var isEmpty: Bool { nodeIndices.isEmpty }

    public init(nodeIndices: [Int32] = [], rowKinds: [UInt8] = [], depths: [UInt8] = []) {
        self.nodeIndices = nodeIndices
        self.rowKinds = rowKinds
        self.depths = depths
    }

    public func nodeIndex(at row: Int) -> Int { Int(nodeIndices[row]) }
    public func kind(at row: Int) -> CompactTextRowKind { CompactTextRowKind(rawValue: rowKinds[row]) ?? .node }
    public func depth(at row: Int) -> Int { Int(depths[row]) }
}

// MARK: - CompactJsonTreeIndex

/// Memory-compact, block-allocated representation of a parsed JSON tree backed directly by the
/// original raw UTF-8 byte buffer. Uses ~22 bytes per node (no `JSONSerialization` AST objects
/// and no per-row path strings), allowing arbitrarily large multi-MB payloads to stream and
/// render smoothly without crashing or truncating.
public final class CompactJsonTreeIndex: @unchecked Sendable {
    public let utf8: ContiguousArray<UInt8>
    public let nodeCount: Int

    private let typeFlagsBlocks: [[UInt8]]
    private let depthBlocks: [[UInt8]]
    private let keyStartBlocks: [[Int32]]
    private let keyLenBlocks: [[Int32]]
    private let valStartBlocks: [[Int32]]
    private let valLenOrCountBlocks: [[Int32]]
    private let skipToBlocks: [[Int32]]
    private let openContainerIndices: [Int32]
    private let openChildCounts: [Int32]

    init(
        utf8: ContiguousArray<UInt8>,
        nodeCount: Int,
        typeFlagsBlocks: [[UInt8]],
        depthBlocks: [[UInt8]],
        keyStartBlocks: [[Int32]],
        keyLenBlocks: [[Int32]],
        valStartBlocks: [[Int32]],
        valLenOrCountBlocks: [[Int32]],
        skipToBlocks: [[Int32]],
        openContainerIndices: [Int32] = [],
        openChildCounts: [Int32] = []
    ) {
        self.utf8 = utf8
        self.nodeCount = nodeCount
        self.typeFlagsBlocks = typeFlagsBlocks
        self.depthBlocks = depthBlocks
        self.keyStartBlocks = keyStartBlocks
        self.keyLenBlocks = keyLenBlocks
        self.valStartBlocks = valStartBlocks
        self.valLenOrCountBlocks = valLenOrCountBlocks
        self.skipToBlocks = skipToBlocks
        self.openContainerIndices = openContainerIndices
        self.openChildCounts = openChildCounts
    }

    @inline(__always)
    public func nodeType(at index: Int) -> CompactJsonNodeType {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return CompactJsonNodeType(rawValue: typeFlagsBlocks[block][offset] & compactTypeMask) ?? .null
    }

    @inline(__always)
    public func isObjectArray(at index: Int) -> Bool {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return (typeFlagsBlocks[block][offset] & compactFlagObjectArray) != 0
    }

    @inline(__always)
    public func hasEscapes(at index: Int) -> Bool {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return (typeFlagsBlocks[block][offset] & compactFlagHasEscapes) != 0
    }

    @inline(__always)
    public func boolValue(at index: Int) -> Bool {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return (typeFlagsBlocks[block][offset] & compactFlagBoolTrue) != 0
    }

    @inline(__always)
    public func depth(at index: Int) -> Int {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return Int(depthBlocks[block][offset])
    }

    @inline(__always)
    public func isContainer(at index: Int) -> Bool {
        let t = nodeType(at: index)
        return t == .object || t == .array
    }

    @inline(__always)
    public func isObject(at index: Int) -> Bool {
        nodeType(at: index) == .object
    }

    /// Returns the object key name for `index`, or `nil` for the root node and array elements.
    public func keyName(at index: Int) -> String? {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        let start = Int(keyStartBlocks[block][offset])
        if start < 0 { return nil }
        let len = Int(keyLenBlocks[block][offset])
        if hasEscapes(at: index) {
            return unescapeJsonRange(utf8, start: start, length: len)
        }
        return sliceString(utf8, start: start, length: len)
    }

    /// Returns the 0-based array index when `index` is a direct element of a JSON array,
    /// encoded in negative `keyStart` slots (`-2 -> 0`, `-3 -> 1`, ...).
    @inline(__always)
    public func arrayIndex(at index: Int) -> Int? {
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        let start = Int(keyStartBlocks[block][offset])
        return start <= -2 ? -(start + 2) : nil
    }

    public func childCount(at index: Int) -> Int {
        if !openContainerIndices.isEmpty {
            let target = Int32(index)
            for i in 0..<openContainerIndices.count where openContainerIndices[i] == target {
                return Int(openChildCounts[i])
            }
        }
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return Int(valLenOrCountBlocks[block][offset])
    }

    /// Node index immediately following the entire subtree rooted at `index`, enabling O(1) skips
    /// over collapsed containers during visibility scans.
    public func skipTo(at index: Int) -> Int {
        if !openContainerIndices.isEmpty {
            let target = Int32(index)
            for i in 0..<openContainerIndices.count where openContainerIndices[i] == target {
                return nodeCount
            }
        }
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        return min(Int(skipToBlocks[block][offset]), nodeCount)
    }

    /// Returns `true` when `index` is a container still waiting for its closing token while streaming.
    public func isOpenContainer(at index: Int) -> Bool {
        if openContainerIndices.isEmpty { return false }
        let target = Int32(index)
        for idx in openContainerIndices where idx == target { return true }
        return false
    }

    /// Returns the unescaped primitive value string for copying or display.
    public func rawPrimitiveValue(at index: Int) -> String {
        switch nodeType(at: index) {
        case .string:
            let block = index >> compactBlockShift
            let offset = index & compactBlockMask
            let start = Int(valStartBlocks[block][offset])
            let len = Int(valLenOrCountBlocks[block][offset])
            if hasEscapes(at: index) {
                return unescapeJsonRange(utf8, start: start, length: len)
            }
            return sliceString(utf8, start: start, length: len)
        case .number:
            let block = index >> compactBlockShift
            let offset = index & compactBlockMask
            let start = Int(valStartBlocks[block][offset])
            let len = Int(valLenOrCountBlocks[block][offset])
            return sliceString(utf8, start: start, length: len)
        case .boolean:
            return boolValue(at: index) ? "true" : "false"
        case .null:
            return "null"
        case .maxDepth:
            return "… (max depth reached)"
        case .object, .array:
            return ""
        }
    }

    public func typeBadge(at index: Int) -> String {
        switch nodeType(at: index) {
        case .object: return "Obj"
        case .array: return "Arr"
        case .string: return "Str"
        case .number: return "Num"
        case .boolean: return "Bool"
        case .null: return "Null"
        case .maxDepth: return "…"
        }
    }

    /// Returns a short display value for Table/Tree previews.
    public func formattedScalarValue(at index: Int) -> String {
        switch nodeType(at: index) {
        case .string:
            return "\"\(rawPrimitiveValue(at: index))\""
        case .number, .boolean, .null, .maxDepth:
            return rawPrimitiveValue(at: index)
        case .object:
            let c = childCount(at: index)
            return c == 0 ? "{ }" : "{ \(c) \(c == 1 ? "key" : "keys") }"
        case .array:
            let c = childCount(at: index)
            return c == 0 ? "[ ]" : "[ \(c) \(c == 1 ? "item" : "items") ]"
        }
    }

    /// Returns a short inline preview of an object's first primitive child (e.g. `"id": "POQ-88412"`)
    /// for collapsed rows in formatted JSON Text view.
    public func firstPrimitivePreview(
        containerIndex: Int,
        maxValueChars: Int = AppTraceConstants.jsonPreviewValueMaxChars
    ) -> String? {
        guard nodeType(at: containerIndex) == .object else { return nil }
        guard childCount(at: containerIndex) > 0 else { return nil }
        let firstChild = containerIndex + 1
        guard firstChild < nodeCount, !isContainer(at: firstChild) else { return nil }
        guard let key = keyName(at: firstChild) else { return nil }
        let t = nodeType(at: firstChild)
        var val = rawPrimitiveValue(at: firstChild)
        if val.count > maxValueChars {
            val = String(val.prefix(maxValueChars)) + "…"
        }
        let formatted = (t == .string) ? "\"\(val)\"" : val
        return "\"\(key)\": \(formatted)"
    }

    /// Returns a compact visible row mapping, or `nil` when all nodes are visible (identity map).
    public func buildVisibleNodeIndices(
        defaultCollapsed: Bool,
        overrides: [Int: Bool]
    ) -> [Int32]? {
        if nodeCount == 0 { return [] }
        if !defaultCollapsed && overrides.isEmpty { return nil }
        var out: [Int32] = []
        out.reserveCapacity(defaultCollapsed ? 32 : min(nodeCount, 4_096))
        var i = 0
        while i < nodeCount {
            out.append(Int32(i))
            if isContainer(at: i) {
                let isCollapsed = overrides[i] ?? defaultCollapsed
                i = isCollapsed ? skipTo(at: i) : (i + 1)
            } else {
                i += 1
            }
        }
        return out
    }

    /// Returns `true` when every container node is currently expanded.
    public func areAllContainersExpanded(
        defaultCollapsed: Bool,
        overrides: [Int: Bool]
    ) -> Bool {
        if nodeCount == 0 { return true }
        if defaultCollapsed {
            let maxScan = min(nodeCount, AppTraceConstants.jsonTreeMaxCollectPaths)
            for i in 0..<maxScan {
                if isContainer(at: i) && childCount(at: i) > 0 && overrides[i] != false {
                    return false
                }
            }
            return true
        }
        return !overrides.values.contains(true)
    }

    /// Builds flat rows (including closing braces/brackets and trailing commas) for formatted
    /// collapsible JSON Text view backed directly by this compact index.
    public func buildTextRows(
        defaultCollapsed: Bool,
        overrides: [Int: Bool]
    ) -> CompactTextRows {
        if nodeCount == 0 { return CompactTextRows() }
        let initialCap = defaultCollapsed ? 32 : min(nodeCount, 262_144)
        var outIndices: [Int32] = []
        var outKinds: [UInt8] = []
        var outDepths: [UInt8] = []
        outIndices.reserveCapacity(initialCap)
        outKinds.reserveCapacity(initialCap)
        outDepths.reserveCapacity(initialCap)

        var closeNodes: [Int] = []
        var closeDepths: [Int] = []
        var closeEnds: [Int] = []
        var closeFlags: [UInt8] = [] // bit 0 = isObject, bit 1 = hasComma

        func emitClosingRow() {
            let cNode = closeNodes.removeLast()
            let cDepth = closeDepths.removeLast()
            closeEnds.removeLast()
            let flags = closeFlags.removeLast()
            if isOpenContainer(at: cNode) { return }
            let isObj = (flags & 1) != 0
            let hasComma = (flags & 2) != 0
            let kind: CompactTextRowKind
            if isObj && hasComma { kind = .closeObjectWithComma }
            else if isObj { kind = .closeObject }
            else if hasComma { kind = .closeArrayWithComma }
            else { kind = .closeArray }
            outIndices.append(Int32(cNode))
            outKinds.append(kind.rawValue)
            outDepths.append(UInt8(min(cDepth, 255)))
        }

        var i = 0
        while i < nodeCount {
            while let topEnd = closeEnds.last, i >= topEnd {
                emitClosingRow()
            }
            let nextSibling = skipTo(at: i)
            let hasNextSibling = (closeEnds.last.map { nextSibling < $0 }) ?? false
            let rowDepth = UInt8(min(depth(at: i), 255))
            if isContainer(at: i) {
                let count = childCount(at: i)
                let isCollapsed = overrides[i] ?? defaultCollapsed
                let isObj = nodeType(at: i) == .object
                if count == 0 || isCollapsed {
                    outIndices.append(Int32(i))
                    outKinds.append((hasNextSibling ? CompactTextRowKind.nodeWithComma : .node).rawValue)
                    outDepths.append(rowDepth)
                    i = nextSibling
                } else {
                    outIndices.append(Int32(i))
                    outKinds.append(CompactTextRowKind.node.rawValue)
                    outDepths.append(rowDepth)
                    closeNodes.append(i)
                    closeDepths.append(depth(at: i))
                    closeEnds.append(nextSibling)
                    closeFlags.append((isObj ? 1 : 0) | (hasNextSibling ? 2 : 0))
                    i += 1
                }
            } else {
                outIndices.append(Int32(i))
                outKinds.append((hasNextSibling ? CompactTextRowKind.nodeWithComma : .node).rawValue)
                outDepths.append(rowDepth)
                i += 1
            }
        }
        while !closeEnds.isEmpty {
            emitClosingRow()
        }
        return CompactTextRows(nodeIndices: outIndices, rowKinds: outKinds, depths: outDepths)
    }

    /// Returns `true` when `query` matches the key or primitive value at `index`.
    public func matchesQuery(at index: Int, query: String) -> Bool {
        guard !query.isEmpty else { return false }
        let block = index >> compactBlockShift
        let offset = index & compactBlockMask
        let qBytes = Array(query.utf8)
        let keyStart = Int(keyStartBlocks[block][offset])
        if keyStart >= 0 {
            let keyLen = Int(keyLenBlocks[block][offset])
            if containsIgnoreCaseBytes(utf8, start: keyStart, length: keyLen, query: qBytes) {
                return true
            }
        }
        switch nodeType(at: index) {
        case .string, .number:
            let valStart = Int(valStartBlocks[block][offset])
            let valLen = Int(valLenOrCountBlocks[block][offset])
            return containsIgnoreCaseBytes(utf8, start: valStart, length: valLen, query: qBytes)
        case .boolean:
            let text = boolValue(at: index) ? "true" : "false"
            return text.range(of: query, options: .caseInsensitive) != nil
        case .null:
            return "null".range(of: query, options: .caseInsensitive) != nil
        default:
            return false
        }
    }
}

// MARK: - Streaming Progress Snapshot

public struct CompactJsonTreeState: Sendable {
    public let isLoading: Bool
    public let isComplete: Bool
    public let isInvalidJson: Bool
    public let bytesProcessed: Int
    public let totalBytes: Int
    public let index: CompactJsonTreeIndex?

    public init(
        isLoading: Bool = false,
        isComplete: Bool = true,
        isInvalidJson: Bool = false,
        bytesProcessed: Int = 0,
        totalBytes: Int = 0,
        index: CompactJsonTreeIndex? = nil
    ) {
        self.isLoading = isLoading
        self.isComplete = isComplete
        self.isInvalidJson = isInvalidJson
        self.bytesProcessed = bytesProcessed
        self.totalBytes = totalBytes
        self.index = index
    }

    public var progress: Double {
        if totalBytes <= 0 { return isComplete ? 1.0 : 0.0 }
        return min(max(Double(bytesProcessed) / Double(totalBytes), 0.0), 1.0)
    }
}

// MARK: - Iterative Chunk-Streaming Parser (Zero Recursion, Zero Size Limit)

public enum CompactJsonTreeParser {
    private enum State {
        case expectValue
        case expectKeyOrEnd
        case expectColon
        case expectCommaOrEnd
        case expectArrayValueOrEnd
    }

    /// Streams `raw` into compact index blocks on the calling thread/task, invoking `onProgress`
    /// every `progressStepBytes` with live partial `CompactJsonTreeIndex` snapshots so the UI can
    /// render rows progressively before parsing completes. Stops immediately on `Task` cancellation.
    public static func parseStreaming(
        raw: String,
        maxDepth: Int = AppTraceConstants.maxJsonTreeDepth,
        progressStepBytes: Int = AppTraceConstants.compactJsonChunkProgressBytes,
        yieldNanoseconds: UInt64 = 0,
        onProgress: @Sendable (CompactJsonTreeState) async -> Void = { _ in }
    ) async -> CompactJsonTreeState {
        let utf8 = ContiguousArray(raw.utf8)
        return await parseStreaming(
            utf8: utf8,
            maxDepth: maxDepth,
            progressStepBytes: progressStepBytes,
            yieldNanoseconds: yieldNanoseconds,
            onProgress: onProgress
        )
    }

    public static func parseStreaming(
        utf8: ContiguousArray<UInt8>,
        maxDepth: Int = AppTraceConstants.maxJsonTreeDepth,
        progressStepBytes: Int = AppTraceConstants.compactJsonChunkProgressBytes,
        yieldNanoseconds: UInt64 = 0,
        onProgress: @Sendable (CompactJsonTreeState) async -> Void = { _ in }
    ) async -> CompactJsonTreeState {
        let totalLen = utf8.count
        guard totalLen > 0 else {
            return CompactJsonTreeState(isLoading: false, isComplete: true, isInvalidJson: true)
        }
        var pos = skipWhitespace(utf8, from: 0, len: totalLen)
        guard pos < totalLen, (utf8[pos] == 0x7B || utf8[pos] == 0x5B) else { // '{' or '['
            return invalidState(totalLen: totalLen)
        }

        let builder = CompactNodeBuilder(utf8: utf8)
        let safeStep = max(progressStepBytes, 4_096)
        var nextEmitAt = safeStep

        // Explicit container stacks prevent stack overflow on deeply nested payloads.
        var containerNodes: [Int32] = []
        var containerTypes: [UInt8] = []
        var containerCounts: [Int32] = []
        var containerAllObjects: [Bool] = []
        containerNodes.reserveCapacity(32)
        containerTypes.reserveCapacity(32)
        containerCounts.reserveCapacity(32)
        containerAllObjects.reserveCapacity(32)

        var state: State = .expectValue
        var pendingKeyStart: Int32 = -1
        var pendingKeyLen: Int32 = 0
        var pendingKeyEscaped = false

        @inline(__always)
        func closeTopContainer(expectedType: UInt8) -> Bool {
            guard let lastType = containerTypes.last, lastType == expectedType else { return false }
            let nodeIdx = Int(containerNodes.removeLast())
            containerTypes.removeLast()
            let count = containerCounts.removeLast()
            let allObjects = containerAllObjects.removeLast()
            builder.closeContainer(
                nodeIndex: nodeIdx,
                childCount: count,
                isObjectArray: expectedType == CompactJsonNodeType.array.rawValue && count > 0 && allObjects
            )
            return true
        }

        while true {
            pos = skipWhitespace(utf8, from: pos, len: totalLen)
            if pos >= totalLen {
                if containerNodes.isEmpty && state == .expectCommaOrEnd { break }
                return invalidState(totalLen: totalLen)
            }

            if pos >= nextEmitAt {
                if Task.isCancelled {
                    return invalidState(totalLen: totalLen)
                }
                let snapshot = builder.snapshot(openNodes: containerNodes, openCounts: containerCounts)
                await onProgress(
                    CompactJsonTreeState(
                        isLoading: true,
                        isComplete: false,
                        bytesProcessed: min(pos, totalLen),
                        totalBytes: totalLen,
                        index: snapshot
                    )
                )
                nextEmitAt = pos + safeStep
                if yieldNanoseconds > 0 {
                    try? await Task.sleep(nanoseconds: yieldNanoseconds)
                } else {
                    await Task.yield()
                }
            }

            let ch = utf8[pos]
            switch state {
            case .expectKeyOrEnd:
                if ch == 0x7D { // '}'
                    if let c = containerCounts.last, c > 0 {
                        return invalidState(totalLen: totalLen)
                    }
                    pos += 1
                    if !closeTopContainer(expectedType: CompactJsonNodeType.object.rawValue) {
                        return invalidState(totalLen: totalLen)
                    }
                    if containerNodes.isEmpty {
                        pos = skipWhitespace(utf8, from: pos, len: totalLen)
                        if pos != totalLen { return invalidState(totalLen: totalLen) }
                        let finalIndex = builder.snapshot(openNodes: [], openCounts: [])
                        return CompactJsonTreeState(
                            isLoading: false,
                            isComplete: true,
                            isInvalidJson: false,
                            bytesProcessed: totalLen,
                            totalBytes: totalLen,
                            index: finalIndex
                        )
                    }
                    state = .expectCommaOrEnd
                } else if ch == 0x22 { // '"'
                    let strEnd = scanStringEnd(utf8, openQuotePos: pos, len: totalLen)
                    if strEnd < 0 { return invalidState(totalLen: totalLen) }
                    pendingKeyStart = Int32(pos + 1)
                    pendingKeyLen = Int32(strEnd - (pos + 1))
                    pendingKeyEscaped = hasBackslash(utf8, start: pos + 1, length: strEnd - (pos + 1))
                    pos = strEnd + 1
                    state = .expectColon
                } else {
                    return invalidState(totalLen: totalLen)
                }

            case .expectColon:
                if ch != 0x3A { return invalidState(totalLen: totalLen) } // ':'
                pos += 1
                state = .expectValue

            case .expectArrayValueOrEnd:
                if ch == 0x5D { // ']'
                    pos += 1
                    if !closeTopContainer(expectedType: CompactJsonNodeType.array.rawValue) {
                        return invalidState(totalLen: totalLen)
                    }
                    if containerNodes.isEmpty {
                        pos = skipWhitespace(utf8, from: pos, len: totalLen)
                        if pos != totalLen { return invalidState(totalLen: totalLen) }
                        let finalIndex = builder.snapshot(openNodes: [], openCounts: [])
                        return CompactJsonTreeState(
                            isLoading: false,
                            isComplete: true,
                            isInvalidJson: false,
                            bytesProcessed: totalLen,
                            totalBytes: totalLen,
                            index: finalIndex
                        )
                    }
                    state = .expectCommaOrEnd
                } else {
                    state = .expectValue
                    continue
                }

            case .expectCommaOrEnd:
                guard let parentType = containerTypes.last else {
                    return invalidState(totalLen: totalLen)
                }
                if ch == 0x2C { // ','
                    pos += 1
                    state = (parentType == CompactJsonNodeType.object.rawValue) ? .expectKeyOrEnd : .expectValue
                } else if ch == 0x7D { // '}'
                    pos += 1
                    if !closeTopContainer(expectedType: CompactJsonNodeType.object.rawValue) {
                        return invalidState(totalLen: totalLen)
                    }
                    if containerNodes.isEmpty {
                        pos = skipWhitespace(utf8, from: pos, len: totalLen)
                        if pos != totalLen { return invalidState(totalLen: totalLen) }
                        let finalIndex = builder.snapshot(openNodes: [], openCounts: [])
                        return CompactJsonTreeState(
                            isLoading: false,
                            isComplete: true,
                            isInvalidJson: false,
                            bytesProcessed: totalLen,
                            totalBytes: totalLen,
                            index: finalIndex
                        )
                    }
                } else if ch == 0x5D { // ']'
                    pos += 1
                    if !closeTopContainer(expectedType: CompactJsonNodeType.array.rawValue) {
                        return invalidState(totalLen: totalLen)
                    }
                    if containerNodes.isEmpty {
                        pos = skipWhitespace(utf8, from: pos, len: totalLen)
                        if pos != totalLen { return invalidState(totalLen: totalLen) }
                        let finalIndex = builder.snapshot(openNodes: [], openCounts: [])
                        return CompactJsonTreeState(
                            isLoading: false,
                            isComplete: true,
                            isInvalidJson: false,
                            bytesProcessed: totalLen,
                            totalBytes: totalLen,
                            index: finalIndex
                        )
                    }
                } else {
                    return invalidState(totalLen: totalLen)
                }

            case .expectValue:
                let depth = containerNodes.count
                let isArrayChild = !containerNodes.isEmpty && containerTypes[containerTypes.count - 1] == CompactJsonNodeType.array.rawValue
                let childIndex = isArrayChild ? Int(containerCounts[containerCounts.count - 1]) : -1
                let encodedKeyStart: Int32 = isArrayChild ? Int32(-(childIndex + 2)) : (pendingKeyStart >= 0 ? pendingKeyStart : -1)
                let encodedKeyLen: Int32 = isArrayChild ? 0 : pendingKeyLen
                let keyEscapedFlag: UInt8 = (!isArrayChild && pendingKeyEscaped) ? compactFlagHasEscapes : 0

                if !containerCounts.isEmpty {
                    containerCounts[containerCounts.count - 1] += 1
                }
                if isArrayChild && ch != 0x7B {
                    containerAllObjects[containerAllObjects.count - 1] = false
                }

                // Guard deep nesting without recursion / stack overflow.
                if depth >= maxDepth && (ch == 0x7B || ch == 0x5B) {
                    let skipEnd = skipBalancedContainer(utf8, start: pos, len: totalLen)
                    if skipEnd < 0 { return invalidState(totalLen: totalLen) }
                    _ = builder.add(
                        typeAndFlags: CompactJsonNodeType.maxDepth.rawValue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: Int32(skipEnd - pos)
                    )
                    pos = skipEnd
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectCommaOrEnd
                    continue
                }

                if ch == 0x7B { // '{'
                    let nodeIdx = builder.add(
                        typeAndFlags: CompactJsonNodeType.object.rawValue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: 0
                    )
                    containerNodes.append(Int32(nodeIdx))
                    containerTypes.append(CompactJsonNodeType.object.rawValue)
                    containerCounts.append(0)
                    containerAllObjects.append(false)
                    pos += 1
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectKeyOrEnd
                } else if ch == 0x5B { // '['
                    let nodeIdx = builder.add(
                        typeAndFlags: CompactJsonNodeType.array.rawValue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: 0
                    )
                    containerNodes.append(Int32(nodeIdx))
                    containerTypes.append(CompactJsonNodeType.array.rawValue)
                    containerCounts.append(0)
                    containerAllObjects.append(true)
                    pos += 1
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectArrayValueOrEnd
                } else if ch == 0x22 { // '"'
                    let strEnd = scanStringEnd(utf8, openQuotePos: pos, len: totalLen)
                    if strEnd < 0 { return invalidState(totalLen: totalLen) }
                    let vStart = pos + 1
                    let vLen = strEnd - vStart
                    let vEsc: UInt8 = hasBackslash(utf8, start: vStart, length: vLen) ? compactFlagHasEscapes : 0
                    _ = builder.add(
                        typeAndFlags: CompactJsonNodeType.string.rawValue | keyEscapedFlag | vEsc,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(vStart),
                        valLenOrCount: Int32(vLen)
                    )
                    pos = strEnd + 1
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectCommaOrEnd
                } else if ch == 0x74 { // 'true'
                    guard matchesLiteral(utf8, at: pos, len: totalLen, bytes: [0x74, 0x72, 0x75, 0x65]) else {
                        return invalidState(totalLen: totalLen)
                    }
                    _ = builder.add(
                        typeAndFlags: CompactJsonNodeType.boolean.rawValue | compactFlagBoolTrue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: 4
                    )
                    pos += 4
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectCommaOrEnd
                } else if ch == 0x66 { // 'false'
                    guard matchesLiteral(utf8, at: pos, len: totalLen, bytes: [0x66, 0x61, 0x6C, 0x73, 0x65]) else {
                        return invalidState(totalLen: totalLen)
                    }
                    _ = builder.add(
                        typeAndFlags: CompactJsonNodeType.boolean.rawValue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: 5
                    )
                    pos += 5
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectCommaOrEnd
                } else if ch == 0x6E { // 'null'
                    guard matchesLiteral(utf8, at: pos, len: totalLen, bytes: [0x6E, 0x75, 0x6C, 0x6C]) else {
                        return invalidState(totalLen: totalLen)
                    }
                    _ = builder.add(
                        typeAndFlags: CompactJsonNodeType.null.rawValue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: 4
                    )
                    pos += 4
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectCommaOrEnd
                } else {
                    let numEnd = scanNumberEnd(utf8, start: pos, len: totalLen)
                    if numEnd < 0 { return invalidState(totalLen: totalLen) }
                    _ = builder.add(
                        typeAndFlags: CompactJsonNodeType.number.rawValue | keyEscapedFlag,
                        depth: UInt8(min(depth, 255)),
                        keyStart: encodedKeyStart,
                        keyLen: encodedKeyLen,
                        valStart: Int32(pos),
                        valLenOrCount: Int32(numEnd - pos)
                    )
                    pos = numEnd
                    pendingKeyStart = -1; pendingKeyLen = 0; pendingKeyEscaped = false
                    state = .expectCommaOrEnd
                }
            }
        }

        let finalIndex = builder.snapshot(openNodes: [], openCounts: [])
        return CompactJsonTreeState(
            isLoading: false,
            isComplete: true,
            isInvalidJson: false,
            bytesProcessed: totalLen,
            totalBytes: totalLen,
            index: finalIndex
        )
    }

    private static func invalidState(totalLen: Int) -> CompactJsonTreeState {
        CompactJsonTreeState(
            isLoading: false,
            isComplete: true,
            isInvalidJson: true,
            bytesProcessed: totalLen,
            totalBytes: totalLen,
            index: nil
        )
    }

    @inline(__always)
    private static func skipWhitespace(_ utf8: ContiguousArray<UInt8>, from: Int, len: Int) -> Int {
        var i = from
        while i < len {
            let ch = utf8[i]
            if ch == 0x20 || ch == 0x0A || ch == 0x0D || ch == 0x09 {
                i += 1
            } else {
                break
            }
        }
        return i
    }

    @inline(__always)
    private static func scanStringEnd(_ utf8: ContiguousArray<UInt8>, openQuotePos: Int, len: Int) -> Int {
        var i = openQuotePos + 1
        while i < len {
            let ch = utf8[i]
            if ch == 0x5C { // '\\'
                i += 2
            } else if ch == 0x22 { // '"'
                return i
            } else {
                i += 1
            }
        }
        return -1
    }

    @inline(__always)
    private static func hasBackslash(_ utf8: ContiguousArray<UInt8>, start: Int, length: Int) -> Bool {
        let end = start + length
        var i = start
        while i < end {
            if utf8[i] == 0x5C { return true }
            i += 1
        }
        return false
    }

    @inline(__always)
    private static func matchesLiteral(_ utf8: ContiguousArray<UInt8>, at pos: Int, len: Int, bytes: [UInt8]) -> Bool {
        guard pos + bytes.count <= len else { return false }
        for k in 0..<bytes.count {
            if utf8[pos + k] != bytes[k] { return false }
        }
        return true
    }

    private static func scanNumberEnd(_ utf8: ContiguousArray<UInt8>, start: Int, len: Int) -> Int {
        var i = start
        if i < len && utf8[i] == 0x2D { i += 1 } // '-'
        guard i < len, utf8[i] >= 0x30 && utf8[i] <= 0x39 else { return -1 }
        if utf8[i] == 0x30 {
            i += 1
        } else {
            while i < len && utf8[i] >= 0x30 && utf8[i] <= 0x39 { i += 1 }
        }
        if i < len && utf8[i] == 0x2E { // '.'
            i += 1
            guard i < len, utf8[i] >= 0x30 && utf8[i] <= 0x39 else { return -1 }
            while i < len && utf8[i] >= 0x30 && utf8[i] <= 0x39 { i += 1 }
        }
        if i < len && (utf8[i] == 0x65 || utf8[i] == 0x45) { // 'e' / 'E'
            i += 1
            if i < len && (utf8[i] == 0x2B || utf8[i] == 0x2D) { i += 1 } // '+' / '-'
            guard i < len, utf8[i] >= 0x30 && utf8[i] <= 0x39 else { return -1 }
            while i < len && utf8[i] >= 0x30 && utf8[i] <= 0x39 { i += 1 }
        }
        return i
    }

    private static func skipBalancedContainer(_ utf8: ContiguousArray<UInt8>, start: Int, len: Int) -> Int {
        var i = start
        var depth = 0
        var inString = false
        while i < len {
            let ch = utf8[i]
            if inString {
                if ch == 0x5C {
                    i += 2
                    continue
                }
                if ch == 0x22 { inString = false }
            } else {
                if ch == 0x22 { inString = true }
                else if ch == 0x7B || ch == 0x5B { depth += 1 }
                else if ch == 0x7D || ch == 0x5D {
                    depth -= 1
                    if depth == 0 { return i + 1 }
                }
            }
            i += 1
        }
        return -1
    }
}

// MARK: - Block-Allocated Node Builder

private final class CompactNodeBuilder {
    private let utf8: ContiguousArray<UInt8>
    private var typeFlagsBlocks: [[UInt8]] = []
    private var depthBlocks: [[UInt8]] = []
    private var keyStartBlocks: [[Int32]] = []
    private var keyLenBlocks: [[Int32]] = []
    private var valStartBlocks: [[Int32]] = []
    private var valLenOrCountBlocks: [[Int32]] = []
    private var skipToBlocks: [[Int32]] = []
    private var size = 0

    init(utf8: ContiguousArray<UInt8>) {
        self.utf8 = utf8
    }

    func add(
        typeAndFlags: UInt8,
        depth: UInt8,
        keyStart: Int32,
        keyLen: Int32,
        valStart: Int32,
        valLenOrCount: Int32
    ) -> Int {
        let idx = size
        let block = idx >> compactBlockShift
        let offset = idx & compactBlockMask
        if block >= typeFlagsBlocks.count {
            typeFlagsBlocks.append(Array(repeating: 0, count: compactBlockSize))
            depthBlocks.append(Array(repeating: 0, count: compactBlockSize))
            keyStartBlocks.append(Array(repeating: 0, count: compactBlockSize))
            keyLenBlocks.append(Array(repeating: 0, count: compactBlockSize))
            valStartBlocks.append(Array(repeating: 0, count: compactBlockSize))
            valLenOrCountBlocks.append(Array(repeating: 0, count: compactBlockSize))
            skipToBlocks.append(Array(repeating: 0, count: compactBlockSize))
        }
        typeFlagsBlocks[block][offset] = typeAndFlags
        depthBlocks[block][offset] = depth
        keyStartBlocks[block][offset] = keyStart
        keyLenBlocks[block][offset] = keyLen
        valStartBlocks[block][offset] = valStart
        valLenOrCountBlocks[block][offset] = valLenOrCount
        skipToBlocks[block][offset] = Int32(idx + 1)
        size = idx + 1
        return idx
    }

    func closeContainer(nodeIndex: Int, childCount: Int32, isObjectArray: Bool) {
        let block = nodeIndex >> compactBlockShift
        let offset = nodeIndex & compactBlockMask
        valLenOrCountBlocks[block][offset] = childCount
        skipToBlocks[block][offset] = Int32(size)
        if isObjectArray {
            typeFlagsBlocks[block][offset] |= compactFlagObjectArray
        }
    }

    func snapshot(openNodes: [Int32], openCounts: [Int32]) -> CompactJsonTreeIndex {
        CompactJsonTreeIndex(
            utf8: utf8,
            nodeCount: size,
            typeFlagsBlocks: typeFlagsBlocks,
            depthBlocks: depthBlocks,
            keyStartBlocks: keyStartBlocks,
            keyLenBlocks: keyLenBlocks,
            valStartBlocks: valStartBlocks,
            valLenOrCountBlocks: valLenOrCountBlocks,
            skipToBlocks: skipToBlocks,
            openContainerIndices: openNodes,
            openChildCounts: openCounts
        )
    }
}

// MARK: - Bounded Cache & Helpers (Mirroring Android largeJsonCache + Raw Chunk Splitter)

public final class CompactJsonCache: @unchecked Sendable {
    public static let shared = CompactJsonCache()
    private let lock = NSLock()
    private var entries: [String: CompactJsonTreeIndex] = [:]
    private var order: [String] = []
    private let maxEntries = AppTraceConstants.jsonTreeCacheMaxStrongEntries

    public static func cacheKey(for raw: String) -> String {
        let count = raw.utf8.count
        let prefix = raw.prefix(32)
        let suffix = raw.suffix(32)
        return "\(count):\(prefix):\(suffix)"
    }

    public func get(key: String) -> CompactJsonTreeIndex? {
        lock.lock()
        defer { lock.unlock() }
        return entries[key]
    }

    public func set(_ index: CompactJsonTreeIndex, for key: String) {
        lock.lock()
        defer { lock.unlock() }
        if entries[key] != nil {
            order.removeAll { $0 == key }
        }
        entries[key] = index
        order.append(key)
        while order.count > maxEntries {
            let evicted = order.removeFirst()
            entries.removeValue(forKey: evicted)
        }
    }

    public func clear() {
        lock.lock()
        defer { lock.unlock() }
        entries.removeAll()
        order.removeAll()
    }
}

/// Fast leading-token check matching Android's `isLikelyJsonBody`.
public func isLikelyJsonBody(_ raw: String) -> Bool {
    for byte in raw.utf8 {
        if byte == 0x20 || byte == 0x0A || byte == 0x0D || byte == 0x09 { continue }
        return byte == 0x7B || byte == 0x5B // '{' or '['
    }
    return false
}

/// Splits non-JSON or malformed text into bounded chunks with newline lookahead so SwiftUI's
/// `LazyVStack` never tries to lay out a multi-hundred-KB single `Text` view.
public func splitTextIntoRawChunks(
    _ text: String,
    chunkSize: Int = AppTraceConstants.rawBodyChunkChars,
    lookahead: Int = AppTraceConstants.rawBodyChunkNewlineLookaheadChars
) -> [(offset: Int, text: String)] {
    guard !text.isEmpty else { return [] }
    let safeChunk = max(chunkSize, 1)
    let safeLookahead = max(lookahead, 0)
    let utf8 = Array(text.utf8)
    let total = utf8.count
    var out: [(offset: Int, text: String)] = []
    out.reserveCapacity(total / safeChunk + 1)

    var start = 0
    while start < total {
        var targetEnd = min(start + safeChunk, total)
        // Avoid splitting inside a multi-byte UTF-8 sequence.
        while targetEnd < total && (utf8[targetEnd] & 0xC0) == 0x80 {
            targetEnd += 1
        }
        var end = targetEnd
        if targetEnd < total {
            let limit = min(targetEnd + safeLookahead, total)
            var scan = targetEnd
            while scan < limit {
                if utf8[scan] == 0x0A { // '\n'
                    end = scan + 1
                    break
                }
                scan += 1
            }
        }
        let slice = String(decoding: utf8[start..<end], as: UTF8.self)
        out.append((offset: start, text: slice))
        start = end
    }
    return out
}

// MARK: - Low-Level UTF-8 Helpers

@inline(__always)
private func sliceString(_ utf8: ContiguousArray<UInt8>, start: Int, length: Int) -> String {
    guard length > 0, start >= 0, start + length <= utf8.count else { return "" }
    return String(decoding: utf8[start..<(start + length)], as: UTF8.self)
}

private func containsIgnoreCaseBytes(
    _ utf8: ContiguousArray<UInt8>,
    start: Int,
    length: Int,
    query: [UInt8]
) -> Bool {
    let qLen = query.count
    if qLen == 0 { return true }
    if qLen > length { return false }
    let maxStart = start + length - qLen
    var i = start
    while i <= maxStart {
        var matched = true
        for k in 0..<qLen {
            let a = asciiLower(utf8[i + k])
            let b = asciiLower(query[k])
            if a != b { matched = false; break }
        }
        if matched { return true }
        i += 1
    }
    return false
}

@inline(__always)
private func asciiLower(_ b: UInt8) -> UInt8 {
    (b >= 0x41 && b <= 0x5A) ? (b + 32) : b
}

private func unescapeJsonRange(_ utf8: ContiguousArray<UInt8>, start: Int, length: Int) -> String {
    let end = start + length
    var out: [UInt8] = []
    out.reserveCapacity(length)
    var i = start
    while i < end {
        let ch = utf8[i]
        if ch == 0x5C && i + 1 < end { // '\\'
            let next = utf8[i + 1]
            switch next {
            case 0x22: out.append(0x22); i += 2 // '"'
            case 0x5C: out.append(0x5C); i += 2 // '\\'
            case 0x2F: out.append(0x2F); i += 2 // '/'
            case 0x62: out.append(0x08); i += 2 // '\b'
            case 0x66: out.append(0x0C); i += 2 // '\f'
            case 0x6E: out.append(0x0A); i += 2 // '\n'
            case 0x72: out.append(0x0D); i += 2 // '\r'
            case 0x74: out.append(0x09); i += 2 // '\t'
            case 0x75: // '\uXXXX'
                if i + 5 < end, let codeUnit = parseHex4(utf8, at: i + 2) {
                    var nextIndex = i + 6
                    var scalarValue = UInt32(codeUnit)
                    // Handle UTF-16 surrogate pairs
                    if (0xD800...0xDBFF).contains(codeUnit),
                       nextIndex + 5 < end,
                       utf8[nextIndex] == 0x5C,
                       utf8[nextIndex + 1] == 0x75,
                       let low = parseHex4(utf8, at: nextIndex + 2),
                       (0xDC00...0xDFFF).contains(low) {
                        scalarValue = 0x10000 + ((UInt32(codeUnit) - 0xD800) << 10) + (UInt32(low) - 0xDC00)
                        nextIndex += 6
                    }
                    if let scalar = UnicodeScalar(scalarValue) {
                        out.append(contentsOf: String(scalar).utf8)
                    }
                    i = nextIndex
                } else {
                    out.append(next)
                    i += 2
                }
            default:
                out.append(next)
                i += 2
            }
        } else {
            out.append(ch)
            i += 1
        }
    }
    return String(decoding: out, as: UTF8.self)
}

@inline(__always)
private func parseHex4(_ utf8: ContiguousArray<UInt8>, at pos: Int) -> UInt16? {
    var result: UInt16 = 0
    for k in 0..<4 {
        let b = utf8[pos + k]
        let digit: UInt16
        if b >= 0x30 && b <= 0x39 { digit = UInt16(b - 0x30) }
        else if b >= 0x41 && b <= 0x46 { digit = UInt16(b - 0x41 + 10) }
        else if b >= 0x61 && b <= 0x66 { digit = UInt16(b - 0x61 + 10) }
        else { return nil }
        result = (result << 4) | digit
    }
    return result
}
