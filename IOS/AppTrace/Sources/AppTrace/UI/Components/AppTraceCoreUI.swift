import SwiftUI


// MARK: - Exact Android AppTracePalette (Light & Dark)

public enum AppTraceTone: Sendable {
    case success, warning, info, error
}

public struct AppTracePalette: Sendable {
    public let isDark: Bool
    public let primary: Color
    public let onPrimary: Color
    public let primaryContainer: Color
    public let background: Color
    public let surface: Color
    public let surfaceContainerLow: Color
    public let surfaceContainer: Color
    public let surfaceContainerHigh: Color
    public let onSurface: Color
    public let onSurfaceVariant: Color
    public let outlineVariant: Color
    public let success: Color
    public let successSoft: Color
    public let warning: Color
    public let warningSoft: Color
    public let info: Color
    public let infoSoft: Color
    public let error: Color
    public let errorSoft: Color
    public let primaryTint: Color

    public var headerBackground: Color { isDark ? surface : primary }
    public var headerForeground: Color { isDark ? onSurface : onPrimary }
    public var headerSubtitleForeground: Color { isDark ? onSurfaceVariant : onPrimary.opacity(0.82) }

    public func toneFg(_ tone: AppTraceTone) -> Color {
        switch tone {
        case .success: return success
        case .warning: return warning
        case .info: return info
        case .error: return error
        }
    }

    public func toneBg(_ tone: AppTraceTone) -> Color {
        switch tone {
        case .success: return successSoft
        case .warning: return warningSoft
        case .info: return infoSoft
        case .error: return errorSoft
        }
    }

    public func statusTone(code: Int?, hasError: Bool) -> AppTraceTone {
        if hasError { return .error }
        guard let code else { return .info }
        switch code {
        case 200...299: return .success
        case 300...399: return .info
        case 400...499: return .warning
        default: return .error
        }
    }

    public func methodColor(_ method: String) -> Color {
        switch method.uppercased() {
        case "GET": return info
        case "POST": return success
        case "PUT", "PATCH": return warning
        case "DELETE": return error
        default: return primary
        }
    }

    public static let light = AppTracePalette(
        isDark: false,
        primary: Color(hex: 0x004CCD),
        onPrimary: Color(hex: 0xFFFFFF),
        primaryContainer: Color(hex: 0x0F62FE),
        background: Color(hex: 0xF7F8FC),
        surface: Color(hex: 0xFFFFFF),
        surfaceContainerLow: Color(hex: 0xF2F3FF),
        surfaceContainer: Color(hex: 0xECEDFA),
        surfaceContainerHigh: Color(hex: 0xE1E1EE),
        onSurface: Color(hex: 0x191B24),
        onSurfaceVariant: Color(hex: 0x424656),
        outlineVariant: Color(hex: 0xC3C6D8),
        success: Color(hex: 0x047857),
        successSoft: Color(hex: 0xECFDF5),
        warning: Color(hex: 0xB45309),
        warningSoft: Color(hex: 0xFFFBEB),
        info: Color(hex: 0x0369A1),
        infoSoft: Color(hex: 0xF0F9FF),
        error: Color(hex: 0xBA1A1A),
        errorSoft: Color(hex: 0xFEF2F2),
        primaryTint: Color(hex: 0xEFF4FF)
    )

    public static let dark = AppTracePalette(
        isDark: true,
        primary: Color(hex: 0xB4C5FF),
        onPrimary: Color(hex: 0x002979),
        primaryContainer: Color(hex: 0x0F62FE),
        background: Color(hex: 0x11131C),
        surface: Color(hex: 0x191B24),
        surfaceContainerLow: Color(hex: 0x1D1F28),
        surfaceContainer: Color(hex: 0x272A33),
        surfaceContainerHigh: Color(hex: 0x32343E),
        onSurface: Color(hex: 0xE1E1EE),
        onSurfaceVariant: Color(hex: 0xC3C6D8),
        outlineVariant: Color(hex: 0x424656),
        success: Color(hex: 0x34D399),
        successSoft: Color(hex: 0x0F2922),
        warning: Color(hex: 0xFBBF24),
        warningSoft: Color(hex: 0x2D220D),
        info: Color(hex: 0x38BDF8),
        infoSoft: Color(hex: 0x0F2433),
        error: Color(hex: 0xFFB4AB),
        errorSoft: Color(hex: 0x2F171A),
        primaryTint: Color(hex: 0x1B2440)
    )

    public static func forScheme(_ scheme: ColorScheme) -> AppTracePalette {
        scheme == .dark ? .dark : .light
    }
}

private struct AppTracePaletteKey: EnvironmentKey {
    static let defaultValue: AppTracePalette = .light
}

public extension EnvironmentValues {
    var appTracePalette: AppTracePalette {
        get { self[AppTracePaletteKey.self] }
        set { self[AppTracePaletteKey.self] = newValue }
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }
}

/// Static light-mode color tokens kept for backwards compatibility.
public enum AppTraceColors {
    public static let primary = AppTracePalette.light.primary
    public static let primarySoft = AppTracePalette.light.primaryTint
    public static let success = AppTracePalette.light.success
    public static let warning = AppTracePalette.light.warning
    public static let error = AppTracePalette.light.error
    public static let info = AppTracePalette.light.info

    #if os(iOS)
    public static let surface = Color(uiColor: .systemBackground)
    public static let surfaceVariant = Color(uiColor: .secondarySystemBackground)
    public static let background = Color(uiColor: .systemGroupedBackground)
    public static let outlineVariant = Color(uiColor: .separator)
    #else
    public static let surface = Color.white
    public static let surfaceVariant = Color.gray.opacity(0.1)
    public static let background = Color.gray.opacity(0.06)
    public static let outlineVariant = Color.gray.opacity(0.3)
    #endif

    public static func statusColor(for code: Int?, hasError: Bool) -> Color {
        if hasError { return error }
        guard let code else { return warning }
        switch code {
        case 200...299: return success
        case 300...399: return info
        case 400...499: return warning
        default: return error
        }
    }

    public static func methodColor(for method: String) -> Color {
        AppTracePalette.light.methodColor(method)
    }
}

