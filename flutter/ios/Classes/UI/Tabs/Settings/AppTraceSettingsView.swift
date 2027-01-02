import SwiftUI
import UniformTypeIdentifiers


private struct AppTraceBackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var text: String

    init(text: String) {
        self.text = text
    }

    init(configuration: ReadConfiguration) throws {
        if let data = configuration.file.regularFileContents,
           let str = String(data: data, encoding: .utf8) {
            text = str
        } else {
            text = "{}"
        }
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(text.utf8))
    }
}

/// Settings screen matching Stitch iOS (`iOS 4. Settings`):
/// Flat preference list on `palette.surface` with uppercase cobalt section headers,
/// inline bordered `Light | Dark | Auto` and `Single | Grouped` segmented controls,
/// `ACTIVE` / `ENABLED` status labels, Retention & Privacy rows,
/// collapsible 9-item Grouping section, and Device Studio navigation.
public struct AppTraceSettingsView<ToolsDest: View>: View {
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings
    public let toolsDestination: () -> ToolsDest
    @Environment(\.appTracePalette) private var palette
    @State private var groupingExpanded = false
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var confirmClearBackup = false
    @State private var exportDocument = AppTraceBackupDocument(text: "{}")
    @State private var backupStatusMessage: String?
    @State private var backupStatusIsError = false

    public init(
        store: InspectorStore,
        strings: AppTraceStrings,
        @ViewBuilder toolsDestination: @escaping () -> ToolsDest
    ) {
        self.store = store
        self.strings = strings
        self.toolsDestination = toolsDestination
    }

    private var redactedHeadersPreview: String {
        AppTraceConstants.defaultRedactedHeaders
            .sorted()
            .map { header in
                header.split(separator: "-")
                    .map { $0.capitalized }
                    .joined(separator: "-")
            }
            .joined(separator: ", ")
    }

