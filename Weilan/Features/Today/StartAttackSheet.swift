import SwiftUI

struct StartAttackSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft = EntryDraft()
    let onSave: (EntryDraft) -> Void

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("此刻的疼痛程度")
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

                Section {
                    Text("开始后可以随时回到详情，更新疼痛和其他信息。")
                        .font(.footnote)
                        .foregroundStyle(WeilanStyle.muted)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(WeilanStyle.background)
            .navigationTitle("开始记录")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("开始") {
                        onSave(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

