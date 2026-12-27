import SwiftUI

enum WeilanStyle {
    static let background = Color(red: 0.11, green: 0.11, blue: 0.13)
    static let card = Color(red: 0.08, green: 0.08, blue: 0.10)
    static let elevatedCard = Color(red: 0.14, green: 0.13, blue: 0.17)
    static let primary = Color(red: 0.74, green: 0.65, blue: 0.96)
    static let secondary = Color(red: 0.78, green: 0.73, blue: 0.88)
    static let muted = Color(red: 0.60, green: 0.58, blue: 0.66)
    static let positive = Color(red: 0.42, green: 0.82, blue: 0.62)
    static let warning = Color(red: 0.96, green: 0.64, blue: 0.34)
}

struct WeilanCard<Content: View>: View {
    let padding: CGFloat
    let content: Content

    init(padding: CGFloat = 16, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(WeilanStyle.card, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct PainSelector: View {
    @Binding var selection: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...5, id: \.self) { level in
                Button {
                    selection = level
                } label: {
                    Text("\(level)")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .foregroundStyle(selection == level ? WeilanStyle.background : WeilanStyle.secondary)
                        .background(selection == level ? WeilanStyle.primary : WeilanStyle.elevatedCard, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct TagField: View {
    let title: String
    let placeholder: String
    @Binding var tags: [String]
    @State private var draft = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(WeilanStyle.secondary)

            HStack(spacing: 8) {
                TextField(placeholder, text: $draft)
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .onSubmit(addDraft)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(WeilanStyle.elevatedCard, in: RoundedRectangle(cornerRadius: 10))

                Button(action: addDraft) {
                    Image(systemName: "plus")
                        .frame(width: 40, height: 40)
                        .foregroundStyle(WeilanStyle.background)
                        .background(WeilanStyle.primary, in: RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }

            if !tags.isEmpty {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 8)], alignment: .leading, spacing: 8) {
                    ForEach(tags, id: \.self) { tag in
                        HStack(spacing: 5) {
                            Text(tag).lineLimit(1)
                            Button { tags.removeAll { $0 == tag } } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.caption)
                            }
                            .buttonStyle(.plain)
                        }
                        .font(.caption)
                        .foregroundStyle(WeilanStyle.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(WeilanStyle.elevatedCard, in: Capsule())
                    }
                }
            }
        }
    }

    private func addDraft() {
        let value = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return }
        let newValues = value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        for item in newValues where !tags.contains(item) { tags.append(item) }
        draft = ""
    }
}

