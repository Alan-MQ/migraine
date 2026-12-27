import SwiftUI
import SwiftData

struct HistoryView: View {
    @Query(sort: \Attack.startedAt, order: .reverse) private var attacks: [Attack]

    var body: some View {
        NavigationStack {
            Group {
                if attacks.isEmpty {
                    ContentUnavailableView {
                        Label("还没有记录", systemImage: "clock.arrow.circlepath")
                    } description: {
                        Text("完成一次发作记录后，它会出现在这里。")
                    }
                } else {
                    List {
                        ForEach(groupedAttacks, id: \.key) { group in
                            Section(group.key) {
                                ForEach(group.value, id: \.id) { attack in
                                    NavigationLink {
                                        AttackDetailView(attack: attack)
                                    } label: {
                                        AttackRow(attack: attack)
                                    }
                                    .listRowBackground(WeilanStyle.card)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("历史")
            .background(WeilanStyle.background)
            .scrollContentBackground(.hidden)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    if let exportText {
                        ShareLink(item: exportText, subject: Text("微澜记录"), message: Text("这份文件包含偏头痛健康记录。")) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    }
                }
            }
        }
    }

    private var exportText: String? {
        try? ExportService.json(for: attacks)
    }

    private var groupedAttacks: [(key: String, value: [Attack])] {
        let grouped = Dictionary(grouping: attacks) { DateFormatting.relativeDay($0.startedAt) }
        return grouped.sorted { lhs, rhs in
            guard let left = lhs.value.first?.startedAt, let right = rhs.value.first?.startedAt else { return false }
            return left > right
        }
    }
}

private struct AttackRow: View {
    let attack: Attack

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 3) {
                Text(DateFormatting.time.string(from: attack.startedAt))
                    .font(.subheadline.weight(.semibold))
                Text(attack.endedAt == nil ? "进行中" : DateFormatting.duration(attack.duration))
                    .font(.caption)
                    .foregroundStyle(attack.endedAt == nil ? WeilanStyle.warning : WeilanStyle.muted)
            }
            .frame(width: 68, alignment: .leading)

            VStack(alignment: .leading, spacing: 6) {
                Text("疼痛峰值 \(attack.peakPain)/5")
                    .font(.headline)
                if let latest = attack.latestEntry {
                    let tags = Array((latest.symptoms + latest.medicines + latest.triggers).prefix(3))
                    if !tags.isEmpty {
                        Text(tags.joined(separator: " · "))
                            .font(.caption)
                            .foregroundStyle(WeilanStyle.muted)
                            .lineLimit(1)
                    }
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(WeilanStyle.muted)
        }
        .padding(.vertical, 5)
        .contentShape(Rectangle())
    }
}

