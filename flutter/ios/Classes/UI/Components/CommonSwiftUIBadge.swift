import SwiftUI

public struct CommonSwiftUIBadge: View {
    let text: String
    let color: Color
    let backgroundColor: Color

    public init(text: String, color: Color, backgroundColor: Color? = nil) {
        self.text = text
        self.color = color
        self.backgroundColor = backgroundColor ?? color.opacity(0.15)
    }

    public var body: some View {
        Text(text)
            .font(.caption2.bold().monospaced())
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 3)
            .background(backgroundColor)
            .clipShape(RoundedRectangle(cornerRadius: 6))
    }
}
