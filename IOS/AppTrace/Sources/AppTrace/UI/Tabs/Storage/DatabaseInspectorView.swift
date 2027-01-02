import SwiftUI


/// Local Storage inspector matching Stitch iOS (`174_apptrace_ios_local_storage`):
/// Flat `palette.surface` sectioned list (`SWIFTDATA / SQLITE STORES` and `USERDEFAULTS & KEYCHAIN`)
/// with `chevron.right` links pushing `DbTableDetailView` onto the root `NavigationStack`
/// (hiding outer top bar and bottom navigation bar).
public struct DatabaseInspectorView: View {
    @ObservedObject public var store: InspectorStore
    public let strings: AppTraceStrings
    public var externalSearchText: String

    @Environment(\.appTracePalette) private var palette

    public init(store: InspectorStore, strings: AppTraceStrings, externalSearchText: String = "") {
        self.store = store
        self.strings = strings
        self.externalSearchText = externalSearchText
    }

    private func matchesSearch(_ table: DbTable) -> Bool {
        guard !externalSearchText.isEmpty else { return true }
        let q = externalSearchText.lowercased()
        return table.name.lowercased().contains(q)
            || table.effectiveColumns.contains { $0.lowercased().contains(q) }
            || table.rows.contains { row in
                row.contains { k, v in
                    k.lowercased().contains(q) || (v?.lowercased().contains(q) ?? false)
                }
            }
    }

    private var localDbTables: [DbTable] {
        store.dbTables
            .filter { $0.type == .sqlite || $0.type == .coreData || $0.type == .custom }
            .filter(matchesSearch)
    }

    private var preferenceTables: [DbTable] {
        store.dbTables
            .filter { $0.type == .userDefaults || $0.type == .keychain }
            .filter(matchesSearch)
    }

    public var body: some View {
        Group {
            if localDbTables.isEmpty && preferenceTables.isEmpty {
                CommonEmptyStateView(
                    systemImage: "cylinder.split.1x2",
                    title: externalSearchText.isEmpty ? "No storage entries found" : "No matching tables",
                    subtitle: externalSearchText.isEmpty
                        ? "SQLite, CoreData, SwiftData, UserDefaults, and Keychain stores appear here automatically."
                        : "Try a different search query.",
                    actionTitle: "Refresh",
                    action: { store.onRefreshDb?() }
                )
                .background(Color.clear)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        if !localDbTables.isEmpty {
                            storageSectionHeader("SwiftData / SQLite Stores")
                            ForEach(localDbTables) { table in
                                tableRow(table, isPreference: false)
                            }
                        }

                        if !localDbTables.isEmpty && !preferenceTables.isEmpty {
                            Rectangle().fill(palette.outlineVariant.opacity(0.6)).frame(height: 0.5)
                                .padding(.top, 8)
                        }

                        if !preferenceTables.isEmpty {
                            storageSectionHeader("UserDefaults & Keychain")
                            ForEach(preferenceTables) { table in
                                tableRow(table, isPreference: true)
                            }
                        }
                    }
                    .padding(.bottom, 20)
                }
                .background(Color.clear)
            }
        }
        .background(Color.clear)
    }

    private func storageSectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 12, weight: .semibold))
            .tracking(0.6)
            .foregroundStyle(palette.primary)
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 6)
    }

    private func tableRow(_ table: DbTable, isPreference: Bool) -> some View {
        VStack(spacing: 0) {
            NavigationLink {
                DbTableDetailView(table: table, store: store)
            } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(table.name)
                                .font(isPreference ? .system(size: 13, weight: .semibold, design: .monospaced) : .system(size: 15, weight: .semibold))
                                .foregroundStyle(palette.onSurface)
                                .lineLimit(1)
                            if table.sensitive {
                                CommonRowBadge("SENSITIVE", color: palette.warning, backgroundColor: palette.warningSoft)
                            }
                        }
                        Text("\(table.type.rawValue) · \(table.rowCount) rows · \(table.effectiveColumns.count) cols")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(palette.onSurfaceVariant)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
        }
    }
}

/// Pure immutable pagination state for DB table and preference detail views.
/// Mirrors Android's `DbTablePaginationState`.
public struct DbTablePaginationState: Sendable, Equatable {
    public var rows: [[String: String?]]
    public var totalRowCount: Int
    public var visibleCount: Int