    private var retentionLabel: String {
        switch store.settings.logRetentionMinutes {
        case 5: return "5m"
        case 15: return "15m"
        case 30: return "30m"
        case 60: return "1h"
        case 1_440: return "24h"
        default: return "\(store.settings.logRetentionMinutes)m"
        }
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // APPEARANCE
                    settingsSection(title: "Appearance") {
                        settingsRow(
                            title: "Theme",
                            subtitle: "Switch light, dark, or system UI"
                        ) {
                            inlineSegmented(
                                options: [
                                    (AppTraceThemeMode.light, "Light"),
                                    (AppTraceThemeMode.dark, "Dark"),
                                    (AppTraceThemeMode.system, "Auto"),
                                ],
                                selection: binding(\.themeMode)
                            )
                        }

                        settingsToggleRow(
                            title: "Compact Feed Density",
                            subtitle: "Condense rows to 1-line path + metrics",
                            isOn: binding(\.compactFeedEnabled)
                        )

                        settingsRow(
                            title: "Feed Grouping",
                            subtitle: "Group same-type requests & events into cards"
                        ) {
                            inlineSegmented(
                                options: [(false, "Single"), (true, "Grouped")],
                                selection: Binding(
                                    get: { store.settings.groupHttpItemsEnabled },
                                    set: { grouped in store.syncSettings { $0.groupHttpItemsEnabled = grouped } }
                                )
                            )
                        }

                        settingsRow(title: "Language", subtitle: nil) {
                            Menu {
                                ForEach(AppTraceLanguage.allCases, id: \.self) { lang in
                                    Button {
                                        store.syncSettings { $0.language = lang }
                                    } label: {
                                        if store.settings.language == lang {
                                            Label(lang.displayName, systemImage: "checkmark")
                                        } else {
                                            Text(lang.displayName)
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(store.settings.language.displayName)
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                                }
                            }
                        }
                    }

                    sectionDivider()

                    // PERMISSIONS & OVERLAY
                    settingsSection(title: "Permissions & Overlay") {
                        settingsToggleRow(
                            title: strings.floatingBubbleTitle,
                            subtitle: "In-app floating peek overlay",
                            badge: store.settings.floatingBubbleEnabled ? "ACTIVE" : nil,
                            isOn: binding(\.floatingBubbleEnabled)
                        )

                        settingsToggleRow(
                            title: strings.biometricLockTitle,
                            subtitle: "LocalAuthentication • Require Face ID on open",
                            badge: store.settings.biometricLockEnabled ? "ENABLED" : nil,
                            isOn: binding(\.biometricLockEnabled)
                        )

                        settingsToggleRow(
                            title: "Confirm Before Clear",
                            subtitle: nil,
                            isOn: binding(\.confirmBeforeClear)
                        )

                        settingsToggleRow(
                            title: "Vibrate on Crash / ANR",
                            subtitle: nil,
                            isOn: binding(\.vibrateOnAlert)
                        )
                    }

                    sectionDivider()

                    // RETENTION & PRIVACY
                    settingsSection(title: "Retention & Privacy") {
                        settingsRow(title: "Retention Limit", subtitle: nil) {
                            Menu {
                                ForEach([(5, "5m"), (15, "15m"), (30, "30m"), (60, "1h"), (1_440, "24h")], id: \.0) { minutes, label in
                                    Button {
                                        store.syncSettings { $0.logRetentionMinutes = minutes }
                                    } label: {
                                        if store.settings.logRetentionMinutes == minutes {
                                            Label(label, systemImage: "checkmark")
                                        } else {
                                            Text(label)
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(retentionLabel)
                                        .font(.system(size: 13))
                                        .foregroundStyle(palette.onSurfaceVariant)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                                }
                            }
                        }

                        settingsToggleRow(
                            title: strings.redactHeadersTitle,
                            subtitle: redactedHeadersPreview,
                            isOn: binding(\.redactSensitiveHeaders)
                        )

                        Button { store.onPrune?() } label: {
                            HStack {
                                Text("Prune Expired Logs Now")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(palette.primary)
                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }

                    sectionDivider()

                    // GROUPING
                    settingsSection(title: strings.groupingTitle) {
                        Button {
                            withAnimation(.easeInOut(duration: 0.15)) {
                                groupingExpanded.toggle()
                            }
                        } label: {
                            HStack {
                                Text("Per-Type Grouping")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(palette.onSurface)
                                Spacer()
                                Text(strings.groupingCountLabel(enabled: store.settings.enabledGroupingCount))
                                    .font(.system(size: 12).monospacedDigit())
                                    .foregroundStyle(palette.onSurfaceVariant)
                                Image(systemName: groupingExpanded ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if groupingExpanded {
                            VStack(spacing: 0) {
                                settingsToggleRow(title: "API Endpoints", subtitle: nil, isOn: binding(\.groupHttpItemsEnabled))
                                settingsToggleRow(title: "Events", subtitle: nil, isOn: binding(\.groupEventItemsEnabled))
                                settingsToggleRow(title: "Crashes", subtitle: nil, isOn: binding(\.groupCrashItemsEnabled))
                                settingsToggleRow(title: "ANRs", subtitle: nil, isOn: binding(\.groupAnrItemsEnabled))
                                settingsToggleRow(title: "Mock Rules", subtitle: nil, isOn: binding(\.groupMockItemsEnabled))
                                settingsToggleRow(title: "Lifecycle Screens", subtitle: nil, isOn: binding(\.groupLifecycleItemsEnabled))
                                settingsToggleRow(title: "Recompositions", subtitle: nil, isOn: binding(\.groupRecompositionItemsEnabled))
                                settingsToggleRow(title: "Memory Leaks", subtitle: nil, isOn: binding(\.groupLeaksItemsEnabled))
                                settingsToggleRow(title: "Console Logs", subtitle: nil, isOn: binding(\.groupLogsItemsEnabled))
                            }
                        }
                    }

                    sectionDivider()

                    // BACKUP & RESTORE
                    backupSection

                    sectionDivider()

                    // DEVICE STUDIO & TOOLS
                    settingsSection(title: "Device Studio & Tools") {
                        NavigationLink {
                            toolsDestination()
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "wrench.and.screwdriver.fill")
                                    .font(.system(size: 15))
                                    .foregroundStyle(palette.primary)
                                Text("Open Device Studio")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(palette.onSurface)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 20)
            }
            .liquidGlassShell()
            .fileExporter(
                isPresented: $showExporter,
                document: exportDocument,
                contentType: .json,
                defaultFilename: store.backupFileName
            ) { result in
                switch result {
                case .success:
                    backupStatusIsError = false
                    backupStatusMessage = strings.backupSavedMessage
                case .failure(let error):
                    backupStatusIsError = true
                    backupStatusMessage = error.localizedDescription
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                switch result {
                case .success(let urls):
                    guard let url = urls.first else { return }
                    let needsSecurity = url.startAccessingSecurityScopedResource()
                    defer { if needsSecurity { url.stopAccessingSecurityScopedResource() } }
                    guard let raw = try? String(contentsOf: url, encoding: .utf8),
                          let count = store.onRestoreBackup?(raw) else {
                        backupStatusIsError = true
                        backupStatusMessage = strings.backupInvalidFile
                        return
                    }
                    backupStatusIsError = false
                    backupStatusMessage = strings.backupRestoredCount(count)
                case .failure(let error):
                    backupStatusIsError = true
                    backupStatusMessage = error.localizedDescription
                }
            }
            .alert(strings.clearBackupConfirmTitle, isPresented: $confirmClearBackup) {
                Button(strings.clearBackupTitle, role: .destructive) {
                    store.onClearBackup?()
                    backupStatusMessage = nil
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text(strings.clearBackupConfirmMessage)
            }
    }

    private var backupSection: some View {
        let enabled = store.settings.externalBackupEnabled
        let lastSaved = store.settings.lastBackupTimestampMillis
        return settingsSection(title: strings.backupSectionTitle) {
            settingsToggleRow(
                title: strings.externalBackupTitle,
                subtitle: enabled ? strings.externalBackupOnSubtitle : strings.externalBackupOffSubtitle,
                badge: enabled ? "ENABLED" : nil,
                isOn: binding(\.externalBackupEnabled)
            )

            VStack(alignment: .leading, spacing: 10) {
                if lastSaved > 0 {
                    Text(strings.backupLastSaved(formatBackupTimestamp(lastSaved)))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(palette.onSurfaceVariant)
                }

                HStack(spacing: 8) {
                    Button {
                        guard let json = store.onExportBackup?() else {
                            backupStatusIsError = true
                            backupStatusMessage = "Could not serialize backup snapshot."
                            return
                        }
                        exportDocument = AppTraceBackupDocument(text: json)
                        showExporter = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "square.and.arrow.up")
                            Text(strings.backupNowTitle)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(palette.primary, in: RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)

                    Button {
                        showImporter = true
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "square.and.arrow.down")
                            Text(strings.restoreBackupTitle)
                        }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onSurface)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .liquidGlassCard(cornerRadius: 8)
                    }
                    .buttonStyle(.plain)
                }

                if enabled || lastSaved > 0 {
                    Button {
                        confirmClearBackup = true
                    } label: {
                        Text(strings.clearBackupTitle)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.error)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(palette.error.opacity(0.45), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }

                if let backupStatusMessage {
                    Text(backupStatusMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(backupStatusIsError ? palette.error : palette.success)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 10)
        }
    }

    private func formatBackupTimestamp(_ epochMs: Int64) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, HH:mm"
        return formatter.string(from: Date(timeIntervalSince1970: Double(epochMs) / 1000.0))
    }

    private func settingsSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.system(size: 12, weight: .semibold))
                .tracking(0.6)
                .foregroundStyle(palette.primary)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 6)
            content()
        }
        .padding(.bottom, 8)
    }

    private func settingsRow<Trailing: View>(
        title: String,
        subtitle: String?,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.onSurface)
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.onSurfaceVariant)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func settingsToggleRow(
        title: String,
        subtitle: String?,
        badge: String? = nil,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.onSurface)
                    if let badge {
                        Text(badge)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.success)
                    }
                }
                if let subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundStyle(palette.onSurfaceVariant)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(palette.success)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func inlineSegmented<T: Hashable>(
        options: [(T, String)],
        selection: Binding<T>
    ) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, option in
                let isSelected = selection.wrappedValue == option.0
                Button {
                    selection.wrappedValue = option.0
                } label: {
                    Text(option.1)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(isSelected ? palette.primary : palette.surface.opacity(palette.isDark ? 0.25 : 0.45))
                        .foregroundStyle(isSelected ? palette.onPrimary : palette.onSurfaceVariant)
                }
                .buttonStyle(.plain)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(palette.outlineVariant, lineWidth: 1)
        )
    }

    private func sectionDivider() -> some View {
        Rectangle()
            .fill(palette.outlineVariant.opacity(0.6))
            .frame(height: 0.5)
    }

    private func binding<Value>(_ keyPath: WritableKeyPath<AppTraceSettings, Value>) -> Binding<Value> {
        Binding(
            get: { store.settings[keyPath: keyPath] },
            set: { newValue in store.syncSettings { $0[keyPath: keyPath] = newValue } }
        )
    }
}
