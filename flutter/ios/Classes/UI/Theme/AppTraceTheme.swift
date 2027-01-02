import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Cobalt & Slate Brand & Design System Tokens

/// Canonical color tokens extracted from Stitch:
/// - "AppTrace — Brand & Design System" (`brand_design_system.md`)
/// - iOS Liquid Glass CSS spec (`ios-glass-shell`, `ios-glass-header`, `ios-glass-card`)
/// Complements `AppTracePalette` in `AppTraceCoreUI.swift` without duplicating it.
public struct AppTraceThemeTokens: Sendable {
    public let isDark: Bool

    // Brand & Accent
    public let brandCobalt: Color
    public let primary: Color
    public let onPrimary: Color
    public let primaryContainer: Color
    public let onPrimaryContainer: Color
    public let primarySoft: Color

    public let secondary: Color
    public let onSecondary: Color
    public let secondaryContainer: Color
    public let onSecondaryContainer: Color

    public let tertiary: Color
    public let onTertiary: Color

    // Surfaces & Neutrals
    public let background: Color
    public let onBackground: Color
    public let surface: Color
    public let surfaceElevated: Color
    public let surfaceShellEnd: Color
    public let surfaceContainerLow: Color
    public let surfaceContainer: Color
    public let surfaceContainerHigh: Color
    public let onSurface: Color
    public let onSurfaceVariant: Color
    public let outline: Color
    public let outlineVariant: Color

    // Semantic Status
    public let success: Color
    public let onSuccess: Color
    public let successSoft: Color

    public let warning: Color
    public let onWarning: Color
    public let warningSoft: Color

    public let info: Color
    public let onInfo: Color
    public let infoSoft: Color

    public let error: Color
    public let onError: Color
    public let errorSoft: Color
    public let errorContainer: Color
    public let onErrorContainer: Color

    // Liquid Glass Tint Tokens
    public let headerGlassTint: Color
    public let headerGlassOpacity: Double
    public let headerHairline: Color
    public let headerShadowColor: Color

    public let cardGlassFill: Color
    public let cardGlassOpacity: Double
    public let cardSpecularTop: Color
    public let cardShadowColor: Color

    public let shellGlowPrimary: Color
    public let shellGlowSecondary: Color

    public static let light = AppTraceThemeTokens(
        isDark: false,
        brandCobalt: Color(hex: 0x0F62FE),
        primary: Color(hex: 0x004CCD),
        onPrimary: Color(hex: 0xFFFFFF),
        primaryContainer: Color(hex: 0x0F62FE),
        onPrimaryContainer: Color(hex: 0xF3F3FF),
        primarySoft: Color(hex: 0xEFF4FF),
        secondary: Color(hex: 0x445BA1),
        onSecondary: Color(hex: 0xFFFFFF),
        secondaryContainer: Color(hex: 0xDBE1FF),
        onSecondaryContainer: Color(hex: 0x00174C),
        tertiary: Color(hex: 0x9E3100),
        onTertiary: Color(hex: 0xFFFFFF),
        background: Color(hex: 0xF7F8FC),
        onBackground: Color(hex: 0x191B24),
        surface: Color(hex: 0xFFFFFF),
        surfaceElevated: Color(hex: 0xF9FAFF),
        surfaceShellEnd: Color(hex: 0xF5F7FF),
        surfaceContainerLow: Color(hex: 0xF2F3FF),
        surfaceContainer: Color(hex: 0xECEDFA),
        surfaceContainerHigh: Color(hex: 0xE1E1EE),
        onSurface: Color(hex: 0x191B24),
        onSurfaceVariant: Color(hex: 0x424656),
        outline: Color(hex: 0x737687),
        outlineVariant: Color(hex: 0xC3C6D8),
        success: Color(hex: 0x047857),
        onSuccess: Color(hex: 0xFFFFFF),
        successSoft: Color(hex: 0xECFDF5),
        warning: Color(hex: 0xB45309),
        onWarning: Color(hex: 0xFFFFFF),
        warningSoft: Color(hex: 0xFFFBEB),
        info: Color(hex: 0x0369A1),
        onInfo: Color(hex: 0xFFFFFF),
        infoSoft: Color(hex: 0xF0F9FF),
        error: Color(hex: 0xBA1A1A),
        onError: Color(hex: 0xFFFFFF),
        errorSoft: Color(hex: 0xFEF2F2),
        errorContainer: Color(hex: 0xFFDAD6),
        onErrorContainer: Color(hex: 0x93000A),
        headerGlassTint: Color(hex: 0x004CCD),
        headerGlassOpacity: 0.92,
        headerHairline: Color.white.opacity(0.22),
        headerShadowColor: Color(hex: 0x004CCD).opacity(0.15),
        cardGlassFill: Color(hex: 0xFFFFFF),
        cardGlassOpacity: 0.90,
        cardSpecularTop: Color.white.opacity(0.60),
        cardShadowColor: Color(hex: 0x11131C).opacity(0.06),
        shellGlowPrimary: Color(hex: 0x0F62FE).opacity(0.06),
        shellGlowSecondary: Color(hex: 0x38BDF8).opacity(0.05)
    )