public extension AppTraceThemeMode {
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

public enum AppTraceClipboard {
    public static func copy(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

/// Saved cURL command matching Android's `StoredCurlRequest`.
public struct StoredCurlRequest: Identifiable, Codable, Sendable, Equatable {
    public let id: String
    public var command: String
    public var state: String
    public var updatedAtMillis: Int64

    public init(
        id: String = UUID().uuidString,
        command: String,
        state: String = "saved",
        updatedAtMillis: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) {
        self.id = id
        self.command = command
        self.state = state
        self.updatedAtMillis = updatedAtMillis
    }
}

// MARK: - Android-Exact Top Bar & Bottom Nav

/// Solid `#004CCD` (light) / `#191B24` (dark) top app bar matching Android `CommonScaffold`.
public struct AppTraceTopBar<Leading: View, Actions: View>: View {
    public let title: String
    public let subtitle: String?
    public let palette: AppTracePalette
    public var compactTitle: Bool
    public var titleLineLimit: Int
    public let leading: Leading
    public let actions: Actions

    public init(
        title: String,
        subtitle: String? = nil,
        palette: AppTracePalette,
        compactTitle: Bool = false,
        titleLineLimit: Int = 1,
        @ViewBuilder leading: () -> Leading = { EmptyView() },
        @ViewBuilder actions: () -> Actions = { EmptyView() }
    ) {
        self.title = title
        self.subtitle = subtitle
        self.palette = palette
        self.compactTitle = compactTitle
        self.titleLineLimit = titleLineLimit
        self.leading = leading()
        self.actions = actions()
    }

    public var body: some View {
        HStack(spacing: compactTitle ? 8 : 12) {
            leading
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.system(size: compactTitle ? 14 : 18, weight: compactTitle ? .semibold : .bold))
                    .foregroundStyle(palette.headerForeground)
                    .lineLimit(titleLineLimit)
                    .multilineTextAlignment(.leading)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.headerSubtitleForeground)
                        .lineLimit(1)
                }
            }
            Spacer(minLength: 8)
            HStack(spacing: 4) {
                actions
            }
        }
        .padding(.horizontal, compactTitle ? 10 : 16)
        .padding(.top, compactTitle ? AppTraceChromeMetrics.headerTopPadding : (AppTraceChromeMetrics.headerTopPadding + 2))
        .padding(.bottom, compactTitle ? 8 : 10)
        .liquidGlassHeader(palette: palette)
    }
}

/// Inline search field inside the solid top bar matching Android `CommonSearchField`.
public struct AppTraceSearchField: View {
    @Binding public var text: String
    public let placeholder: String
    public let palette: AppTracePalette

    public init(text: Binding<String>, placeholder: String, palette: AppTracePalette) {
        self._text = text
        self.placeholder = placeholder
        self.palette = palette
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(palette.onSurfaceVariant)
            TextField(placeholder, text: $text)
                .font(.system(size: 14))
                .foregroundStyle(palette.onSurface)
                #if os(iOS)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                #endif
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(palette.onSurfaceVariant)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(palette.surface, in: RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(palette.isDark ? palette.outlineVariant : Color.clear, lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
        .liquidGlassHeader(palette: palette, extendsUnderTopSafeArea: false)
    }
}

/// AppTrace white rounded logo badge (`40×40`) matching Android `InspectorHubContent`.
public struct AppTraceLogoBadge: View {
    public let size: CGFloat
    public init(size: CGFloat = 38) { self.size = size }

    public var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(Color.white)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "waveform.path.ecg")
                    .font(.system(size: size * 0.5, weight: .bold))
                    .foregroundStyle(AppTracePalette.light.primary)
            )
    }
}

/// Flat bottom navigation bar with `2pt` top active indicator bar matching Android `MinimalBottomNavBar`.
public struct MinimalBottomNavBarItem: Identifiable {
    public let id: Int
    public let label: String
    public let systemImage: String

    public init(id: Int, label: String, systemImage: String) {
        self.id = id
        self.label = label
        self.systemImage = systemImage
    }
}

/// Native iOS frosted tab bar matching Stitch iOS (`Activity | Mocks | Storage | cURL | Settings`).
public struct MinimalBottomNavBar: View {
    public let items: [MinimalBottomNavBarItem]
    @Binding public var selection: Int
    public let palette: AppTracePalette

    public init(items: [MinimalBottomNavBarItem], selection: Binding<Int>, palette: AppTracePalette) {
        self.items = items
        self._selection = selection
        self.palette = palette
    }

    public var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(palette.outlineVariant.opacity(0.6))
                .frame(height: 0.5)
            HStack(spacing: 0) {
                ForEach(items) { item in
                    let isSelected = selection == item.id
                    Button {
                        selection = item.id
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: item.systemImage)
                                .font(.system(size: 19, weight: isSelected ? .semibold : .regular))
                                .padding(.top, 6)
                            Text(item.label)
                                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                                .lineLimit(1)
                        }
                        .foregroundStyle(isSelected ? palette.primary : palette.onSurfaceVariant)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .background {
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(palette.surface.opacity(0.85))
                    .ignoresSafeArea(edges: .bottom)
            }
        }
    }
}

/// Uppercase underline tab bar sitting INSIDE the solid cobalt/dark header (exact Stitch iOS Detail & Crash tabs).
public struct HeaderUnderlineTabBar: View {
    public let tabs: [String]
    @Binding public var selectedIndex: Int
    public let palette: AppTracePalette
    public var scrollable: Bool

    public init(
        tabs: [String],
        selectedIndex: Binding<Int>,
        palette: AppTracePalette,
        scrollable: Bool = true
    ) {
        self.tabs = tabs
        self._selectedIndex = selectedIndex
        self.palette = palette
        self.scrollable = scrollable
    }

    public var body: some View {
        let activeFg = palette.isDark ? palette.primary : palette.onPrimary
        let inactiveFg = palette.isDark ? palette.onSurfaceVariant : palette.onPrimary.opacity(0.78)
        Group {
            if scrollable {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(Array(tabs.enumerated()), id: \.offset) { idx, title in
                            tabButton(idx: idx, title: title, activeFg: activeFg, inactiveFg: inactiveFg, fillWidth: false)
                        }
                    }
                    .padding(.horizontal, 8)
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(tabs.enumerated()), id: \.offset) { idx, title in
                        tabButton(idx: idx, title: title, activeFg: activeFg, inactiveFg: inactiveFg, fillWidth: true)
                    }
                }
                .padding(.horizontal, 8)
            }
        }
        .liquidGlassHeader(palette: palette, extendsUnderTopSafeArea: false)
    }

    private func tabButton(idx: Int, title: String, activeFg: Color, inactiveFg: Color, fillWidth: Bool) -> some View {
        let isSelected = selectedIndex == idx
        return Button {
            selectedIndex = idx
        } label: {
            VStack(spacing: 8) {
                Text(title.uppercased())
                    .font(.system(size: 12, weight: .semibold))
                    .tracking(0.4)
                    .foregroundStyle(isSelected ? activeFg : inactiveFg)
                    .lineLimit(1)
                    .padding(.horizontal, fillWidth ? 4 : 14)
                Rectangle()
                    .fill(isSelected ? activeFg : .clear)
                    .frame(height: 2)
            }
            .padding(.top, 8)
            .frame(maxWidth: fillWidth ? .infinity : nil)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Underline tab strip matching Android `CommonTabBar`.
public struct CommonUnderlineTabBar: View {
    public let tabs: [String]
    @Binding public var selectedIndex: Int
    public let palette: AppTracePalette
    public var scrollable: Bool

    public init(
        tabs: [String],
        selectedIndex: Binding<Int>,
        palette: AppTracePalette,
        scrollable: Bool = false
    ) {
        self.tabs = tabs
        self._selectedIndex = selectedIndex
        self.palette = palette
        self.scrollable = scrollable
    }

    public var body: some View {
        VStack(spacing: 0) {
            if scrollable {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 0) {
                        ForEach(Array(tabs.enumerated()), id: \.offset) { idx, title in
                            tabButton(idx: idx, title: title, fillWidth: false)
                        }
                    }
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(Array(tabs.enumerated()), id: \.offset) { idx, title in
                        tabButton(idx: idx, title: title, fillWidth: true)
                    }
                }
            }
            Rectangle()
                .fill(palette.outlineVariant.opacity(0.6))
                .frame(height: 1)
        }
        .background(palette.surface)
    }

    private func tabButton(idx: Int, title: String, fillWidth: Bool) -> some View {
        let isSelected = selectedIndex == idx
        return Button {
            selectedIndex = idx
        } label: {
            VStack(spacing: 8) {
                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                    .foregroundStyle(isSelected ? palette.primary : palette.onSurfaceVariant)
                    .lineLimit(1)
                    .padding(.horizontal, fillWidth ? 4 : 14)
                Rectangle()
                    .fill(isSelected ? palette.primary : .clear)
                    .frame(height: 2)
            }
            .padding(.top, 10)
            .frame(maxWidth: fillWidth ? .infinity : nil)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Shared Components

/// Shared primary button component matching Android's `CommonButton`.
public struct CommonButton: View {
    @Environment(\.appTracePalette) private var palette
    public let title: String
    public var systemImage: String?
    public var isLoading: Bool
    public var isDisabled: Bool
    public let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        isLoading: Bool = false,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.isLoading = isLoading
        self.isDisabled = isDisabled
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView().tint(palette.onPrimary)
                } else if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .semibold))
                }
                Text(title).font(.system(size: 14, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(isDisabled ? Color.gray.opacity(0.35) : palette.primary, in: RoundedRectangle(cornerRadius: 8))
            .foregroundStyle(isDisabled ? Color.secondary : palette.onPrimary)
        }
        .buttonStyle(.plain)
        .disabled(isDisabled || isLoading)
    }
}

