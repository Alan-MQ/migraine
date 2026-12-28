import SwiftUI
import SwiftData

struct AttackDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var attack: Attack
    @Query(sort: \Attack.startedAt, order: .reverse)
    private var allAttacks: [Attack]

    @State private var showingUpdateSheet = false
    @State private var showingEditTimeSheet = false
    @State private var showingDeleteConfirmation = false
    @State private var showingError = false
    @State private var errorMessage = ""

    init(attack: Attack) {
        _attack = Bindable(wrappedValue: attack)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                summary
                entries

                Button {
                    showingUpdateSheet = true
                } label: {
                    Label("更新这次发作", systemImage: "square.and.pencil")
                        .font(.headline)
                        .foregroundStyle(WeilanStyle.background)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(WeilanStyle.primary, in: RoundedRectangle(cornerRadius: 15))
                }
                .buttonStyle(.plain)
                .disabled(attack.latestEntry == nil)

                if attack.isActive {
                    Button {
                        finishAttack()
                    } label: {
                        Label("完成这次发作", systemImage: "checkmark.circle.fill")
                            .font(.headline)
                            .foregroundStyle(WeilanStyle.background)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(WeilanStyle.positive, in: RoundedRectangle(cornerRadius: 15))
                    }
                    .buttonStyle(.plain)
                }

                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Text("删除这次记录")
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .buttonStyle(.bordered)
            }
            .padding(20)
        }
        .background(WeilanStyle.background.ignoresSafeArea())
        .navigationTitle("发作详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if !attack.entries.isEmpty {
                        Button("更新记录") { showingUpdateSheet = true }
                    }
                    if let endedAt = attack.endedAt {
                        Button("修正时间") { showingEditTimeSheet = true }
                            .disabled(endedAt > .now)
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingUpdateSheet) {
            if let latest = attack.latestEntry {
                UpdateAttackSheet(entry: latest) { draft in
                    appendEntry(draft)
                    showingUpdateSheet = false
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showingEditTimeSheet) {
            if let endedAt = attack.endedAt {
                EditAttackTimeSheet(startedAt: attack.startedAt, endedAt: endedAt) { startedAt, endedAt in
                    try updateAttackTime(startedAt: startedAt, endedAt: endedAt)
                }
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
            }
        }
        .confirmationDialog("删除这次发作？", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
            Button("删除", role: .destructive) {
                modelContext.delete(attack)
                do {
                    try modelContext.save()
                    dismiss()
                } catch {
                    reportError(error)
                }
            }
            Button("取消", role: .cancel) { }
        }
        .alert("操作失败", isPresented: $showingError) {
            Button("知道了", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }

    private var summary: some View {
        WeilanCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(DateFormatting.relativeDay(attack.startedAt))
                        .font(.title3.weight(.bold))
                    Spacer()
                    Text(attack.isActive ? "进行中" : "已完成")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(attack.isActive ? WeilanStyle.warning : WeilanStyle.positive)
                }
                Divider().overlay(WeilanStyle.elevatedCard)
                detailLine("开始", value: DateFormatting.full.string(from: attack.startedAt))
                if let endedAt = attack.endedAt {
                    detailLine("结束", value: DateFormatting.full.string(from: endedAt))
                    detailLine("持续", value: DateFormatting.duration(attack.duration))
                }
                        detailLine("峰值疼痛", value: "\(attack.peakPain)/5")
            }
        }
    }

    private var entries: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("记录变化")
                .font(.headline)
                .padding(.horizontal, 4)
            ForEach(attack.entries.sorted { $0.recordedAt < $1.recordedAt }, id: \.id) { entry in
                WeilanCard(padding: 14) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(DateFormatting.time.string(from: entry.recordedAt))
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("疼痛 \(entry.painLevel)/5")
                                .foregroundStyle(WeilanStyle.primary)
                        }
                        let tags = entry.symptoms + entry.medicines + entry.triggers
                        if !tags.isEmpty {
                            Text(tags.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(WeilanStyle.muted)
                        }
                    }
                }
            }
        }
    }

    private func detailLine(_ title: String, value: String) -> some View {
        HStack {
            Text(title).foregroundStyle(WeilanStyle.muted)
            Spacer()
            Text(value).foregroundStyle(WeilanStyle.secondary)
        }
        .font(.subheadline)
    }

    private func appendEntry(_ draft: EntryDraft) {
        let entry = AttackEntry(
            painLevel: draft.painLevel,
            symptoms: draft.symptoms,
            medicines: draft.medicines,
            triggers: draft.triggers
        )
        attack.entries.append(entry)
        modelContext.insert(entry)
        do {
            try modelContext.save()
        } catch {
            reportError(error)
        }
    }

    private func finishAttack() {
        attack.endedAt = .now
        do {
            try modelContext.save()
            dismiss()
        } catch {
            reportError(error)
        }
    }

    private func updateAttackTime(startedAt: Date, endedAt: Date) throws {
        guard endedAt > startedAt else { throw AttackValidationError.endBeforeStart }
        guard endedAt <= .now else { throw AttackValidationError.futureDate }
        let overlaps = allAttacks.contains { existing in
            guard existing.id != attack.id else { return false }
            let existingEnd = existing.endedAt ?? .now
            return startedAt < existingEnd && endedAt > existing.startedAt
        }
        guard !overlaps else { throw AttackValidationError.overlapsExisting }
        attack.startedAt = startedAt
        attack.endedAt = endedAt
        try modelContext.save()
    }

    private func reportError(_ error: Error) {
        errorMessage = error.localizedDescription
        showingError = true
    }
}