    public static let dark = AppTraceThemeTokens(
        isDark: true,
        brandCobalt: Color(hex: 0x0F62FE),
        primary: Color(hex: 0xB4C5FF),
        onPrimary: Color(hex: 0x002979),
        primaryContainer: Color(hex: 0x0F62FE),
        onPrimaryContainer: Color(hex: 0xF3F3FF),
        primarySoft: Color(hex: 0x1B2440),
        secondary: Color(hex: 0xB4C5FF),
        onSecondary: Color(hex: 0x0E2B6F),
        secondaryContainer: Color(hex: 0x2D458A),
        onSecondaryContainer: Color(hex: 0xDBE1FF),
        tertiary: Color(hex: 0xFFB59D),
        onTertiary: Color(hex: 0x5D1900),
        background: Color(hex: 0x11131C),
        onBackground: Color(hex: 0xE1E1EE),
        surface: Color(hex: 0x191B24),
        surfaceElevated: Color(hex: 0x161926),
        surfaceShellEnd: Color(hex: 0x11131C),
        surfaceContainerLow: Color(hex: 0x1D1F28),
        surfaceContainer: Color(hex: 0x272A33),
        surfaceContainerHigh: Color(hex: 0x32343E),
        onSurface: Color(hex: 0xE1E1EE),
        onSurfaceVariant: Color(hex: 0xC3C6D8),
        outline: Color(hex: 0x8C90A2),
        outlineVariant: Color(hex: 0x424656),
        success: Color(hex: 0x34D399),
        onSuccess: Color(hex: 0x062E22),
        successSoft: Color(hex: 0x0F2922),
        warning: Color(hex: 0xFBBF24),
        onWarning: Color(hex: 0x3A2500),
        warningSoft: Color(hex: 0x2D220D),
        info: Color(hex: 0x38BDF8),
        onInfo: Color(hex: 0x06283D),
        infoSoft: Color(hex: 0x0F2433),
        error: Color(hex: 0xFFB4AB),
        onError: Color(hex: 0x690005),
        errorSoft: Color(hex: 0x2F171A),
        errorContainer: Color(hex: 0x93000A),
        onErrorContainer: Color(hex: 0xFFDAD6),
        headerGlassTint: Color(hex: 0x191B24),
        headerGlassOpacity: 0.85,
        headerHairline: Color.white.opacity(0.22),
        headerShadowColor: Color.black.opacity(0.28),
        cardGlassFill: Color(hex: 0x272A33),
        cardGlassOpacity: 0.80,
        cardSpecularTop: Color.white.opacity(0.08),
        cardShadowColor: Color.black.opacity(0.28),
        shellGlowPrimary: Color(hex: 0x0F62FE).opacity(0.24),
        shellGlowSecondary: Color(hex: 0x38BDF8).opacity(0.14)
    )

    public static func forScheme(_ scheme: ColorScheme) -> AppTraceThemeTokens {
        scheme == .dark ? .dark : .light
    }

    public static func from(_ palette: AppTracePalette) -> AppTraceThemeTokens {
        palette.isDark ? .dark : .light
    }

    public func statusColor(for code: Int?, hasError: Bool = false) -> Color {
        if hasError { return error }
        guard let code else { return info }
        switch code {
        case 200...299: return success
        case 300...399: return info
        case 400...499: return warning
        default: return error
        }
    }

