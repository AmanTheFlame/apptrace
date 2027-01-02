import Foundation

/// Returns `true` when a scrollable list should automatically load the next page.
/// Mirrors Android's `shouldPrefetchNextPage`: with default 100-item page size and
/// 50-item prefetch threshold, scrolling to index 50 of 100 (or 150 of 200) triggers
/// the next page load. For smaller loaded counts, triggers halfway through loaded items.
public func shouldPrefetchNextPage(
    lastVisibleIndex: Int,
    loadedCount: Int,
    hasMore: Bool,
    prefetchThreshold: Int = AppTraceConstants.defaultPagePrefetchThreshold
) -> Bool {
    guard hasMore, loadedCount > 0 else { return false }
    let effectiveThreshold = min(max(0, prefetchThreshold), loadedCount / 2)
    let triggerIndex = max(0, loadedCount - effectiveThreshold)
    return lastVisibleIndex >= triggerIndex
}
