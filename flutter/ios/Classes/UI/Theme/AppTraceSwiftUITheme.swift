import SwiftUI

/// Centralized SwiftUI theme palette matching the AppTrace Minimal design tokens.
public struct AppTraceSwiftUITheme {
    public static let primary = Color(red: 0.0, green: 0.298, blue: 0.804) // #004CCD
    public static let primaryTint = Color(red: 0.0, green: 0.298, blue: 0.804, opacity: 0.15)
    public static let success = Color(red: 0.098, green: 0.639, blue: 0.345) // #19A358
    public static let successSoft = Color(red: 0.098, green: 0.639, blue: 0.345, opacity: 0.12)
    public static let warning = Color(red: 0.941, green: 0.608, blue: 0.0) // #F09B00
    public static let warningSoft = Color(red: 0.941, green: 0.608, blue: 0.0, opacity: 0.12)
    public static let error = Color(red: 0.878, green: 0.208, blue: 0.188) // #E03530
    public static let errorSoft = Color(red: 0.878, green: 0.208, blue: 0.188, opacity: 0.12)
    public static let info = Color(red: 0.0, green: 0.588, blue: 0.843) // #0096D7
    public static let infoSoft = Color(red: 0.0, green: 0.588, blue: 0.843, opacity: 0.12)

    public static func methodColor(for method: String) -> Color {
        switch method.uppercased() {
        case "GET": return primary
        case "POST": return success
        case "PUT", "PATCH": return warning
        case "DELETE": return error
        default: return info
        }
    }

    public static func statusColor(for statusCode: Int?) -> Color {
        guard let code = statusCode else { return warning }
        switch code {
        case 200...299: return success
        case 300...399: return info
        case 400...599: return error
        default: return warning
        }
    }
}