    public init(
        rows: [[String: String?]],
        totalRowCount: Int? = nil,
        pageSize: Int = AppTraceConstants.dbTablePageSize
    ) {
        self.rows = rows
        self.totalRowCount = max(rows.count, totalRowCount ?? rows.count)
        self.visibleCount = max(1, pageSize)
    }

    public func hasMore(filteredCount: Int, shownCount: Int) -> Bool {
        shownCount < filteredCount
    }

    public mutating func revealNextInMemory(pageSize: Int = AppTraceConstants.dbTablePageSize) {
        visibleCount += max(1, pageSize)
    }

    public mutating func prependRow(_ row: [String: String?]) {
        rows.insert(row, at: 0)
        totalRowCount += 1
        visibleCount += 1
    }

    public mutating func updateRow(at index: Int, with row: [String: String?]) {
        guard rows.indices.contains(index) else { return }
        rows[index] = row
    }

    public mutating func removeRow(at index: Int) {
        guard rows.indices.contains(index) else { return }
        rows.remove(at: index)
        totalRowCount = max(rows.count, totalRowCount - 1)
    }
}

private struct DbRowEditorItem: Identifiable {
    let id = UUID()
    let rowIndex: Int?
    let initialValues: [String: String?]
}

private struct PreferenceValueDetailItem: Identifiable {
    let id = UUID()
    let storeName: String
    let key: String
    let value: String
}

private struct DbTableDetailView: View {
    let initialTable: DbTable
    @ObservedObject var store: InspectorStore
    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var searchText = ""
    @State private var pagination: DbTablePaginationState
    @State private var editingItem: DbRowEditorItem?
    @State private var detailValueItem: PreferenceValueDetailItem?

    init(table: DbTable, store: InspectorStore) {
        self.initialTable = table
        self.store = store
        _pagination = State(initialValue: DbTablePaginationState(rows: table.rows))
    }

    private var table: DbTable {
        store.dbTables.first(where: { $0.id == initialTable.id }) ?? initialTable
    }

    private var indexedFilteredRows: [(originalIndex: Int, row: [String: String?])] {
        let base = pagination.rows.enumerated().map { (originalIndex: $0.offset, row: $0.element) }
        guard !searchText.isEmpty else { return base }
        let q = searchText.lowercased()
        return base.filter { entry in
            entry.row.contains { k, v in
                k.lowercased().contains(q) || (v?.lowercased().contains(q) ?? false)
            }
        }
    }

    private var visibleRows: [(originalIndex: Int, row: [String: String?])] {
        Array(indexedFilteredRows.prefix(pagination.visibleCount))
    }

    private func persistRows() {
        let updated = DbTable(
            name: table.name,
            type: table.type,
            columns: table.effectiveColumns,
            rows: pagination.rows,
            updatedAtMillis: Int64(Date().timeIntervalSince1970 * 1000),
            sensitive: table.sensitive
        )
        store.onSaveDbTable?(updated)
    }

    var body: some View {
        let filtered = indexedFilteredRows
        let shown = visibleRows
        let hasMore = pagination.hasMore(filteredCount: filtered.count, shownCount: shown.count)

        VStack(spacing: 0) {
            AppTraceTopBar(
                title: table.name,
                subtitle: "\(table.type.rawValue) · \(pagination.totalRowCount) rows",
                palette: palette,
                compactTitle: true,
                leading: {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 28, height: 32)
                    }
                },
                actions: {
                    if !table.sensitive && !table.effectiveColumns.isEmpty {
                        Button {
                            var empty: [String: String?] = [:]
                            for col in table.effectiveColumns { empty[col] = "" }
                            editingItem = DbRowEditorItem(rowIndex: nil, initialValues: empty)
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(palette.headerForeground)
                                .frame(width: 32, height: 32)
                                .background(Color.white.opacity(0.16), in: Circle())
                        }
                        .accessibilityLabel("Add row")
                    }
                }
            )

            AppTraceSearchField(
                text: $searchText,
                placeholder: "Search rows or values...",
                palette: palette
            )

