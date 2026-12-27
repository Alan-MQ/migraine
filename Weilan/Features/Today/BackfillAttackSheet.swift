import SwiftUI

struct BackfillAttackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt: Date
    @State private var endedAt: Date
    @State private var draft = EntryDraft()
    @State private var errorMessage: String?

    let onSave: (Date, Date, EntryDraft) throws -> Void

    init(onSave: @escaping (Date, Date, EntryDraft) throws -> Void) {
        let end = Date.now
        _startedAt = State(initialValue: end.addingTimeInterval(-60 * 60))
        _endedAt = State(initialValue: end)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("发作时间") {
                    DatePicker("开始", selection: $startedAt, in: ...Date.now)
                    DatePicker("结束", selection: $endedAt, in: ...Date.now)
                }

                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("当时的疼痛程度")
                            .font(.headline)
                        PainSelector(selection: $draft.painLevel)
                    }
                    .listRowBackground(Color.clear)
                }

                Section("可选记录") {
                    TagField(title: "症状", placeholder: "例如：畏光", tags: $draft.symptoms)
                    TagField(title: "药物", placeholder: "例如：布洛芬", tags: $draft.medicines)
                    TagField(title: "诱因", placeholder: "例如：熬夜", tags: $draft.triggers)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(WeilanStyle.background)
            .navigationTitle("补记发作")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private func save() {
        do {
            try onSave(startedAt, endedAt, draft)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