    public func statusSoftColor(for code: Int?, hasError: Bool = false) -> Color {
        if hasError { return errorSoft }
        guard let code else { return infoSoft }
        switch code {
        case 200...299: return successSoft
        case 300...399: return infoSoft
        case 400...499: return warningSoft
        default: return errorSoft
        }
    }

    public func methodColor(for method: String) -> Color {
        switch method.uppercased() {
        case "GET": return info
        case "POST": return success
        case "PUT", "PATCH": return warning
        case "DELETE": return error
        default: return primary
        }
    }
}

public extension AppTracePalette {
    var tokens: AppTraceThemeTokens {
        AppTraceThemeTokens.from(self)
    }
}

// MARK: - Typography (JetBrains Mono / SF Mono Fallback)

public enum AppTraceFonts {
    private static let jetBrainsRegular = "JetBrainsMono-Regular"
    private static let jetBrainsMedium = "JetBrainsMono-Medium"
    private static let jetBrainsSemiBold = "JetBrainsMono-SemiBold"
    private static let jetBrainsBold = "JetBrainsMono-Bold"

    /// Resolves `JetBrains Mono` when bundled in the host app, falling back cleanly to SF Mono.
    public static func mono(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        let candidate: String
        switch weight {
        case .bold, .heavy, .black: candidate = jetBrainsBold
        case .semibold: candidate = jetBrainsSemiBold
        case .medium: candidate = jetBrainsMedium
        default: candidate = jetBrainsRegular
        }
        #if canImport(UIKit)
        if UIFont(name: candidate, size: size) != nil {
            return .custom(candidate, size: size)
        }
        #endif
        return .system(size: size, weight: weight, design: .monospaced)
    }