            if shown.isEmpty {
                CommonEmptyStateView(
                    systemImage: "tray",
                    title: searchText.isEmpty ? "Table is empty" : "No matching rows",
                    subtitle: table.effectiveColumns.isEmpty ? "" : "Columns: \(table.effectiveColumns.joined(separator: ", "))"
                )
                .background(Color.clear)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(shown.enumerated()), id: \.element.originalIndex) { visibleIdx, entry in
                            let idx = entry.originalIndex
                            let row = entry.row
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text("ROW \(idx + 1)")
                                        .font(.system(size: 11, weight: .semibold))
                                        .tracking(0.5)
                                        .foregroundStyle(palette.primary)
                                    Spacer()
                                    if !table.sensitive {
                                        Button {
                                            editingItem = DbRowEditorItem(rowIndex: idx, initialValues: row)
                                        } label: {
                                            Image(systemName: "pencil")
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(palette.primary)
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel("Edit row")
                                    }
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.55 : 0.68))

                                ForEach(Array(table.effectiveColumns.enumerated()), id: \.offset) { colIdx, col in
                                    let rawVal: String = (row[col] ?? nil) ?? "null"
                                    let displayVal = table.sensitive ? AppTraceConstants.redactedPlaceholder : rawVal
                                    let looksJson = !table.sensitive && isLikelyJsonBody(rawVal)
                                    let lineCount = rawVal.split(separator: "\n", omittingEmptySubsequences: false).count
                                    let isLongValue = !table.sensitive && (lineCount > AppTraceConstants.preferenceDetailsMaxInlineLines || rawVal.count > 260)
                                    if colIdx > 0 {
                                        Rectangle().fill(palette.outlineVariant.opacity(0.45)).frame(height: 0.5)
                                    }
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(alignment: .top, spacing: 10) {
                                            Text(col)
                                                .font(.system(size: 12, weight: .semibold))
                                                .foregroundStyle(palette.onSurface)
                                                .frame(width: 116, alignment: .leading)
                                            Text(displayVal)
                                                .font(.system(size: 12, design: .monospaced))
                                                .foregroundStyle(palette.onSurfaceVariant)
                                                .lineLimit((looksJson || isLongValue) ? AppTraceConstants.preferenceDetailsMaxInlineLines : nil)
                                                .textSelection(.enabled)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                        if looksJson || isLongValue {
                                            HStack(spacing: 6) {
                                                Spacer()
                                                if looksJson {
                                                    Text("JSON")
                                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                                        .foregroundStyle(palette.primary)
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(palette.tokens.primarySoft, in: Capsule())
                                                }
                                                Button {
                                                    detailValueItem = PreferenceValueDetailItem(
                                                        storeName: table.name,
                                                        key: col,
                                                        value: rawVal
                                                    )
                                                } label: {
                                                    HStack(spacing: 3) {
                                                        Text(looksJson ? "Inspect JSON" : "View full value")
                                                            .font(.system(size: 11, weight: .semibold))
                                                        Image(systemName: "chevron.right")
                                                            .font(.system(size: 9, weight: .bold))
                                                    }
                                                    .foregroundStyle(palette.primary)
                                                }
                                                .buttonStyle(.plain)
                                            }
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .contextMenu {
                                        if !table.sensitive {
                                            Button("Inspect Full Value") {
                                                detailValueItem = PreferenceValueDetailItem(
                                                    storeName: table.name,
                                                    key: col,
                                                    value: rawVal
                                                )
                                            }
                                            Button("Copy Value") { AppTraceClipboard.copy(rawVal) }
                                            Button("Copy Key: Value") { AppTraceClipboard.copy("\(col): \(rawVal)") }
                                            Button("Edit Row") {
                                                editingItem = DbRowEditorItem(rowIndex: idx, initialValues: row)
                                            }
                                            Button("Delete Row", role: .destructive) {
                                                pagination.removeRow(at: idx)
                                                persistRows()
                                            }
                                        }
                                    }
                                }
                            }
                            .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
                            .onAppear {
                                if shouldPrefetchNextPage(
                                    lastVisibleIndex: visibleIdx,
                                    loadedCount: shown.count,
                                    hasMore: hasMore
                                ) {
                                    pagination.revealNextInMemory()
                                }
                            }
                        }