/// Shared compact pill badge matching Android's `CommonRowBadge`.
public struct CommonRowBadge: View {
    public let text: String
    public let color: Color
    public var backgroundColor: Color?
    public var showIndicatorDot: Bool
    public var indicatorDotColor: Color?

    public init(
        _ text: String,
        color: Color,
        backgroundColor: Color? = nil,
        showIndicatorDot: Bool = false,
        indicatorDotColor: Color? = nil
    ) {
        self.text = text
        self.color = color
        self.backgroundColor = backgroundColor
        self.showIndicatorDot = showIndicatorDot
        self.indicatorDotColor = indicatorDotColor
    }

    public var body: some View {
        HStack(spacing: 4) {
            if showIndicatorDot {
                Circle()
                    .fill(indicatorDotColor ?? color)
                    .frame(width: 5, height: 5)
            }
            Text(text)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .lineLimit(1)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(backgroundColor ?? color.opacity(0.14), in: RoundedRectangle(cornerRadius: 5))
        .overlay(
            RoundedRectangle(cornerRadius: 5)
                .strokeBorder(color.opacity(0.22), lineWidth: 1)
        )
        .foregroundStyle(color)
    }
}

/// Shared empty state matching Android's `CommonEmptyState`.
public struct CommonEmptyStateView: View {
    public let systemImage: String
    public let title: String
    public let subtitle: String
    public var actionTitle: String?
    public var action: (() -> Void)?

    public init(
        systemImage: String,
        title: String,
        subtitle: String = "",
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.subtitle = subtitle
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 36))
                .foregroundStyle(.secondary.opacity(0.7))
            Text(title)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
            if !subtitle.isEmpty {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.bordered)
                    .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(32)
    }
}

/// Chunked monospace text viewer safe for arbitrarily large payloads (no size cap,
/// no single giant `Text` view, no `JSONSerialization` AST allocation).
public struct SmartJsonTextView: View {
    public let raw: String
    public var prettyPrinted: Bool

    @State private var rawVisibleChars: Int = AppTraceConstants.rawBodyInitialVisibleChars
    @Environment(\.appTracePalette) private var palette

    public init(raw: String, prettyPrinted: Bool = true) {
        self.raw = raw
        self.prettyPrinted = prettyPrinted
    }

    private var visibleText: String {
        let utf8Count = raw.utf8.count
        if utf8Count <= rawVisibleChars { return raw }
        let idx = raw.utf8.index(raw.utf8.startIndex, offsetBy: rawVisibleChars, limitedBy: raw.utf8.endIndex) ?? raw.endIndex
        let safeIdx = idx.samePosition(in: raw) ?? raw.endIndex
        return String(raw[..<safeIdx])
    }

    public var body: some View {
        let chunks = splitTextIntoRawChunks(visibleText)
        let hasMore = raw.utf8.count > rawVisibleChars
        ScrollView(.horizontal, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(chunks, id: \.offset) { chunk in
                    Text(chunk.text)
                        .font(AppTraceFonts.monoMd)
                        .foregroundStyle(palette.tokens.onSurface)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .onAppear {
                            if hasMore && chunk.offset == chunks.last?.offset {
                                rawVisibleChars += max(AppTraceConstants.rawBodyChunkChars * AppTraceConstants.rawBodyAutoPaginateStepMultiplier * 2, rawVisibleChars)
                            }
                        }
                }
                if hasMore {
                    Text("Loading next chunk…")
                        .font(AppTraceFonts.label(11, weight: .medium))
                        .foregroundStyle(palette.tokens.onSurfaceVariant)
                        .padding(.top, 6)
                }
            }
        }
    }
}

/// Zero-limit, chunk-streaming interactive JSON Tree / Text / Table viewer matching Android's
/// `CompactJsonTreeParser` + `CompactJsonTreeIndex` + `CommonChunkedRawTextViewer` architecture:
/// - **No size limit**: parses arbitrarily large JSON iteratively on a background task into compact
///   block-allocated UTF-8 index arrays (~22 bytes/node, zero `JSONSerialization` AST, zero recursion).
/// - **Progressive chunk streaming**: emits live snapshots while parsing so rows render and scroll
///   immediately before the full payload finishes indexing.
/// Summary metrics extracted from a `CompactJsonTreeIndex` (mirrors Android `rememberCompactJsonSummary`).
public struct CompactJsonSummary: Sendable, Equatable {
    public let nodeCount: Int
    public let isRootObject: Bool
    public let topLevelCount: Int
    public let byteCount: Int

    public init(index: CompactJsonTreeIndex, byteCount: Int) {
        self.nodeCount = index.nodeCount
        self.isRootObject = index.nodeCount > 0 && index.isObject(at: 0)
        self.topLevelCount = index.nodeCount > 0 ? index.childCount(at: 0) : 0
        self.byteCount = byteCount
    }

    public var label: String {
        let rootKind = isRootObject ? "Object" : "Array"
        return "\(rootKind) • \(topLevelCount) items • \(nodeCount) nodes"
    }
}

/// - **Virtualized lazy rows**: Tree, formatted collapsible Text, and Table modes all render inside
///   `LazyVStack` with automatic chunked pagination (`pageSize = 100`, prefetch `12`) to prevent freezes/crashes.
/// - **O(1) Expand/Collapse All**: toggles `defaultCollapsed` without walking the tree.
/// - **Raw chunk fallback**: non-JSON / malformed bodies stream in `450`-char newline-aligned chunks.
public struct InteractiveJsonCard: View {
    public let raw: String
    public let sizeLabel: String
    public var showModePicker: Bool
    public var showScrollbar: Bool
    public var useMaxHeightCap: Bool
    public var onOpenFullscreen: (() -> Void)?
    public let onCopy: (String) -> Void

    @Environment(\.appTracePalette) private var palette
    @State private var internalMode: JsonViewMode = .tree
    private var externalMode: Binding<JsonViewMode>?

