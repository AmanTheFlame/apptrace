import SwiftUI

/// Reusable top-level Scaffold matching the AppTrace shell for iOS SwiftUI.
public struct CommonSwiftUIScaffold<Content: View, Actions: View>: View {
    let title: String
    let subtitle: String?
    let isLoading: BooleanLiteralType
    let actions: Actions
    let content: Content

    public init(
        title: String,
        subtitle: String? = nil,
        isLoading: BooleanLiteralType = false,
        @ViewBuilder actions: () -> Actions = { EmptyView() },
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.isLoading = isLoading
        self.actions = actions()
        self.content = content()
    }

    public var body: some View {
        VStack(spacing: 0) {
            if isLoading {
                ProgressView()
                    .progressViewStyle(.linear)
                    .tint(AppTraceSwiftUITheme.primary)
                    .frame(height: 3)
            }
            content
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                actions
            }
        }
    }
}