                        if hasMore {
                            Button {
                                pagination.revealNextInMemory()
                            } label: {
                                Text("Load More (\(filtered.count - shown.count) remaining)")
                                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                                    .foregroundStyle(palette.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .liquidGlassCard(cornerRadius: 10)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Text("Showing \(shown.count) of \(filtered.count) rows")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(palette.onSurfaceVariant)
                                .frame(maxWidth: .infinity, alignment: .center)
                                .padding(.top, 4)
                        }
                    }
                    .padding(16)
                }
                .liquidGlassShell()
            }
        }
        .sheet(item: $editingItem) { item in
            DbRowEditSheet(
                title: item.rowIndex == nil ? "Add Row" : "Edit Row \(item.rowIndex! + 1)",
                columns: table.effectiveColumns,
                initialValues: item.initialValues,
                canDelete: item.rowIndex != nil,
                onSave: { newValues in
                    if let idx = item.rowIndex {
                        pagination.updateRow(at: idx, with: newValues)
                    } else {
                        pagination.prependRow(newValues)
                    }
                    persistRows()
                    editingItem = nil
                },
                onDelete: {
                    if let idx = item.rowIndex {
                        pagination.removeRow(at: idx)
                        persistRows()
                    }
                    editingItem = nil
                }
            )
            .environment(\.appTracePalette, palette)
        }
        .sheet(item: $detailValueItem) { item in
            PreferenceValueDetailView(
                storeName: item.storeName,
                prefKey: item.key,
                prefValue: item.value
            )
            .environment(\.appTracePalette, palette)
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }
}

/// Dedicated full-screen drill-down for long or JSON DB/preference values.
/// Mirrors Android's `PreferenceValueDetailScreen` with search + match navigation + embedded multi-mode JSON viewer.
public struct PreferenceValueDetailView: View {
    public let storeName: String
    public let prefKey: String
    public let prefValue: String

    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var searchQuery = ""
    @State private var activeMatchIndex = 0
    @State private var showSearch = false

    public init(storeName: String, prefKey: String, prefValue: String) {
        self.storeName = storeName
        self.prefKey = prefKey
        self.prefValue = prefValue
    }

    private var lines: [String] {
        prefValue.components(separatedBy: "\n")
    }

    private var matchLineIndices: [Int] {
        let q = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !q.isEmpty else { return [] }
        return lines.enumerated().compactMap { idx, line in
            line.lowercased().contains(q) ? idx : nil
        }
    }

    private var looksJson: Bool {
        isLikelyJsonBody(prefValue)
    }

    public var body: some View {
        let matches = matchLineIndices
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: prefKey,
                subtitle: "\(storeName) · \(prefValue.utf8.count) B",
                palette: palette,
                compactTitle: true,
                leading: {
                    Button { dismiss() } label: {
                        Image(systemName: AppTraceSymbols.back)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 28, height: 32)
                    }
                },
                actions: {
                    if !looksJson {
                        Button {
                            showSearch.toggle()
                            if !showSearch { searchQuery = "" }
                        } label: {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(palette.headerForeground)
                                .frame(width: 30, height: 30)
                        }
                    }
                    Button {
                        AppTraceClipboard.copy(prefValue)
                    } label: {
                        Image(systemName: AppTraceSymbols.copy)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(palette.headerForeground)
                            .frame(width: 30, height: 30)
                    }
                }
            )

            if showSearch && !looksJson {
                HStack(spacing: 8) {
                    AppTraceSearchField(
                        text: $searchQuery,
                        placeholder: "Find in value…",
                        palette: palette
                    )
                    if !matches.isEmpty {
                        Text("\(min(activeMatchIndex, matches.count - 1) + 1)/\(matches.count)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(palette.onSurfaceVariant)
                        Button {
                            activeMatchIndex = (activeMatchIndex - 1 + matches.count) % matches.count
                        } label: {
                            Image(systemName: "chevron.up").font(.system(size: 12, weight: .semibold))
                        }
                        Button {
                            activeMatchIndex = (activeMatchIndex + 1) % matches.count
                        } label: {
                            Image(systemName: "chevron.down").font(.system(size: 12, weight: .semibold))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
            }

            if looksJson {
                ScrollView {
                    InteractiveJsonCard(
                        raw: prefValue,
                        sizeLabel: "\(prefValue.utf8.count) B",
                        showModePicker: true,
                        showScrollbar: true,
                        useMaxHeightCap: false,
                        onCopy: { AppTraceClipboard.copy($0) }
                    )
                    .padding(16)
                }
                .liquidGlassShell()
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(lines.enumerated()), id: \.offset) { idx, line in
                                let isMatch = matches.contains(idx)
                                let isActive = !matches.isEmpty && matches[min(activeMatchIndex, matches.count - 1)] == idx
                                HStack(alignment: .top, spacing: 8) {
                                    Text("\(idx + 1)")
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(palette.onSurfaceVariant.opacity(0.6))
                                        .frame(width: 34, alignment: .trailing)
                                    Text(line.isEmpty ? " " : line)
                                        .font(.system(size: 12, design: .monospaced))
                                        .foregroundStyle(isActive ? palette.onPrimary : palette.onSurface)
                                        .textSelection(.enabled)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 2)
                                .background(
                                    isActive ? palette.primary : (isMatch ? palette.warningSoft : Color.clear),
                                    in: RoundedRectangle(cornerRadius: 4)
                                )
                                .id(idx)
                            }
                        }
                        .padding(12)
                        .liquidGlassCard(cornerRadius: AppTraceChromeMetrics.cardCornerRadius)
                        .padding(16)
                    }
                    .liquidGlassShell()
                    .onChange(of: activeMatchIndex) { next in
                        guard matches.indices.contains(next) else { return }
                        withAnimation(.easeInOut(duration: 0.2)) {
                            proxy.scrollTo(matches[next], anchor: .center)
                        }
                    }
                }
            }
        }
        #if os(iOS)
        .toolbar(.hidden, for: .navigationBar)
        #endif
    }
}

