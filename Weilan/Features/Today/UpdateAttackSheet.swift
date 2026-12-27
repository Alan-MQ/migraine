import SwiftUI

struct UpdateAttackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: EntryDraft
    let onSave: (EntryDraft) -> Void

    init(entry: AttackEntry, onSave: @escaping (EntryDraft) -> Void) {
        _draft = State(initialValue: EntryDraft(
            painLevel: entry.painLevel,
            symptoms: entry.symptoms,
            medicines: entry.medicines,
            triggers: entry.triggers
        ))
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("现在的疼痛程度")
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
            }
            .scrollContentBackground(.hidden)
            .background(WeilanStyle.background)
            .navigationTitle("更新记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        onSave(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