    public static func headline(_ size: CGFloat = 18, weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    public static func title(_ size: CGFloat = 15, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    public static func body(_ size: CGFloat = 14, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    public static func label(_ size: CGFloat = 11, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .default)
    }

    public static let monoSm = mono(size: 11, weight: .regular)
    public static let monoMd = mono(size: 12, weight: .regular)
    public static let monoMdBold = mono(size: 12, weight: .semibold)
    public static let monoLg = mono(size: 13, weight: .semibold)
}

// MARK: - SF Symbols & iOS Chrome Metrics

public enum AppTraceSymbols {
    public static let back = "chevron.left"
    public static let forward = "chevron.right"
    public static let share = "square.and.arrow.up"
    public static let copy = "doc.on.doc"
    public static let search = "magnifyingglass"
    public static let close = "xmark"
    public static let closeCircle = "xmark.circle.fill"
    public static let add = "plus"
    public static let delete = "trash"
    public static let refresh = "arrow.clockwise"
    public static let expandAll = "arrow.up.left.and.arrow.down.right"
    public static let collapseAll = "arrow.down.right.and.arrow.up.left"
    public static let faceId = "faceid"
    public static let compactDensity = "rectangle.grid.1x2"
    public static let standardDensity = "list.bullet"
    public static let grouped = "square.stack.3d.up.fill"
    public static let ungrouped = "square.stack.3d.up"
    public static let bookmark = "bookmark"
    public static let bookmarkFill = "bookmark.fill"
    public static let play = "play.fill"
    public static let activity = "arrow.up.arrow.down"
    public static let mocks = "flask"
    public static let storage = "cylinder.split.1x2"
    public static let curl = "paperplane"
    public static let settings = "slider.horizontal.3"
}

public enum AppTraceChromeMetrics {
    public static let gutterSm: CGFloat = 8
    public static let gutterMd: CGFloat = 12
    public static let gutterLg: CGFloat = 16
    public static let cardCornerRadius: CGFloat = 10
    public static let controlCornerRadius: CGFloat = 8
    public static let headerMinHeight: CGFloat = 52
    public static let keyColumnWidth: CGFloat = 116

    /// Detects whether the active iOS window has a Dynamic Island / tall top safe area.
    @MainActor
    public static var topSafeAreaInset: CGFloat {
        #if os(iOS) && canImport(UIKit)
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let window = scenes
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
            ?? scenes.flatMap(\.windows).first
        return window?.safeAreaInsets.top ?? 0
        #else
        return 0
        #endif
    }

    /// Extra breathing room below the Dynamic Island / notch for custom Liquid Glass headers.
    @MainActor
    public static var headerTopPadding: CGFloat {
        let inset = topSafeAreaInset
        if inset >= 50 { return 6 } // Dynamic Island devices (~54–59pt inset)
        if inset >= 40 { return 4 } // Notched Face ID devices (~44–47pt inset)
        return 8 // Home-button / macOS
    }
}

// MARK: - Liquid Glass ViewModifiers

/// Ambient Cobalt & Slate backdrop matching `.ios-glass-shell` in Stitch HTML.
public struct LiquidGlassShellModifier: ViewModifier {
    @Environment(\.appTracePalette) private var palette

    public init() {}

    public func body(content: Content) -> some View {
        let tokens = palette.tokens
        content.background {
            ZStack {
                LinearGradient(
                    colors: [tokens.surface, tokens.surfaceElevated, tokens.surfaceShellEnd],
                    startPoint: .top,
                    endPoint: .bottom
                )
                RadialGradient(
                    colors: [tokens.shellGlowPrimary, .clear],
                    center: UnitPoint(x: 0.15, y: 0.10),
                    startRadius: 0,
                    endRadius: 220
                )
                RadialGradient(
                    colors: [tokens.shellGlowSecondary, .clear],
                    center: UnitPoint(x: 0.85, y: 0.30),
                    startRadius: 0,
                    endRadius: 240
                )
            }
            .ignoresSafeArea()
        }
    }
}

/// Frosted Liquid Glass navigation header matching `.ios-glass-header`:
/// `.ultraThinMaterial` tinted with `#004CCD` @ 0.92 (Light) or `#191B24` @ 0.85 (Dark),
/// subtle bottom hairline (`white` @ 0.22), and soft cobalt/dark shadow.
public struct LiquidGlassHeaderModifier: ViewModifier {
    @Environment(\.appTracePalette) private var envPalette
    private let overridePalette: AppTracePalette?
    private let extendsUnderTopSafeArea: Bool

    public init(palette: AppTracePalette? = nil, extendsUnderTopSafeArea: Bool = true) {
        self.overridePalette = palette
        self.extendsUnderTopSafeArea = extendsUnderTopSafeArea
    }

    public func body(content: Content) -> some View {
        let tokens = (overridePalette ?? envPalette).tokens
        let background = ZStack(alignment: .bottom) {
            Rectangle()
                .fill(.ultraThinMaterial)
            Rectangle()
                .fill(tokens.headerGlassTint.opacity(tokens.headerGlassOpacity))
            Rectangle()
                .fill(tokens.headerHairline)
                .frame(height: 0.5)
        }
        .shadow(color: tokens.headerShadowColor, radius: 14, x: 0, y: 4)

        if extendsUnderTopSafeArea {
            content.background(background.ignoresSafeArea(edges: .top))
        } else {
            content.background(background)
        }
    }
}

/// Translucent Liquid Glass card matching `.ios-glass-card`:
/// `#FFFFFF` @ 0.90 (Light) or `#272A33` @ 0.80 (Dark) over `.ultraThinMaterial`,
/// `1px` `outline-variant` border, top specular highlight (`white` @ 0.60 / 0.08),
/// and soft elevation shadow.
public struct LiquidGlassCardModifier: ViewModifier {
    @Environment(\.appTracePalette) private var palette
    public let cornerRadius: CGFloat
    public let borderOpacity: Double

    public init(cornerRadius: CGFloat = AppTraceChromeMetrics.cardCornerRadius, borderOpacity: Double = 0.72) {
        self.cornerRadius = cornerRadius
        self.borderOpacity = borderOpacity
    }

    public func body(content: Content) -> some View {
        let tokens = palette.tokens
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                ZStack {
                    shape.fill(.ultraThinMaterial)
                    shape.fill(tokens.cardGlassFill.opacity(tokens.cardGlassOpacity))
                }
            }
            .overlay(alignment: .top) {
                LinearGradient(
                    colors: [tokens.cardSpecularTop, .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 1.5)
                .clipShape(shape)
            }
            .overlay {
                shape.strokeBorder(tokens.outlineVariant.opacity(borderOpacity), lineWidth: 1)
            }
            .clipShape(shape)
            .shadow(color: tokens.cardShadowColor, radius: 10, x: 0, y: 4)
    }
}

/// Functional control glass helper: uses native Liquid Glass `.glassEffect` on iOS 26+ / macOS 26+,
/// falling back gracefully to `.ultraThinMaterial` with a hairline border on iOS 16–25 / macOS 13–25.
public struct LiquidGlassControlModifier<S: InsettableShape>: ViewModifier {
    @Environment(\.appTracePalette) private var palette
    public let shape: S
    public let interactive: Bool

    public init(shape: S, interactive: Bool = true) {
        self.shape = shape
        self.interactive = interactive
    }

    public func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, macOS 26.0, *) {
            content.glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            fallback(content)
        }
        #else
        fallback(content)
        #endif
    }