    // Streaming index state (backed directly by CompactJsonTreeIndex — no Foundation AST)
    @State private var treeState = CompactJsonTreeState(isLoading: false, isComplete: false)
    @State private var defaultCollapsed = false
    @State private var collapsedOverrides: [Int: Bool] = [:]
    @State private var visibleNodeIndices: [Int32]? = nil
    @State private var textRows = CompactTextRows()
    @State private var displayedRowLimit: Int = AppTraceConstants.jsonTreePageSize
    @State private var rawVisibleCharCount: Int = AppTraceConstants.rawBodyInitialVisibleChars
    @State private var isExpandedAll = true

    public enum JsonViewMode: String, CaseIterable, Hashable, Sendable {
        case tree = "Tree"
        case text = "Text"
        case table = "Table"
    }

    public init(
        raw: String,
        sizeLabel: String = "",
        showModePicker: Bool = true,
        showScrollbar: Bool = true,
        useMaxHeightCap: Bool = false,
        externalMode: Binding<JsonViewMode>? = nil,
        onOpenFullscreen: (() -> Void)? = nil,
        onCopy: @escaping (String) -> Void = { AppTraceClipboard.copy($0) }
    ) {
        self.raw = raw
        self.sizeLabel = sizeLabel
        self.showModePicker = showModePicker
        self.showScrollbar = showScrollbar
        self.useMaxHeightCap = useMaxHeightCap
        self.externalMode = externalMode
        self.onOpenFullscreen = onOpenFullscreen
        self.onCopy = onCopy
    }

    private var modeBinding: Binding<JsonViewMode> {
        externalMode ?? $internalMode
    }

    private var mode: JsonViewMode {
        externalMode?.wrappedValue ?? internalMode
    }

    private var likelyJson: Bool {
        isLikelyJsonBody(raw)
    }

    private var hasValidJsonIndex: Bool {
        treeState.index != nil && !treeState.isInvalidJson
    }

    private var bodyTypeLabel: String {
        if treeState.isLoading {
            let pct = Int((treeState.progress * 100).rounded())
            if sizeLabel.isEmpty { return "Parsing JSON • \(pct)%" }
            return "Body • \(sizeLabel) Parsing \(pct)%"
        }
        let suffix = (likelyJson && !treeState.isInvalidJson) ? "JSON" : "TEXT"
        if sizeLabel.isEmpty { return "Body • \(suffix)" }
        return "Body • \(sizeLabel) \(suffix)"
    }

    private var taskKey: String {
        "\(raw.utf8.count):\(raw.prefix(24)):\(raw.suffix(24))"
    }

    private var rebuildKey: String {
        "\(treeState.index?.nodeCount ?? 0):\(treeState.isComplete):\(defaultCollapsed):\(collapsedOverrides.count):\(mode.rawValue)"
    }

