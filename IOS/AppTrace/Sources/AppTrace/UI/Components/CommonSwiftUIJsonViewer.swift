import SwiftUI

public struct CommonSwiftUIJsonViewer: View {
    let jsonString: String
    @State private var viewMode: Int = 0 // 0 = Tree, 1 = Raw Text

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Picker("View Mode", selection: $viewMode) {
                Text("Tree").tag(0)
                Text("Raw Text").tag(1)
            }
            .pickerStyle(SegmentedPickerStyle())

            if viewMode == 0 {
                ScrollView {
                    Text(jsonString)
                        .font(.caption.monospaced())
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            } else {
                ScrollView {
                    Text(jsonString)
                        .font(.caption.monospaced())
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color(.tertiarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }
}
