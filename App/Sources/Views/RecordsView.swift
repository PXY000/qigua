import SwiftUI
import QiguaCore
import LifaCore

struct RecordsView: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("卦例").font(.serif(30, weight: .bold)).foregroundStyle(Ink.text(scheme))
                        Text("每一课都连时刻、三宫、结论与应期一起存档；事后回来标记结果，久了就是你自己的验课记录。")
                            .font(.system(size: 13))
                            .foregroundStyle(Ink.secondaryText(scheme))
                    }
                    .padding(.top, 4)

                    statsCard

                    if state.records.isEmpty {
                        Text("还没有卦例。去「起课」起第一课。")
                            .font(.system(size: 13))
                            .foregroundStyle(Ink.secondaryText(scheme))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 30)
                    } else {
                        ForEach(state.records) { record in
                            RecordCard(record: record)
                        }
                    }

                    Text("一事不二占。同一件事反复起课，卦气反覆，参考价值反而下降。\n卦例只存在本机，不上传。")
                        .font(.system(size: 11))
                        .lineSpacing(3)
                        .foregroundStyle(.tertiary)
                        .padding(.top, 8)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var statsCard: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 2) {
                Text("\(state.records.count)")
                    .font(.system(size: 26, weight: .semibold, design: .rounded))
                    .foregroundStyle(Ink.text(scheme))
                Text("课").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Divider().frame(height: 26)
            stat("已验", "\(state.verifiedCount)", Ink.text(scheme))
            stat("应验", "\(state.hitCount)", Ink.good)
            stat("未应", "\(state.verifiedCount - state.hitCount)", Ink.bad)
            stat("应验率", "\(state.hitRate)%", Ink.cinnabar)
            Spacer(minLength: 0)
        }
        .padding(16)
        .glassSurface()
    }

    private func stat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 3) {
            Text(label).font(.system(size: 10)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 15, weight: .semibold)).foregroundStyle(color).monospacedDigit()
        }
    }
}

private struct RecordCard: View {
    let record: ReadingRecord
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if let r = record.reading() {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(record.question)
                        .font(.serif(14))
                        .foregroundStyle(Ink.text(scheme))
                    Spacer(minLength: 6)
                    if record.method == .coins {
                        Text("手摇")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Ink.cinnabar)
                            .padding(.horizontal, 7).padding(.vertical, 2)
                            .background(Ink.cinnabar.opacity(0.12), in: Capsule())
                    }
                }

                HStack {
                    Text(record.instant.formatted(.dateTime.year().month().day().hour().minute()))
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                    Text("· \(r.moment.lunar.monthName)\(r.moment.lunar.dayName) · \(r.moment.hourBranchName)时")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(statusText)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(statusColor)
                }

                HStack(spacing: 6) {
                    gongPill(r.xiaoliuren.monthIndex)
                    gongPill(r.xiaoliuren.dayIndex)
                    gongPill(r.xiaoliuren.hourIndex)
                    Spacer()
                    Text(r.fusion.verdict)
                        .font(.serif(16, weight: .semibold))
                        .foregroundStyle(Ink.verdictColor(r.fusion.verdict))
                }

                // 与解读页同一套口径：应期支 + 最近的一个应日
                Text("应期支 \(recordAnchor(r).branchName) · 近应 \(recordAnchor(r).dayShort)")
                    .font(.system(size: 11.5))
                    .foregroundStyle(Ink.cinnabar.opacity(0.9))

                HStack(spacing: 8) {
                    markButton("应验了", "yes", Ink.good)
                    markButton("没应验", "no", Ink.bad)
                    markButton("还没结果", "wait", Ink.secondaryText(scheme))
                }

                NavigationLink {
                    RecordReadingPage(record: record)
                } label: {
                    HStack(spacing: 4) {
                        Text("看当时这一卦")
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(Ink.cinnabar)
                    .frame(maxWidth: .infinity)
                    .frame(height: 32)
                    .background(Ink.cinnabar.opacity(0.10), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("record.open")
            }
            .padding(16)
            .glassSurface()
            .contextMenu {
                Button(role: .destructive) { state.deleteRecord(record.id) } label: {
                    Label("删除这一课", systemImage: "trash")
                }
            }
        }
    }

    private func gongPill(_ index: Int) -> some View {
        Text(record.palace(index).name)
            .font(.serif(12.5, weight: .semibold))
            .foregroundStyle(Ink.palaceColor(index))
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(Ink.palaceColor(index).opacity(0.14), in: Capsule())
    }

    private func markButton(_ title: String, _ value: String, _ color: Color) -> some View {
        let on = record.status == value
        return Button {
            state.setStatus(value, for: record.id)
        } label: {
            Text(title)
                .font(.system(size: 12, weight: on ? .semibold : .regular))
                .foregroundStyle(on ? color : Ink.secondaryText(scheme))
                .frame(maxWidth: .infinity)
                .frame(height: 32)
                .background(on ? color.opacity(0.16) : .white.opacity(scheme == .dark ? 0.05 : 0.45),
                            in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var statusText: String {
        switch record.status {
        case "yes": return "已应验"
        case "no": return "未应验"
        default: return "待验证"
        }
    }

    private var statusColor: Color {
        switch record.status {
        case "yes": return Ink.good
        case "no": return Ink.bad
        default: return .secondary
        }
    }

    /// 卦例只有「起课那一刻」的信息，命盘按当前的生辰兜底；没有生辰就只给日/月/年
    private func recordAnchor(_ r: QiguaReading) -> TimingAnchor {
        TimingAnchor.make(reading: r, natal: state.natal)
    }
}

/// 卦例回看：与起课页同一套解读排版。已有过的那份解读直接读本机缓存，不再重新生成。
private struct RecordReadingPage: View {
    let record: ReadingRecord
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(record.question.isEmpty ? "这一课没写所问" : record.question)
                        .font(.serif(19, weight: .semibold))
                        .foregroundStyle(Ink.text(scheme))
                    Text("\(record.instant.formatted(.dateTime.year().month().day().hour().minute())) 起课 · 存档只在本机")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .padding(.top, 4)

                if let reading = record.reading() {
                    ReadingView(reading: reading, question: record.question)
                } else {
                    Text("这一课的存档读不出来了。")
                        .font(.system(size: 13))
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 48)
        }
        .scrollIndicators(.hidden)
        .background(Ink.paper(scheme).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}