    public var body: some View {
        let tokens = palette.tokens
        VStack(alignment: .leading, spacing: 8) {
            if showModePicker {
                HStack(spacing: 8) {
                    Text(bodyTypeLabel)
                        .font(AppTraceFonts.label(12, weight: .semibold).monospacedDigit())
                        .foregroundStyle(tokens.onSurfaceVariant)
                    Spacer()
                    if likelyJson && !treeState.isInvalidJson {
                        AppTraceSegmentedPillTabs(
                            options: JsonViewMode.allCases.map { ($0, $0.rawValue) },
                            selection: modeBinding,
                            onHeader: false,
                            compact: true
                        )
                    }
                }
            }

            if treeState.isLoading {
                ProgressView(value: treeState.progress)
                    .tint(tokens.primary)
            }

            ZStack(alignment: .topTrailing) {
                Group {
                    if let index = treeState.index, !treeState.isInvalidJson {
                        VStack(alignment: .leading, spacing: 6) {
                            if useMaxHeightCap {
                                ScrollView {
                                    jsonModeContent(index: index)
                                }
                                .frame(maxHeight: 520)
                                .scrollIndicators(showScrollbar ? .visible : .hidden)
                            } else {
                                jsonModeContent(index: index)
                            }
                            if treeState.isComplete {
                                Text(CompactJsonSummary(index: index, byteCount: raw.utf8.count).label)
                                    .font(AppTraceFonts.mono(size: 10))
                                    .foregroundStyle(tokens.onSurfaceVariant.opacity(0.8))
                                    .padding(.top, 2)
                            }
                        }
                    } else if treeState.isLoading && likelyJson {
                        VStack(alignment: .leading, spacing: 8) {
                            streamingFooter(message: "Indexing JSON chunks… \(Int((treeState.progress * 100).rounded()))%")
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.trailing, 72)
                    } else {
                        chunkedRawView()
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)

                // Icon-only Expand/Collapse + optional Fullscreen + Copy buttons in top-right
                HStack(spacing: 4) {
                    if hasValidJsonIndex {
                        jsonIconButton(
                            systemName: isExpandedAll ? AppTraceSymbols.collapseAll : AppTraceSymbols.expandAll,
                            accessibilityLabel: isExpandedAll ? "Collapse all" : "Expand all"
                        ) {
                            toggleAll()
                        }
                    }
                    if let onOpenFullscreen, likelyJson && !treeState.isInvalidJson {
                        jsonIconButton(
                            systemName: "arrow.up.right.square",
                            accessibilityLabel: "Open full JSON viewer"
                        ) {
                            onOpenFullscreen()
                        }
                    }
                    jsonIconButton(
                        systemName: AppTraceSymbols.copy,
                        accessibilityLabel: "Copy body"
                    ) {
                        onCopy(raw)
                    }
                }
                .padding(8)
            }
        }
        .task(id: taskKey) {
            await startStreamingParse()
        }
        .task(id: rebuildKey) {
            await rebuildDerivedRows()
        }
    }

    @ViewBuilder
    private func jsonModeContent(index: CompactJsonTreeIndex) -> some View {
        switch mode {
        case .tree:
            compactTreeView(index: index)
        case .text:
            compactTextView(index: index)
        case .table:
            compactTableView(index: index)
        }
    }

    // MARK: - Background Chunk-Streaming Parse

    private func startStreamingParse() async {
        collapsedOverrides = [:]
        defaultCollapsed = false
        isExpandedAll = true
        displayedRowLimit = AppTraceConstants.jsonTreePageSize
        rawVisibleCharCount = AppTraceConstants.rawBodyInitialVisibleChars
        visibleNodeIndices = nil
        textRows = CompactTextRows()

        guard isLikelyJsonBody(raw) else {
            treeState = CompactJsonTreeState(
                isLoading: false,
                isComplete: true,
                isInvalidJson: true,
                bytesProcessed: raw.utf8.count,
                totalBytes: raw.utf8.count,
                index: nil
            )
            return
        }

        let cacheKey = CompactJsonCache.cacheKey(for: raw)
        if let cached = CompactJsonCache.shared.get(key: cacheKey) {
            treeState = CompactJsonTreeState(
                isLoading: false,
                isComplete: true,
                isInvalidJson: false,
                bytesProcessed: cached.utf8.count,
                totalBytes: cached.utf8.count,
                index: cached
            )
            return
        }

        let source = raw
        let totalBytes = source.utf8.count
        treeState = CompactJsonTreeState(
            isLoading: true,
            isComplete: false,
            isInvalidJson: false,
            bytesProcessed: 0,
            totalBytes: totalBytes,
            index: nil
        )

        // Adaptive progress step so both mid-size (256 KB–2 MB) and massive (10 MB+) payloads
        // stream live rows smoothly without blocking the main thread.
        let adaptiveStep = min(
            AppTraceConstants.compactJsonChunkProgressBytes,
            max(131_072, totalBytes / 6)
        )

        let result = await Task.detached(priority: .userInitiated) {
            await CompactJsonTreeParser.parseStreaming(
                raw: source,
                maxDepth: AppTraceConstants.maxJsonTreeDepth,
                progressStepBytes: adaptiveStep
            ) { progressState in
                await MainActor.run {
                    if !Task.isCancelled {
                        treeState = progressState
                    }
                }
            }
        }.value

        guard !Task.isCancelled else { return }
        if let finalIndex = result.index, !result.isInvalidJson {
            CompactJsonCache.shared.set(finalIndex, for: cacheKey)
        }
        treeState = result
    }

    private func rebuildDerivedRows() async {
        guard let index = treeState.index, !treeState.isInvalidJson else {
            visibleNodeIndices = nil
            textRows = CompactTextRows()
            return
        }
        let dCollapsed = defaultCollapsed
        let overrides = collapsedOverrides
        let currentMode = mode

        if currentMode == .text {
            let built = await Task.detached(priority: .userInitiated) {
                index.buildTextRows(defaultCollapsed: dCollapsed, overrides: overrides)
            }.value
            guard !Task.isCancelled else { return }
            textRows = built
        } else {
            if !dCollapsed && overrides.isEmpty {
                visibleNodeIndices = nil
            } else {
                let built = await Task.detached(priority: .userInitiated) {
                    index.buildVisibleNodeIndices(defaultCollapsed: dCollapsed, overrides: overrides)
                }.value
                guard !Task.isCancelled else { return }
                visibleNodeIndices = built
            }
        }
        isExpandedAll = index.areAllContainersExpanded(defaultCollapsed: dCollapsed, overrides: overrides)
    }

    private func toggleAll() {
        if isExpandedAll {
            // Keep root container open so top-level keys remain visible when collapsing all.
            defaultCollapsed = true
            collapsedOverrides = [0: false]
            isExpandedAll = false
        } else {
            defaultCollapsed = false
            collapsedOverrides = [:]
            isExpandedAll = true
        }
        displayedRowLimit = AppTraceConstants.jsonTreePageSize
    }

    private func toggleNode(_ nodeIndex: Int) {
        let current = collapsedOverrides[nodeIndex] ?? defaultCollapsed
        collapsedOverrides[nodeIndex] = !current
    }

    private func nodeIndexForVisibleRow(_ row: Int) -> Int {
        if let visibleNodeIndices { return Int(visibleNodeIndices[row]) }
        return row
    }

    private func prefetchIfNeeded(row: Int, shownCount: Int, totalCount: Int) {
        if shownCount < totalCount && row >= shownCount - AppTraceConstants.jsonTreeScrollPrefetchItems {
            displayedRowLimit = min(totalCount, displayedRowLimit + AppTraceConstants.jsonTreePageSize * 2)
        }
    }

    // MARK: - Virtualized Tree View

    private func compactTreeView(index: CompactJsonTreeIndex) -> some View {
        let totalRows = visibleNodeIndices?.count ?? index.nodeCount
        let shownRows = min(totalRows, displayedRowLimit)
        return ScrollView(.horizontal, showsIndicators: false) {
            LazyVStack(alignment: .leading, spacing: 3) {
                ForEach(0..<shownRows, id: \.self) { row in
                    let nodeIdx = nodeIndexForVisibleRow(row)
                    compactTreeRow(index: index, nodeIdx: nodeIdx, isFirst: row == 0)
                        .onAppear {
                            prefetchIfNeeded(row: row, shownCount: shownRows, totalCount: totalRows)
                        }
                }
                if treeState.isLoading || shownRows < totalRows {
                    streamingFooter(
                        message: treeState.isLoading
                            ? "Loading next chunk… \(Int((treeState.progress * 100).rounded()))%"
                            : "Loading rows (\(shownRows) / \(totalRows))…"
                    )
                    .onAppear {
                        if shownRows < totalRows {
                            displayedRowLimit = min(totalRows, displayedRowLimit + AppTraceConstants.jsonTreePageSize * 2)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.trailing, 4)
        }
    }

    private func compactTreeRow(index: CompactJsonTreeIndex, nodeIdx: Int, isFirst: Bool) -> some View {
        let tokens = palette.tokens
        let depth = index.depth(at: nodeIdx)
        let indent = CGFloat(min(depth, 16)) * 12
        let isContainer = index.isContainer(at: nodeIdx)
        let keyLabel = formattedKeyLabel(index: index, nodeIdx: nodeIdx)
        let trailingPad: CGFloat = isFirst ? 76 : 0

        return HStack(spacing: 4) {
            if isContainer {
                let isCollapsed = collapsedOverrides[nodeIdx] ?? defaultCollapsed
                let count = index.childCount(at: nodeIdx)
                let summary = index.isObject(at: nodeIdx)
                    ? "{ \(count) \(count == 1 ? "key" : "keys") }"
                    : "[\(count) \(count == 1 ? "item" : "items")]"
                Button {
                    toggleNode(nodeIdx)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(tokens.onSurfaceVariant)
                            .frame(width: 10)
                        if let keyLabel {
                            let isIdx = keyLabel.hasPrefix("[")
                            (Text(keyLabel)
                                .foregroundColor(isIdx ? tokens.onSurfaceVariant : tokens.success)
                            + Text(": ")
                                .foregroundColor(tokens.onSurface)
                            + Text(summary)
                                .foregroundColor(tokens.onSurfaceVariant))
                        } else {
                            Text(summary)
                                .foregroundStyle(tokens.onSurfaceVariant)
                        }
                        Spacer(minLength: 0)
                    }
                    .font(AppTraceFonts.mono(size: 12, weight: .medium))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                let valText = index.formattedScalarValue(at: nodeIdx)
                let valColor = scalarValueColor(type: index.nodeType(at: nodeIdx), tokens: tokens)
                Group {
                    if let keyLabel {
                        let isIdx = keyLabel.hasPrefix("[")
                        (Text(keyLabel)
                            .foregroundColor(isIdx ? tokens.onSurfaceVariant : tokens.success)
                        + Text(": ")
                            .foregroundColor(tokens.onSurface)
                        + Text(valText)
                            .foregroundColor(valColor))
                    } else {
                        Text(valText)
                            .foregroundStyle(valColor)
                    }
                }
                .font(AppTraceFonts.mono(size: 12, weight: .medium))
                .textSelection(.enabled)
                .padding(.leading, 14)
            }
        }
        .padding(.leading, indent)
        .padding(.trailing, trailingPad)
        .overlay(alignment: .leading) {
            if depth > 0 {
                HStack(spacing: 11) {
                    ForEach(0..<min(depth, 16), id: \.self) { _ in
                        Rectangle()
                            .fill(tokens.outlineVariant.opacity(0.65))
                            .frame(width: 1)
                    }
                }
                .padding(.leading, 4)
            }
        }
    }

    // MARK: - Virtualized Collapsible Formatted Text View (No Giant Pretty-Printed String)

    private func compactTextView(index: CompactJsonTreeIndex) -> some View {
        let totalRows = textRows.count
        let shownRows = min(totalRows, displayedRowLimit)
        return ScrollView(.horizontal, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 2) {
                ForEach(0..<shownRows, id: \.self) { row in
                    compactTextRow(index: index, row: row)
                        .onAppear {
                            prefetchIfNeeded(row: row, shownCount: shownRows, totalCount: totalRows)
                        }
                }
                if treeState.isLoading || shownRows < totalRows {
                    streamingFooter(
                        message: treeState.isLoading
                            ? "Loading next chunk… \(Int((treeState.progress * 100).rounded()))%"
                            : "Loading lines (\(shownRows) / \(totalRows))…"
                    )
                    .onAppear {
                        if shownRows < totalRows {
                            displayedRowLimit = min(totalRows, displayedRowLimit + AppTraceConstants.jsonTreePageSize * 2)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func compactTextRow(index: CompactJsonTreeIndex, row: Int) -> some View {
        let tokens = palette.tokens
        let kind = textRows.kind(at: row)
        let nodeIdx = textRows.nodeIndex(at: row)
        let depth = textRows.depth(at: row)
        let indent = CGFloat(min(depth, 16)) * 14
        let trailingPad: CGFloat = (row == 0) ? 76 : 0

        switch kind {
        case .closeObject, .closeObjectWithComma, .closeArray, .closeArrayWithComma:
            let bracket: String
            switch kind {
            case .closeObject: bracket = "}"
            case .closeObjectWithComma: bracket = "},"
            case .closeArray: bracket = "]"
            default: bracket = "],"
            }
            return AnyView(
                Text(bracket)
                    .font(AppTraceFonts.mono(size: 12, weight: .regular))
                    .foregroundStyle(tokens.onSurface)
                    .padding(.leading, indent)
            )
        case .node, .nodeWithComma:
            let comma = (kind == .nodeWithComma) ? "," : ""
            let key = index.keyName(at: nodeIdx)
            let isContainer = index.isContainer(at: nodeIdx)
            if isContainer {
                let isObj = index.isObject(at: nodeIdx)
                let count = index.childCount(at: nodeIdx)
                let isCollapsed = collapsedOverrides[nodeIdx] ?? defaultCollapsed
                let openChar = isObj ? "{" : "["
                let closeChar = isObj ? "}" : "]"
                let textBody: Text
                if count == 0 {
                    textBody = Text("\(openChar)\(closeChar)\(comma)").foregroundColor(tokens.onSurfaceVariant)
                } else if isCollapsed {
                    let preview = index.firstPrimitivePreview(containerIndex: nodeIdx)
                    let inner = preview.map { " \($0), … " } ?? " … \(count) "
                    textBody = Text("\(openChar)\(inner)\(closeChar)\(comma)").foregroundColor(tokens.onSurfaceVariant)
                } else {
                    textBody = Text(openChar).foregroundColor(tokens.onSurface)
                }
                let line = key.map {
                    Text("\"\($0)\"").foregroundColor(tokens.success)
                    + Text(": ").foregroundColor(tokens.onSurface)
                    + textBody
                } ?? textBody
                return AnyView(
                    Button {
                        if count > 0 { toggleNode(nodeIdx) }
                    } label: {
                        line
                            .font(AppTraceFonts.mono(size: 12, weight: .regular))
                            .padding(.leading, indent)
                            .padding(.trailing, trailingPad)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                )
            } else {
                let valText = index.formattedScalarValue(at: nodeIdx) + comma
                let valColor = scalarValueColor(type: index.nodeType(at: nodeIdx), tokens: tokens)
                let line = key.map {
                    Text("\"\($0)\"").foregroundColor(tokens.success)
                    + Text(": ").foregroundColor(tokens.onSurface)
                    + Text(valText).foregroundColor(valColor)
                } ?? Text(valText).foregroundColor(valColor)
                return AnyView(
                    line
                        .font(AppTraceFonts.mono(size: 12, weight: .regular))
                        .textSelection(.enabled)
                        .padding(.leading, indent)
                        .padding(.trailing, trailingPad)
                )
            }
        }
    }

    // MARK: - Virtualized Table View

    private func compactTableView(index: CompactJsonTreeIndex) -> some View {
        let tokens = palette.tokens
        let totalRows = visibleNodeIndices?.count ?? index.nodeCount
        let shownRows = min(totalRows, displayedRowLimit)
        let rootCount = index.nodeCount > 0 ? index.childCount(at: 0) : 0

        return VStack(alignment: .leading, spacing: 6) {
            Text("\(rootCount) root entries • \(index.nodeCount) nodes")
                .font(AppTraceFonts.label(11, weight: .semibold).monospacedDigit())
                .foregroundStyle(tokens.onSurfaceVariant)
                .padding(.trailing, 72)

            HStack(spacing: 8) {
                Text("KEY").frame(maxWidth: .infinity, alignment: .leading)
                Text("TYPE").frame(width: 42, alignment: .center)
                Text("VALUE").frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(AppTraceFonts.label(10, weight: .semibold))
            .tracking(0.4)
            .foregroundStyle(tokens.onSurfaceVariant)
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(tokens.surfaceContainerLow.opacity(0.8), in: RoundedRectangle(cornerRadius: 5, style: .continuous))

            LazyVStack(spacing: 0) {
                ForEach(0..<shownRows, id: \.self) { row in
                    let nodeIdx = nodeIndexForVisibleRow(row)
                    compactTableRow(index: index, nodeIdx: nodeIdx)
                        .onAppear {
                            prefetchIfNeeded(row: row, shownCount: shownRows, totalCount: totalRows)
                        }
                }
                if treeState.isLoading || shownRows < totalRows {
                    streamingFooter(
                        message: treeState.isLoading
                            ? "Loading next chunk… \(Int((treeState.progress * 100).rounded()))%"
                            : "Loading rows (\(shownRows) / \(totalRows))…"
                    )
                    .padding(.vertical, 6)
                    .onAppear {
                        if shownRows < totalRows {
                            displayedRowLimit = min(totalRows, displayedRowLimit + AppTraceConstants.jsonTreePageSize * 2)
                        }
                    }
                }
            }
        }
    }

    private func compactTableRow(index: CompactJsonTreeIndex, nodeIdx: Int) -> some View {
        let tokens = palette.tokens
        let isContainer = index.isContainer(at: nodeIdx)
        let isCollapsed = collapsedOverrides[nodeIdx] ?? defaultCollapsed
        let depth = index.depth(at: nodeIdx)
        let keyText = formattedKeyLabel(index: index, nodeIdx: nodeIdx) ?? "$"
        let typeLabel = index.typeBadge(at: nodeIdx)
        let typeColor = tableTypeColor(typeLabel, tokens: tokens)
        let valueText = index.formattedScalarValue(at: nodeIdx)

        return VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 8) {
                Group {
                    if isContainer {
                        Button {
                            toggleNode(nodeIdx)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(tokens.onSurfaceVariant)
                                Text(keyText)
                                    .font(AppTraceFonts.mono(size: 11, weight: .semibold))
                                    .foregroundStyle(tokens.success)
                                    .lineLimit(1)
                            }
                            .padding(.leading, CGFloat(min(depth, 6)) * 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    } else {
                        Text(keyText)
                            .font(AppTraceFonts.mono(size: 11, weight: .medium))
                            .foregroundStyle(tokens.success)
                            .lineLimit(2)
                            .padding(.leading, CGFloat(min(depth, 6)) * 6)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                Text(typeLabel)
                    .font(AppTraceFonts.mono(size: 10, weight: .semibold))
                    .foregroundStyle(typeColor)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .frame(width: 42)
                    .background(typeColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 4, style: .continuous))

                Text(valueText)
                    .font(AppTraceFonts.mono(size: 11, weight: .regular))
                    .foregroundStyle(isContainer ? tokens.onSurfaceVariant : tokens.primary)
                    .textSelection(.enabled)
                    .lineLimit(isContainer ? 1 : 3)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 6)
            Rectangle().fill(tokens.outlineVariant.opacity(0.35)).frame(height: 0.5)
        }
    }

    // MARK: - Chunked Raw Text Fallback (Non-JSON / Invalid JSON)

    private func chunkedRawView() -> some View {
        let totalBytes = raw.utf8.count
        let shownBytes = min(rawVisibleCharCount, totalBytes)
        let prefixText: String = {
            if shownBytes >= totalBytes { return raw }
            let endIdx = raw.utf8.index(raw.utf8.startIndex, offsetBy: shownBytes, limitedBy: raw.utf8.endIndex) ?? raw.endIndex
            let safeIdx = endIdx.samePosition(in: raw) ?? raw.endIndex
            return String(raw[..<safeIdx])
        }()
        let chunks = splitTextIntoRawChunks(prefixText)
        let hasMore = shownBytes < totalBytes

        return ScrollView(.horizontal, showsIndicators: true) {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(chunks, id: \.offset) { chunk in
                    Text(chunk.text)
                        .font(AppTraceFonts.monoMd)
                        .foregroundStyle(palette.tokens.onSurface)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.trailing, chunk.offset == 0 ? 72 : 0)
                        .onAppear {
                            if hasMore && chunk.offset == chunks.last?.offset {
                                let step = min(200_000, max(AppTraceConstants.rawBodyChunkChars * 8, rawVisibleCharCount))
                                rawVisibleCharCount = min(totalBytes, rawVisibleCharCount + step)
                            }
                        }
                }
                if hasMore {
                    streamingFooter(message: "Loading next chunk (\(shownBytes) / \(totalBytes) bytes)…")
                        .onAppear {
                            let step = min(200_000, max(AppTraceConstants.rawBodyChunkChars * 8, rawVisibleCharCount))
                            rawVisibleCharCount = min(totalBytes, rawVisibleCharCount + step)
                        }
                }
            }
        }
    }

    // MARK: - Shared UI Helpers

    private func streamingFooter(message: String) -> some View {
        let tokens = palette.tokens
        return HStack(spacing: 6) {
            ProgressView()
                .controlSize(.mini)
                .tint(tokens.primary)
            Text(message)
                .font(AppTraceFonts.label(11, weight: .medium).monospacedDigit())
                .foregroundStyle(tokens.onSurfaceVariant)
        }
        .padding(.vertical, 6)
    }

    private func formattedKeyLabel(index: CompactJsonTreeIndex, nodeIdx: Int) -> String? {
        if let key = index.keyName(at: nodeIdx) { return "\"\(key)\"" }
        if let arrIdx = index.arrayIndex(at: nodeIdx) { return "[\(arrIdx)]" }
        return nil
    }

    private func scalarValueColor(type: CompactJsonNodeType, tokens: AppTraceThemeTokens) -> Color {
        switch type {
        case .string: return tokens.primary
        case .number: return tokens.info
        case .boolean: return tokens.warning
        case .null: return tokens.onSurfaceVariant
        case .maxDepth: return tokens.error
        case .object, .array: return tokens.onSurfaceVariant
        }
    }

    private func tableTypeColor(_ label: String, tokens: AppTraceThemeTokens) -> Color {
        switch label {
        case "Str": return tokens.primary
        case "Num": return tokens.info
        case "Bool": return tokens.warning
        case "Obj": return tokens.secondary
        case "Arr": return tokens.success
        default: return tokens.onSurfaceVariant
        }
    }

    private func jsonIconButton(systemName: String, accessibilityLabel: String, action: @escaping () -> Void) -> some View {
        let tokens = palette.tokens
        return Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tokens.primary)
                .frame(width: 28, height: 28)
                .background(tokens.surfaceContainer.opacity(0.92), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(tokens.outlineVariant.opacity(0.75), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

/// Standalone full-screen JSON Viewer matching Stitch (`208` Tree, `209` Text, `210` Table):
/// Top bar contains ONLY the back chevron and the `"Tree | Text | Table"` segmented picker;
/// JSON card contains icon-only Expand/Collapse + Copy buttons in the top-right.
public struct JsonViewerScreen: View {
    public let raw: String
    public let sizeLabel: String
    public var onCopy: ((String) -> Void)?

    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var mode: InteractiveJsonCard.JsonViewMode

    public init(
        raw: String,
        sizeLabel: String = "",
        initialMode: InteractiveJsonCard.JsonViewMode = .tree,
        onCopy: ((String) -> Void)? = nil
    ) {
        self.raw = raw
        self.sizeLabel = sizeLabel
        self._mode = State(initialValue: initialMode)
        self.onCopy = onCopy
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button { dismiss() } label: {
                    Image(systemName: AppTraceSymbols.back)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(palette.headerForeground)
                        .frame(width: 30, height: 32)
                }
                .buttonStyle(.plain)

                Spacer(minLength: 4)

                AppTraceSegmentedPillTabs(
                    options: InteractiveJsonCard.JsonViewMode.allCases.map { ($0, $0.rawValue) },
                    selection: $mode,
                    onHeader: true,
                    compact: false
                )

                Spacer(minLength: 34)
            }
            .padding(.horizontal, 10)
            .padding(.top, AppTraceChromeMetrics.headerTopPadding)
            .padding(.bottom, 10)
            .liquidGlassHeader(palette: palette)

            ScrollView {
                InteractiveJsonCard(
                    raw: raw,
                    sizeLabel: sizeLabel,
                    showModePicker: false,
                    externalMode: $mode,
                    onCopy: { text in
                        if let onCopy {
                            onCopy(text)
                        } else {
                            AppTraceClipboard.copy(text)
                        }
                    }
                )
                .padding(AppTraceChromeMetrics.gutterLg)
            }
        }
        .liquidGlassShell()
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }
}

/// Shared key-value row with text selection.
public struct CommonKeyValueRow: View {
    public let key: String
    public let value: String
    public init(_ key: String, _ value: String) { self.key = key; self.value = value }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(key).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.system(size: 13, design: .monospaced)).textSelection(.enabled)
        }
    }
}

/// Shared flat summary bar matching Android's `CommonSummaryBar`.
public struct CommonSummaryBar<Trailing: View>: View {
    @Environment(\.appTracePalette) private var palette
    public let text: String
    public let trailing: Trailing

    public init(_ text: String, @ViewBuilder trailing: () -> Trailing) {
        self.text = text
        self.trailing = trailing()
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(text)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.onSurfaceVariant)
                    .textCase(.uppercase)
                Spacer()
                trailing
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.65 : 0.72))
            Rectangle()
                .fill(palette.outlineVariant.opacity(0.6))
                .frame(height: 1)
        }
    }
}

public extension CommonSummaryBar where Trailing == EmptyView {
    init(_ text: String) {
        self.init(text) { EmptyView() }
    }
}

// MARK: - Unified Expandable Group Card (Android CommonFeedStyleGroupCard + Stitch Liquid Glass)

/// Reusable expandable Liquid Glass group card used across Activity Feed, Mocks, and Saved cURLs.
public struct AppTraceGroupCard<Content: View>: View {
    @Environment(\.appTracePalette) private var palette
    public let title: String
    public let subtitle: String?
    public let countLabel: String
    public let secondaryLabel: String?
    public let statsLabel: String?
    public let accentColor: Color?
    public let showIndicatorDot: Bool
    public let isExpanded: Bool
    public let onToggleExpanded: () -> Void
    public let content: Content

    public init(
        title: String,
        subtitle: String? = nil,
        countLabel: String,
        secondaryLabel: String? = nil,
        statsLabel: String? = nil,
        accentColor: Color? = nil,
        showIndicatorDot: Bool = false,
        isExpanded: Bool,
        onToggleExpanded: @escaping () -> Void,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.countLabel = countLabel
        self.secondaryLabel = secondaryLabel
        self.statsLabel = statsLabel
        self.accentColor = accentColor
        self.showIndicatorDot = showIndicatorDot
        self.isExpanded = isExpanded
        self.onToggleExpanded = onToggleExpanded
        self.content = content()
    }

    public var body: some View {
        let resolvedAccent = accentColor ?? palette.primary
        let pillBg = resolvedAccent.opacity(palette.isDark ? 0.22 : 0.12)
        let borderColor = palette.outlineVariant.opacity(0.55)

        VStack(spacing: 0) {
            Button(action: onToggleExpanded) {
                HStack(spacing: 0) {
                    Rectangle()
                        .fill(resolvedAccent)
                        .frame(width: 3)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .center, spacing: 8) {
                            Text(title)
                                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                                .foregroundStyle(palette.onSurface)
                                .lineLimit(2)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(palette.onSurfaceVariant)
                        }

                        if let subtitle, !subtitle.isEmpty {
                            Text(subtitle)
                                .font(.system(size: 11))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .lineLimit(1)
                        }

                        HStack(spacing: 6) {
                            HStack(spacing: 4) {
                                if showIndicatorDot {
                                    Circle()
                                        .fill(resolvedAccent)
                                        .frame(width: 6, height: 6)
                                }
                                Text(countLabel)
                                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                                    .foregroundStyle(resolvedAccent)
                                    .lineLimit(1)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(pillBg, in: RoundedRectangle(cornerRadius: 4))

                            if let secondaryLabel, !secondaryLabel.isEmpty {
                                Text(secondaryLabel)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(resolvedAccent)
                                    .lineLimit(1)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        palette.surface.opacity(palette.isDark ? 0.50 : 0.72),
                                        in: RoundedRectangle(cornerRadius: 4)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 4)
                                            .strokeBorder(borderColor, lineWidth: 0.75)
                                    )
                            }
                        }

                        if let statsLabel, !statsLabel.isEmpty {
                            Text(statsLabel)
                                .font(.system(size: 10, weight: .medium).monospacedDigit())
                                .foregroundStyle(palette.onSurfaceVariant)
                                .lineLimit(1)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    palette.surface.opacity(palette.isDark ? 0.50 : 0.72),
                                    in: RoundedRectangle(cornerRadius: 4)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 4)
                                        .strokeBorder(borderColor, lineWidth: 0.75)
                                )
                        }
                    }
                    .padding(.leading, 13)
                    .padding(.trailing, 16)
                    .padding(.vertical, 10)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.52 : 0.62))

