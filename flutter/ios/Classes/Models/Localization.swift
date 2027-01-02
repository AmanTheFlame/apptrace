import Foundation

/// Supported UI languages matching AppTrace Android (`en` & `bn`).
public enum AppTraceLanguage: String, Codable, CaseIterable, Sendable {
    case english = "en"
    case bengali = "bn"

    public var displayName: String {
        switch self {
        case .english: return "English"
        case .bengali: return "বাংলা"
        }
    }
}

/// Lightweight bilingual string table mirroring AppTrace Android's `en` / `bn` resources.
public struct AppTraceStrings: Sendable {
    public let language: AppTraceLanguage
    public init(language: AppTraceLanguage) { self.language = language }

    private var isBn: Bool { language == .bengali }

    public var appName: String { isBn ? "অ্যাপ ট্রেস" : "App Trace" }
    public var tabActivity: String { isBn ? "অ্যাক্টিভিটি" : "Activity" }
    public var tabMocks: String { isBn ? "মকস" : "Mocks" }
    public var tabDatabase: String { isBn ? "ডাটাবেস" : "Database" }
    public var tabCurl: String { "cURL" }
    public var tabTools: String { isBn ? "টুলস" : "Tools" }
    public var tabSettings: String { isBn ? "সেটিংস" : "Settings" }

    public var filterAll: String { isBn ? "সব" : "ALL" }
    public var filterHttp: String { "HTTP" }
    public var filterCrashes: String { isBn ? "ক্র্যাশ" : "Crashes" }
    public var filterAnr: String { "ANR" }
    public var filterEvents: String { isBn ? "ইভেন্ট" : "Events" }

    public var detailOverview: String { isBn ? "সারসংক্ষেপ" : "Overview" }
    public var detailRequest: String { isBn ? "রিকোয়েস্ট" : "Request" }
    public var detailResponse: String { isBn ? "রেসপন্স" : "Response" }
    public var detailMock: String { isBn ? "মক" : "Mock" }
    public var detailReplay: String { isBn ? "রিপ্লে" : "Replay" }
    public var sendReplay: String { isBn ? "রিপ্লে পাঠান" : "Send Replay" }

    public var settingsTitle: String { isBn ? "সেটিংস" : "Settings" }
    public var redactHeadersTitle: String { isBn ? "সংবেদনশীল হেডার লুকান" : "Redact Sensitive Headers" }
    public var groupingTitle: String { isBn ? "গ্রুপিং" : "Grouping" }
    public var floatingBubbleTitle: String { isBn ? "ফ্লোটিং বাবল" : "Floating Bubble" }
    public var biometricLockTitle: String { isBn ? "বায়োমেট্রিক লক" : "Biometric Lock" }
    public var clearFeedTitle: String { isBn ? "সব লগ মুছুন" : "Clear All Logs" }
    public var searchPlaceholder: String { isBn ? "খুঁজুন..." : "Search..." }

    // External Backup & Restore
    public var backupSectionTitle: String { isBn ? "ব্যাকআপ ও রিস্টোর" : "Backup & Restore" }
    public var externalBackupTitle: String { isBn ? "এক্সটার্নাল ব্যাকআপ" : "External Backup" }
    public var externalBackupOffSubtitle: String {
        isBn
            ? "অ্যাপ ডেটা মুছলেও ফিরিয়ে আনতে ফাইলে ব্যাকআপ চালু করুন"
            : "Export snapshots to Files or iCloud Drive to restore after reinstalling or clearing data"
    }
    public var externalBackupOnSubtitle: String {
        isBn
            ? "অ্যাপের বাইরে প্লেইন JSON স্ন্যাপশট সংরক্ষণ সক্রিয়"
            : "Snapshots save as plain UTF-8 JSON (sensitive headers follow redaction setting)"
    }
    public var backupNowTitle: String { isBn ? "ব্যাকআপ নিন" : "Backup Now" }
    public var restoreBackupTitle: String { isBn ? "রিস্টোর করুন" : "Restore Backup" }
    public var clearBackupTitle: String { isBn ? "ব্যাকআপ মুছুন" : "Clear Backup" }
    public var clearBackupConfirmTitle: String { isBn ? "সর্বশেষ ব্যাকআপের তথ্য মুছবেন?" : "Reset Backup State?" }
    public var clearBackupConfirmMessage: String {
        isBn
            ? "এটি ব্যাকআপ টাইমস্ট্যাম্প রিসেট করবে এবং ফাইল সংরক্ষণ বন্ধ করবে। ইতিমধ্যে সেভ করা ফাইল Files অ্যাপ থেকে মুছতে পারবেন।"
            : "This resets the saved backup timestamp and disables external backup. Previously exported files remain in Files/iCloud until deleted there."
    }
    public func backupLastSaved(_ formattedDate: String) -> String {
        isBn ? "সর্বশেষ সংরক্ষিত: \(formattedDate)" : "Last saved: \(formattedDate)"
    }
    public func backupRestoredCount(_ count: Int) -> String {
        isBn ? "\(count)টি আইটেম রিস্টোর হয়েছে" : "Restored \(count) item(s)"
    }
    public var backupSavedMessage: String { isBn ? "ব্যাকআপ ফাইল সংরক্ষিত হয়েছে" : "Backup file saved" }
    public var backupInvalidFile: String { isBn ? "অবৈধ বা অসমর্থিত ব্যাকআপ ফাইল" : "Invalid or unsupported backup file" }

    // Mock body format & multipart
    public var mockResponseFormatLabel: String { isBn ? "রেসপন্স ফরম্যাট" : "Response Format" }
    public var mockMultipartSectionLabel: String { isBn ? "মাল্টিপার্ট ম্যাচিং (ঐচ্ছিক)" : "Multipart Matching (Optional)" }
    public var mockMultipartFieldHint: String { isBn ? "ফিল্ডের নাম (যেমন avatar)" : "Field name (e.g. avatar)" }
    public var mockMultipartFilenameHint: String { isBn ? "ফাইলের নাম (যেমন .png)" : "Filename (e.g. .png)" }
    public var mockMultipartMimeHint: String { isBn ? "কন্টেন্ট-টাইপ (যেমন image/)" : "Content-Type (e.g. image/)" }

    // DB pagination & editing
    public var dbAddRowTitle: String { isBn ? "সারি যোগ করুন" : "Add Row" }
    public var dbEditRowTitle: String { isBn ? "সারি সম্পাদনা" : "Edit Row" }
    public var dbDeleteRowTitle: String { isBn ? "সারি মুছুন" : "Delete Row" }
    public var dbLoadMoreTitle: String { isBn ? "আরও দেখান" : "Load More" }

    public func groupingCountLabel(enabled: Int, total: Int = 9) -> String {
        isBn ? "\(enabled)/\(total) চালু" : "\(enabled)/\(total) on"
    }
}
