import SwiftUI
import SwiftData
import Charts

struct TodayView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var weatherService = WeilanWeatherService()
    @Query(filter: #Predicate<Attack> { $0.endedAt == nil }, sort: \Attack.startedAt, order: .reverse)
    private var activeAttacks: [Attack]
    @Query(sort: \Attack.startedAt, order: .reverse)
    private var allAttacks: [Attack]
    @Query(sort: \WeatherSnapshot.sampledAt, order: .reverse)
    private var weatherSnapshots: [WeatherSnapshot]

    @State private var showingStartSheet = false
    @State private var showingBackfillSheet = false
    @State private var showingActiveDetail = false
    @State private var activeDetailAttack: Attack?
    @State private var showingError = false
    @State private var errorMessage = ""

    private var activeAttack: Attack? { activeAttacks.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    weatherCard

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
            .task {
                weatherService.start(using: modelContext)
            }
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
            .sheet(isPresented: $showingActiveDetail) {
                if let activeDetailAttack {
                    NavigationStack {
                        AttackDetailView(attack: activeDetailAttack)
                    }
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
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

    private var weatherCard: some View {
        WeilanCard(padding: 16) {
            VStack(alignment: .leading, spacing: 14) {
                HStack(alignment: .firstTextBaseline) {
                    Label("天气实况", systemImage: weatherService.reading.map { $0.symbolName } ?? "cloud.sun.fill")
                        .font(.headline)
                        .foregroundStyle(WeilanStyle.secondary)
                    Spacer()
                    if weatherService.isLoading {
                        ProgressView()
                            .controlSize(.small)
                    } else if let pressureChange {
                        Text(pressureChange <= 0 ? "气压下降 · 注意休息" : "气压上升")
                            .font(.caption)
                            .foregroundStyle(pressureChange <= 0 ? WeilanStyle.warning : WeilanStyle.positive)
                    } else {
                        Button("刷新") { weatherService.refresh() }
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(WeilanStyle.primary)
                    }
                }

                if let reading = weatherService.reading {
                    HStack(spacing: 0) {
                        weatherMetric(title: "气压", value: String(format: "%.0f", reading.pressureHPA), unit: "hPa", detail: pressureDeltaText)
                        Divider().frame(height: 48).overlay(WeilanStyle.elevatedCard)
                        weatherMetric(title: "湿度", value: String(format: "%.0f", reading.humidityPercent), unit: "%")
                        Divider().frame(height: 48).overlay(WeilanStyle.elevatedCard)
                        weatherMetric(title: "气温", value: String(format: "%.0f", reading.temperatureCelsius), unit: "°C")
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("过去 12 小时气压趋势")
                            .font(.caption)
                            .foregroundStyle(WeilanStyle.muted)
                        pressureChart
                    }
                } else {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(weatherService.errorMessage ?? "正在获取当前位置的天气")
                            .font(.subheadline)
                            .foregroundStyle(WeilanStyle.muted)
                            .lineLimit(3)
                        if weatherService.errorMessage != nil && !weatherService.isLoading {
                            Button("重新获取天气") { weatherService.refresh() }
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(WeilanStyle.primary)
                        }
                    }
                }
            }
        }
    }

    private func weatherMetric(title: String, value: String, unit: String, detail: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption)
                .foregroundStyle(WeilanStyle.muted)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(WeilanStyle.muted)
            }
            if let detail {
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(WeilanStyle.warning)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }

    private var pressureSnapshots: [WeatherSnapshot] {
        let cutoff = Date.now.addingTimeInterval(-12 * 60 * 60)
        return weatherSnapshots
            .filter { $0.sampledAt >= cutoff }
            .sorted { $0.sampledAt < $1.sampledAt }
    }

    private var pressureChange: Double? {
        guard let latest = weatherService.reading else { return nil }
        let cutoff = latest.sampledAt.addingTimeInterval(-6 * 60 * 60)
        guard let older = weatherSnapshots
            .filter({ $0.sampledAt <= cutoff })
            .max(by: { $0.sampledAt < $1.sampledAt }) else { return nil }
        return latest.pressureHPA - older.pressureHPA
    }

    private var pressureDeltaText: String? {
        guard let pressureChange else { return nil }
        let arrow = pressureChange <= 0 ? "↓" : "↑"
        return "\(arrow) \(String(format: "%.1f", abs(pressureChange))) hPa（6小时）"
    }

    @ViewBuilder
    private var pressureChart: some View {
        if pressureSnapshots.count >= 2 {
            Chart(pressureSnapshots) { snapshot in
                LineMark(
                    x: .value("时间", snapshot.sampledAt),
                    y: .value("气压", snapshot.pressureHPA)
                )
                .foregroundStyle(WeilanStyle.warning)
                .interpolationMethod(.catmullRom)
                PointMark(
                    x: .value("时间", snapshot.sampledAt),
                    y: .value("气压", snapshot.pressureHPA)
                )
                .foregroundStyle(WeilanStyle.warning)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 52)
            .padding(.horizontal, 4)
            .background(WeilanStyle.background, in: RoundedRectangle(cornerRadius: 8))
        } else {
            Text("天气数据会在打开 App 时逐步积累")
                .font(.caption2)
                .foregroundStyle(WeilanStyle.muted)
                .frame(maxWidth: .infinity, minHeight: 52, alignment: .center)
                .background(WeilanStyle.background, in: RoundedRectangle(cornerRadius: 8))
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
        VStack(alignment: .trailing, spacing: 10) {
            Button {
                showingBackfillSheet = true
            } label: {
                Label("补记发作", systemImage: "calendar.badge.plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(WeilanStyle.secondary)
                    .padding(.horizontal, 14)
                    .frame(height: 38)
                    .background(WeilanStyle.elevatedCard, in: Capsule())
            }
            .buttonStyle(.plain)

            if let activeAttack {
                Button {
                    activeDetailAttack = activeAttack
                    showingActiveDetail = true
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.title3)
                            .foregroundStyle(WeilanStyle.primary)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text("正在发作")
                                    .font(.headline)
                                TimelineView(.periodic(from: .now, by: 1)) { context in
                                    Text(DateFormatting.duration(context.date.timeIntervalSince(activeAttack.startedAt)))
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(WeilanStyle.secondary)
                                }
                            }
                            Text("点击进入更新记录或完成本次发作")
                                .font(.caption)
                                .foregroundStyle(WeilanStyle.muted)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .foregroundStyle(WeilanStyle.secondary)
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
                    .background(WeilanStyle.elevatedCard, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            } else {
                Button {
                    showingStartSheet = true
                } label: {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("立即记录")
                                .font(.title3.weight(.bold))
                            Text("记录疼痛等级、药物和诱因，开始发作计时")
                                .font(.caption)
                                .foregroundStyle(WeilanStyle.secondary)
                        }
                        Spacer()
                        Image(systemName: "plus")
                            .font(.title3.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .foregroundStyle(WeilanStyle.secondary)
                            .background(WeilanStyle.elevatedCard, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
                    .background(WeilanStyle.primary.opacity(0.28), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(WeilanStyle.primary.opacity(0.55), lineWidth: 1)
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(WeilanStyle.background)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(WeilanStyle.elevatedCard)
                .frame(height: 1)
        }
        .onChange(of: showingActiveDetail) { _, isPresented in
            if !isPresented {
                activeDetailAttack = nil
            }
        }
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