            if isExpanded {
                Rectangle().fill(borderColor).frame(height: 0.5)
                content
            }

            Rectangle().fill(borderColor).frame(height: 0.5)
        }
    }
}

// MARK: - Store

/// Shared observable MVI store contract consumed by all feature modules.
@MainActor
public final class InspectorStore: ObservableObject {
    @Published public var logs: [NetworkLog] = []
    @Published public var events: [TraceEvent] = []
    @Published public var mockRules: [MockRule] = []
    @Published public var dbTables: [DbTable] = []
    @Published public var appLogs: [AppLogEntry] = []
    @Published public var lifecycleRecords: [LifecycleScreenRecord] = []
    @Published public var backgroundJobs: [BackgroundJobRecord] = []
    @Published public var leaks: [LeakRecord] = []
    @Published public var featureFlags: [String: String] = [:]
    @Published public var savedCurls: [StoredCurlRequest] = []
    @Published public var seenItemIds: Set<String> = []
    @Published public var settings: AppTraceSettings = AppTraceSettings()
    @Published public var isPaused: Bool = false
    @Published public var isInspectorPresented: Bool = false
    @Published public var isBubbleVisible: Bool = false

    public var config: AppTraceConfig = AppTraceConfig()
    public var onRefreshDb: (() -> Void)?
    public var onSaveDbTable: ((DbTable) -> Void)?
    public var onClearAll: (() -> Void)?
    public var onPrune: (() -> Void)?
    public var onSaveMock: ((MockRule) -> Void)?
    public var onToggleMock: ((String) -> Void)?
    public var onRemoveMock: ((String) -> Void)?
    public var onExportBackup: (() -> String?)?
    public var onRestoreBackup: ((String) -> Int?)?
    public var onClearBackup: (() -> Void)?
    public var onSettingsChanged: ((AppTraceSettings) -> Void)?