private struct DbRowEditSheet: View {
    let title: String
    let columns: [String]
    let canDelete: Bool
    let onSave: ([String: String?]) -> Void
    let onDelete: () -> Void

    @Environment(\.appTracePalette) private var palette
    @Environment(\.dismiss) private var dismiss
    @State private var draftValues: [String: String]
    @State private var nullFlags: Set<String>

    init(
        title: String,
        columns: [String],
        initialValues: [String: String?],
        canDelete: Bool,
        onSave: @escaping ([String: String?]) -> Void,
        onDelete: @escaping () -> Void
    ) {
        self.title = title
        self.columns = columns
        self.canDelete = canDelete
        self.onSave = onSave
        self.onDelete = onDelete
        var values: [String: String] = [:]
        var nulls: Set<String> = []
        for col in columns {
            if let existing = initialValues[col], let str = existing {
                values[col] = str
            } else if initialValues.keys.contains(col) && initialValues[col] == nil {
                values[col] = ""
                nulls.insert(col)
            } else {
                values[col] = ""
            }
        }
        _draftValues = State(initialValue: values)
        _nullFlags = State(initialValue: nulls)
    }

    var body: some View {
        VStack(spacing: 0) {
            AppTraceTopBar(
                title: title,
                palette: palette,
                compactTitle: true,
                leading: {
                    Button("Cancel") { dismiss() }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.headerForeground)
                },
                actions: {
                    if canDelete {
                        Button(action: onDelete) {
                            Image(systemName: "trash")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(palette.headerForeground)
                                .frame(width: 32, height: 32)
                        }
                        .accessibilityLabel("Delete row")
                    }
                }
            )

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(columns, id: \.self) { col in
                        let isNull = nullFlags.contains(col)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(col)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.onSurface)
                                Spacer()
                                Toggle("NULL", isOn: Binding(
                                    get: { isNull },
                                    set: { next in
                                        if next { nullFlags.insert(col) } else { nullFlags.remove(col) }
                                    }
                                ))
                                .font(.system(size: 11, weight: .semibold))
                                .labelsHidden()
                                Text("NULL")
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(isNull ? palette.warning : palette.onSurfaceVariant)
                            }
                            if !isNull {
                                TextField("Value", text: Binding(
                                    get: { draftValues[col] ?? "" },
                                    set: { draftValues[col] = $0 }
                                ))
                                .font(.system(size: 13, design: .monospaced))
                                .foregroundStyle(palette.onSurface)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .background(palette.surfaceContainerLow.opacity(palette.isDark ? 0.6 : 0.72), in: RoundedRectangle(cornerRadius: 8))
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(palette.outlineVariant, lineWidth: 1))
                            }
                        }
                        .padding(12)
                        .liquidGlassCard(cornerRadius: 10)
                    }

                    CommonButton("Save Row") {
                        var result: [String: String?] = [:]
                        for col in columns {
                            result[col] = nullFlags.contains(col) ? nil : (draftValues[col] ?? "")
                        }
                        onSave(result)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .liquidGlassShell()
        }
    }
}