    private func fallback(_ content: Content) -> some View {
        let tokens = palette.tokens
        return content
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.strokeBorder(tokens.outlineVariant.opacity(0.65), lineWidth: 0.75))
    }
}

public extension View {
    /// Applies the Stitch `.ios-glass-shell` cobalt-tinted radial/linear gradient backdrop.
    func liquidGlassShell() -> some View {
        modifier(LiquidGlassShellModifier())
    }

    /// Applies the Stitch `.ios-glass-header` frosted cobalt/slate navigation chrome.
    func liquidGlassHeader(palette: AppTracePalette? = nil, extendsUnderTopSafeArea: Bool = true) -> some View {
        modifier(LiquidGlassHeaderModifier(palette: palette, extendsUnderTopSafeArea: extendsUnderTopSafeArea))
    }

    /// Applies the Stitch `.ios-glass-card` translucent card surface with specular highlight.
    func liquidGlassCard(
        cornerRadius: CGFloat = AppTraceChromeMetrics.cardCornerRadius,
        borderOpacity: Double = 0.72
    ) -> some View {
        modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, borderOpacity: borderOpacity))
    }

    /// Applies native Liquid Glass on iOS 26+/macOS 26+ controls, with `.ultraThinMaterial` fallback on iOS 16+.
    func liquidGlassControl<S: InsettableShape>(in shape: S, interactive: Bool = true) -> some View {
        modifier(LiquidGlassControlModifier(shape: shape, interactive: interactive))
    }
}

// MARK: - Reusable Segmented Pill Tabs

public struct AppTraceSegmentedPillTabs<Option: Hashable>: View {
    public let options: [(value: Option, label: String)]
    @Binding public var selection: Option
    public var onHeader: Bool
    public var compact: Bool
    @Environment(\.appTracePalette) private var palette
    @Namespace private var activePillNamespace

    public init(
        options: [(value: Option, label: String)],
        selection: Binding<Option>,
        onHeader: Bool = false,
        compact: Bool = false
    ) {
        self.options = options
        self._selection = selection
        self.onHeader = onHeader
        self.compact = compact
    }

    public var body: some View {
        let tokens = palette.tokens
        let containerBg: Color = onHeader ? Color.white.opacity(0.14) : tokens.surfaceContainerLow
        let borderColor: Color = onHeader ? Color.white.opacity(0.20) : tokens.outlineVariant.opacity(0.65)
        let activeFill: Color = onHeader ? Color.white : tokens.primary
        let activeFg: Color = onHeader ? Color(hex: 0x004CCD) : tokens.onPrimary
        let inactiveFg: Color = onHeader ? Color.white.opacity(0.86) : tokens.onSurfaceVariant

        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = selection == option.value
                Button {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                        selection = option.value
                    }
                } label: {
                    Text(option.label)
                        .font(AppTraceFonts.label(compact ? 11 : 12, weight: .semibold))
                        .foregroundStyle(isSelected ? activeFg : inactiveFg)
                        .padding(.horizontal, compact ? 9 : 12)
                        .padding(.vertical, compact ? 4 : 6)
                        .frame(minWidth: compact ? 44 : 56)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(activeFill)
                                    .matchedGeometryEffect(id: "activeSegmentedPill", in: activePillNamespace)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(containerBg, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(borderColor, lineWidth: 0.75)
        )
    }
}