    public var backupFileName: String {
        AppTraceBackupCodec.backupFileName(packageName: Bundle.main.bundleIdentifier ?? "app")
    }

    public init() {}

    public var apiCount: Int { logs.count }
    public var eventCount: Int { events.filter { $0.type == .event }.count }
    public var crashCount: Int { events.filter { $0.type == .crash }.count }
    public var anrCount: Int { events.filter { $0.type == .anr }.count }
    public var issueCount: Int { crashCount + anrCount }

    /// Live redaction helper: toggling `settings.redactSensitiveHeaders` updates ALL requests immediately.
    public func displayLog(for log: NetworkLog) -> NetworkLog {
        log.redacted(enabled: settings.redactSensitiveHeaders, keysToRedact: config.redactedHeaders)
    }

    public func markSeen(id: String) {
        seenItemIds.insert(id)
    }

    public func markAllSeen() {
        for log in logs { seenItemIds.insert(log.id) }
        for event in events { seenItemIds.insert(event.id) }
    }

    public func saveCurl(command: String, state: String = "saved") {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if let idx = savedCurls.firstIndex(where: { $0.command.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed }) {
            savedCurls[idx].state = state
            savedCurls[idx].updatedAtMillis = Int64(Date().timeIntervalSince1970 * 1000)
        } else {
            savedCurls.insert(StoredCurlRequest(command: trimmed, state: state), at: 0)
        }
    }

    public func removeCurl(command: String) {
        let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
        savedCurls.removeAll { $0.command.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed }
    }

    public func syncSettings(_ transform: (inout AppTraceSettings) -> Void) {
        var next = settings
        transform(&next)
        settings = next
        onSettingsChanged?(next)
    }
}
