import SwiftUI

struct EditAttackTimeSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var startedAt: Date
    @State private var endedAt: Date
    @State private var errorMessage: String?

    let onSave: (Date, Date) throws -> Void

    init(startedAt: Date, endedAt: Date, onSave: @escaping (Date, Date) throws -> Void) {
        _startedAt = State(initialValue: startedAt)
        _endedAt = State(initialValue: endedAt)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("开始", selection: $startedAt, in: ...Date.now)
                DatePicker("结束", selection: $endedAt, in: ...Date.now)

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(WeilanStyle.background)
            .navigationTitle("修正时间")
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
            try onSave(startedAt, endedAt)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

