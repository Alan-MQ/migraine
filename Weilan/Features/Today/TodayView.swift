import SwiftUI
import SwiftData

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<Attack> { $0.endedAt == nil }, sort: \Attack.startedAt, order: .reverse)
    private var activeAttacks: [Attack]
    @Query(sort: \Attack.startedAt, order: .reverse)
    private var allAttacks: [Attack]

    @State private var showingStartSheet = false
    @State private var showingBackfillSheet = false
    @State private var showingError = false
    @State private var errorMessage = ""

    private var activeAttack: Attack? { activeAttacks.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    weatherPlaceholder

                    if let activeAttack {
                        ActiveAttackCard(attack: activeAttack)
                    } else {
                        idleCard
                    }

                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
            }
            .background(WeilanStyle.background.ignoresSafeArea())
            .safeAreaInset(edge: .bottom) { actionBar }
            .sheet(isPresented: $showingStartSheet) {
                StartAttackSheet { draft in
                    createAttack(from: draft)
                }
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingBackfillSheet) {
                BackfillAttackSheet { startedAt, endedAt, draft in
                    try createBackfilledAttack(startedAt: startedAt, endedAt: endedAt, draft: draft)
                }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
            .alert("保存失败", isPresented: $showingError) {
                Button("知道了", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 4) {
                Text("微澜")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(Date.now, format: .dateTime.weekday(.wide).month().day())
                    .font(.subheadline)
                    .foregroundStyle(WeilanStyle.muted)
            }
            Spacer()
            Image(systemName: "waveform.path.ecg")
                .font(.title2)
                .foregroundStyle(WeilanStyle.primary)
        }
    }

    private var weatherPlaceholder: some View {
        WeilanCard {
            HStack {
                Image(systemName: "cloud.sun.fill")
                    .font(.title2)
                    .foregroundStyle(WeilanStyle.secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text("天气实况")
                        .font(.subheadline.weight(.semibold))
                    Text("天气功能将在后续版本加入")
                        .font(.caption)
                        .foregroundStyle(WeilanStyle.muted)
                }
                Spacer()
                Text("—")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(WeilanStyle.muted)
            }
        }
    }

    private var idleCard: some View {
        WeilanCard {
            VStack(alignment: .leading, spacing: 12) {
                Label("目前没有进行中的发作", systemImage: "checkmark.circle.fill")
                    .font(.headline)
                    .foregroundStyle(WeilanStyle.positive)
                Text("如果不舒服，记录下此刻的状态，之后更容易看清变化。")
                    .font(.subheadline)
                    .foregroundStyle(WeilanStyle.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var actionBar: some View {
        HStack(spacing: 12) {
            Button {
                showingBackfillSheet = true
            } label: {
                Label("补记发作", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WeilanStyle.secondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(WeilanStyle.elevatedCard, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(activeAttack != nil)

            Button {
                showingStartSheet = true
            } label: {
                Text(activeAttack == nil ? "立即记录" : "记录已在进行")
                    .font(.headline)
                    .foregroundStyle(WeilanStyle.background)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(activeAttack == nil ? WeilanStyle.primary : WeilanStyle.muted, in: RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(activeAttack != nil)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private func createAttack(from draft: EntryDraft) {
        guard activeAttack == nil else { return }
        let attack = Attack()
        let entry = AttackEntry(
            painLevel: draft.painLevel,
            symptoms: draft.symptoms,
            medicines: draft.medicines,
            triggers: draft.triggers
        )
        attack.entries.append(entry)
        modelContext.insert(attack)
        modelContext.insert(entry)
        do {
            try modelContext.save()
        } catch {
            errorMessage = error.localizedDescription
            showingError = true
        }
    }

    private func reportError(_ error: Error) {
        errorMessage = error.localizedDescription
        showingError = true
    }

    private func createBackfilledAttack(startedAt: Date, endedAt: Date, draft: EntryDraft) throws {
        guard activeAttack == nil else { throw AttackValidationError.activeAttackExists }
        guard endedAt > startedAt else { throw AttackValidationError.endBeforeStart }
        guard endedAt <= .now else { throw AttackValidationError.futureDate }
        let overlaps = allAttacks.contains { existing in
            let existingEnd = existing.endedAt ?? .now
            return startedAt < existingEnd && endedAt > existing.startedAt
        }
        guard !overlaps else { throw AttackValidationError.overlapsExisting }

        let attack = Attack(startedAt: startedAt, endedAt: endedAt)
        let entry = AttackEntry(
            recordedAt: startedAt,
            painLevel: draft.painLevel,
            symptoms: draft.symptoms,
            medicines: draft.medicines,
            triggers: draft.triggers
        )
        attack.entries.append(entry)
        modelContext.insert(attack)
        modelContext.insert(entry)
        try modelContext.save()
    }
}

private struct ActiveAttackCard: View {
    let attack: Attack
    @State private var showingDetail = false

    var body: some View {
        WeilanCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Label("正在发作", systemImage: "waveform.path.ecg")
                        .font(.headline)
                        .foregroundStyle(WeilanStyle.warning)
                    Spacer()
                    Text(DateFormatting.time.string(from: attack.startedAt))
                        .font(.caption)
                        .foregroundStyle(WeilanStyle.muted)
                }

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(DateFormatting.duration(context.date.timeIntervalSince(attack.startedAt)))
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }

                HStack(spacing: 10) {
                    Text("峰值疼痛 \(attack.peakPain)/5")
                        .font(.subheadline)
                        .foregroundStyle(WeilanStyle.secondary)
                    Spacer()
                    Button("打开详情") { showingDetail = true }
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WeilanStyle.primary)
                }
            }
        }
        .sheet(isPresented: $showingDetail) {
            NavigationStack {
                AttackDetailView(attack: attack)
            }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
    }
}

