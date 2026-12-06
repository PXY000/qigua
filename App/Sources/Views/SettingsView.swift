import SwiftUI
import QiguaCore

// MARK: - 目录页

struct SettingsView: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme
    @State private var path: [SettingsPage] = []

    enum SettingsPage: String, Hashable, CaseIterable {
        case interpretation, rules, knowledge, about
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("设置").font(.serif(30, weight: .bold)).foregroundStyle(Ink.text(scheme))
                        Text("解读文案可以完全离线生成，也可以接上你自己的大模型。")
                            .font(.system(size: 13))
                            .foregroundStyle(Ink.secondaryText(scheme))
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 4)

                    SettingsRow(title: "解读来源", summary: "模型怎么参与、隐私边界",
                                value: state.aiConfig.ready ? "已接入" : "离线模板",
                                systemImage: "sparkles", identifier: "row.interpretation") {
                        path.append(.interpretation)
                    }
                    SettingsRow(title: "起课规则", summary: "掌诀宫数、换日、闰月、时区",
                                value: state.ruleset == .nine ? "九宫" : "六宫", systemImage: "circle.hexagongrid",
                                identifier: "row.rules") {
                        path.append(.rules)
                    }
                    SettingsRow(title: "断语知识库", summary: "三法与外部知识来源",
                                value: "三法已启用", systemImage: "books.vertical", identifier: "row.knowledge") {
                        path.append(.knowledge)
                    }
                    SettingsRow(title: "关于", summary: "算法核验、体系口径与免责声明",
                                value: "v1.0", systemImage: "info.circle", identifier: "row.about") {
                        path.append(.about)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 40)
            }
            .scrollIndicators(.hidden)
            .background(Ink.paper(scheme).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                #if DEBUG
                // 调试用：-settings interpretation 直接进某个子页，便于自动化截图核对
                let args = ProcessInfo.processInfo.arguments
                if let i = args.firstIndex(of: "-settings"), i + 1 < args.count,
                   let page = SettingsPage(rawValue: args[i + 1]), path.isEmpty {
                    path.append(page)
                }
                #endif
            }
            .navigationDestination(for: SettingsPage.self) { page in
                switch page {
                case .interpretation: InterpretationSettings()
                case .rules: RulesSettings()
                case .knowledge: KnowledgeSettings()
                case .about: AboutSettings()
                }
            }
            .onAppear {
                #if DEBUG
                // 调试用：-settings <页名> 直接打开某个子页，便于自动化截图
                let args = ProcessInfo.processInfo.arguments
                if let i = args.firstIndex(of: "-settings"), i + 1 < args.count,
                   let page = SettingsPage(rawValue: args[i + 1]), path.isEmpty {
                    path = [page]
                }
                #endif
            }
        }
        .tint(Ink.cinnabar)
    }
}

/// 目录行：一行一项，点进去看细节
private struct SettingsRow: View {
    let title: String
    let summary: String
    let value: String
    let systemImage: String
    let identifier: String
    let action: () -> Void

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Ink.cinnabar)
                    .frame(width: 26)

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Ink.text(scheme))
                    Text(summary)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Ink.secondaryText(scheme))
                }

                Spacer(minLength: 8)

                Text(value)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Ink.secondaryText(scheme))
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            // 让整块卡片都可点：不然只有中间一条文字能触发，点卡片上下边缘没反应
            .contentShape(RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .glassSurface()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }
}

// MARK: - 详情页的通用外壳

private struct DetailScaffold<Content: View>: View {
    let title: String
    let identifier: String
    let caption: String
    @ViewBuilder var content: () -> Content

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title).font(.serif(28, weight: .bold)).foregroundStyle(Ink.text(scheme))
                    Text(caption)
                        .font(.system(size: 13))
                        .lineSpacing(3)
                        .foregroundStyle(Ink.secondaryText(scheme))
                }
                .padding(.top, 4)

                content()
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 40)
        }
        .scrollIndicators(.hidden)
        .background(Ink.paper(scheme).ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .accessibilityIdentifier(identifier)
    }
}

private struct Card<Content: View>: View {
    @ViewBuilder var content: () -> Content
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content() }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassSurface()
    }
}

private struct InfoRow: View {
    let title: String
    let subtitle: String
    let tag: String
    let tagColor: Color
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13.5)).foregroundStyle(Ink.text(scheme))
                Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Text(tag)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(tagColor)
                .padding(.horizontal, 8).padding(.vertical, 3)
                .background(tagColor.opacity(0.14), in: Capsule())
        }
        .padding(.vertical, 10)
    }
}

// MARK: - 解读来源

private struct InterpretationSettings: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme

    @State private var draft: AIConfig = .load()
    @State private var probe: ProbeState = .idle
    @State private var showKey = false
    /// 还没点保存的输入，切到别家再切回来不丢
    @State private var unsavedKeys: [String: String] = [:]
    /// Key 没能写进钥匙串（未签名的构建）
    @State private var keyWarning: String?

    enum ProbeState: Equatable {
        case idle, busy, ok
        case failed(String)
    }

    var body: some View {
        DetailScaffold(title: "解读来源", identifier: "detail.interpretation",
                       caption: "结论一律由本机算法算定。模型只把已经算好的结论写成白话，不改吉凶、不改应期，也不参与起卦；没接上模型时用离线模板。") {
            Card {
                InfoRow(title: "离线模板", subtitle: "内置断语库，不联网也能用；起课与判语永远是本机算的",
                        tag: "始终可用", tagColor: Ink.good)
            }

            Card {
                VStack(alignment: .leading, spacing: 12) {
                    Text("自带 API Key")
                        .font(.system(size: 13.5, weight: .semibold))
                        .foregroundStyle(Ink.text(scheme))
                    Text("请求由这台手机直发你选的服务商，不经过我们的服务器。Key 存在本机 Keychain，本机专属、不随备份迁移。")
                        .font(.system(size: 11.5))
                        .lineSpacing(4)
                        .foregroundStyle(Ink.secondaryText(scheme))
                        .fixedSize(horizontal: false, vertical: true)

                    Picker("服务商", selection: $draft.providerID) {
                        ForEach(AIProvider.all) { p in
                            Text(p.name).tag(p.id)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(Ink.cinnabar)
                    .accessibilityIdentifier("settings.provider")
                    .onChange(of: draft.providerID) { old, id in apply(preset: id, from: old) }

                    field("接口地址", text: $draft.baseURL,
                          hint: "到 /v1 为止即可，例如 https://api.deepseek.com/v1")
                    field("模型", text: $draft.model, keyboard: .asciiCapable,
                          hint: "填服务商的模型名，例如 deepseek-chat")

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 0) {
                            Group {
                                if showKey {
                                    TextField("API Key", text: $draft.apiKey)
                                } else {
                                    SecureField("API Key", text: $draft.apiKey)
                                }
                            }
                            .font(.system(size: 13))
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .accessibilityIdentifier("settings.apiKey")

                            Button {
                                showKey.toggle()
                            } label: {
                                Image(systemName: showKey ? "eye.slash" : "eye")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Ink.secondaryText(scheme))
                                    .frame(width: 40, height: 42)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(showKey ? "隐藏 Key" : "显示 Key")
                            .accessibilityIdentifier("settings.toggleKey")
                        }
                        .padding(.leading, 12)
                        .frame(height: 42)
                        .background(.white.opacity(scheme == .dark ? 0.06 : 0.5),
                                    in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
                        Text("只写在这台手机的 Keychain 里，不会同步、不会上传。")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.tertiary)
                    }

                    if let url = draft.endpoint {
                        Text("实际请求：\(url.absoluteString)")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                    }

                    HStack(spacing: 10) {
                        Button {
                            state.setAIConfig(draft)
                            unsavedKeys[draft.providerID] = nil
                            keyWarning = state.aiKeyWarning
                            runProbe()
                        } label: {
                            Text(probe == .busy ? "连接中…" : "保存并试连")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 42)
                                .background(draft.ready ? Ink.cinnabar : Ink.cinnabar.opacity(0.35),
                                            in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .disabled(!draft.ready || probe == .busy)
                        .accessibilityIdentifier("settings.saveAI")

                        if state.aiConfig.apiKey.isEmpty == false {
                            Button(role: .destructive) {
                                var cleared = draft
                                cleared.apiKey = ""
                                draft = cleared
                                unsavedKeys[draft.providerID] = nil
                                state.setAIConfig(cleared)
                                keyWarning = state.aiKeyWarning
                                probe = .idle
                            } label: {
                                Text("清除 Key")
                                    .font(.system(size: 13))
                                    .frame(height: 42)
                                    .padding(.horizontal, 14)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    switch probe {
                    case .idle:
                        EmptyView()
                    case .busy:
                        Text("正在用这个地址和 Key 发一条测试消息…")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Ink.secondaryText(scheme))
                    case .ok:
                        Text("连上了，模型回了：\(probeReply)")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Ink.good)
                    case .failed(let message):
                        Text(message)
                            .font(.system(size: 11.5))
                            .lineSpacing(3)
                            .foregroundStyle(Ink.bad)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    if let keyWarning {
                        Text(keyWarning)
                            .font(.system(size: 11.5))
                            .lineSpacing(3)
                            .foregroundStyle(Ink.bad)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 6) {
                    Text("生成解读时会发出什么")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Ink.text(scheme))
                    Text("只发本机算好的事实包：所问的事、卦象结构（三宫、卦名、体用、用神）、判语应期、命盘结论（五行局、命宫、大限、流年、四化），以及把卦与命盘对上的「命卦相参」三条。不含出生年月日时，不含姓名。")
                        .font(.system(size: 11.5))
                        .lineSpacing(4)
                        .foregroundStyle(Ink.secondaryText(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                    Text("同一个时刻永远得到同一个卦；模型换几次说法，也改不了这个结果。")
                        .font(.system(size: 11.5))
                        .lineSpacing(4)
                        .foregroundStyle(Ink.secondaryText(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .onAppear { draft = state.aiConfig }
    }

    @State private var probeReply = ""

    private func field(_ title: String, text: Binding<String>,
                       keyboard: UIKeyboardType = .URL, hint: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(title, text: text)
                .font(.system(size: 13))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(keyboard)
                .padding(.horizontal, 12)
                .frame(height: 42)
                .background(.white.opacity(scheme == .dark ? 0.06 : 0.5),
                            in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
            Text(hint)
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
        }
    }

    private func apply(preset id: String, from old: String) {
        unsavedKeys[old] = draft.apiKey
        if id != "custom", let p = AIProvider.named(id) {
            draft.baseURL = p.baseURL
            draft.model = p.model
        }
        // 每个服务商一个 Key 槽位：切过去就取它自己那把，不会把 A 家的 Key 发给 B 家
        draft.apiKey = unsavedKeys[id] ?? AIKeychain.load(providerID: id) ?? ""
        showKey = false
        probe = .idle
    }

    private func runProbe() {
        let config = draft
        probe = .busy
        Task {
            do {
                let reply = try await AIInterpreter.probe(config: config)
                await MainActor.run {
                    probeReply = reply
                    probe = .ok
                }
            } catch {
                await MainActor.run { probe = .failed(error.localizedDescription) }
            }
        }
    }
}

// MARK: - 起课规则

private struct RulesSettings: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        DetailScaffold(title: "起课规则", identifier: "detail.rules",
                       caption: "规则一旦改动，之后起的课按新规则，旧卦例仍按当时的规则重算。") {
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("掌诀宫数")
                        .font(.system(size: 13.5))
                        .foregroundStyle(Ink.text(scheme))
                    Picker("掌诀宫数", selection: Binding(
                        get: { state.ruleset },
                        set: { state.setRuleset($0) }
                    )) {
                        ForEach(XiaoliurenRuleset.allCases, id: \.self) { r in
                            Text(r.title).tag(r)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(state.ruleset.note + "。九宫与六宫不是简化关系：正月到三月结果一致，四月起分道。")
                        .font(.system(size: 11))
                        .lineSpacing(3)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.bottom, 6)

                Divider().opacity(0.5)
                InfoRow(title: "月上起日 · 累计数法", subtitle: "正月起大安，日从月宫起，时从日宫起，子时落在日宫本身", tag: "v1.0", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "子时换日", subtitle: "23:00 之后日柱归次日，农历日期不换；起课仍用当天", tag: "开", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "闰月归本月", subtitle: "闰月仍按所属月份计数", tag: "开", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "标准时间", subtitle: "恒定东八区；1986–1991 夏令时按标准时回拨", tag: "开", tagColor: Ink.good)
            }
        }
    }
}

// MARK: - 断语知识库

private struct KnowledgeSettings: View {
    var body: some View {
        DetailScaffold(title: "断语知识库", identifier: "detail.knowledge",
                       caption: "外部知识库只补充象义与用词，不改动吉凶裁决。") {
            Card {
                InfoRow(title: "起卦方式", subtitle: "时刻起课（按下那一刻）· 手动摇卦（三枚铜钱六爻）", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "小六壬掌诀", subtitle: "九宫完整版 · 六宫通行本", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "梅花易数 · 体用", subtitle: "时间起卦 · 互卦变卦", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "京房纳甲六爻", subtitle: "八宫装卦 · 六亲世应 · 摇卦动爻", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "《周易》卦辞 · 象传", subtitle: "六十四卦经文，用于释卦；另有本应用自撰断事要诀", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "紫微斗数 · 三合派", subtitle: "命身宫 · 十四主星 · 大限 · 流年四化 · 空宫借对宫", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "命卦相参", subtitle: "所问之事定宫位，再看是不是当前大限宫与流年命宫；两处同向才说重话", tag: "已启用", tagColor: Ink.good)
                Divider().opacity(0.5)
                InfoRow(title: "中医（人纪）", subtitle: "仅在健康类问题里作文化说明", tag: "默认关闭", tagColor: .secondary)
            }
        }
    }
}

// MARK: - 关于

private struct AboutSettings: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        DetailScaffold(title: "关于", identifier: "detail.about",
                       caption: "全部推演在本机完成。同一个时刻，永远得到同一个结果。") {
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("主要算法")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Ink.secondaryText(scheme))
                    Text("历法　　农历历表 · 太阳视黄经定节气\n小六壬　九宫掌诀，可切六宫通行本\n摇卦　　三枚铜钱掷六次，背数定爻\n梅花　　时间起卦 · 体用生克\n纳甲　　京房八宫装卦\n易经　　卦辞 · 象传，用于释卦\n紫微　　三合派：命身宫 · 大限 · 流年四化\n相参　　卦定事情顺逆，命盘定这段岁月的底色\n解读　　本机算定结论，模型只润色成白话")
                        .font(.system(size: 12))
                        .lineSpacing(6)
                        .foregroundStyle(Ink.text(scheme))
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("参考")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Ink.secondaryText(scheme))
                    Text("开发期用开源项目做口径对照，代码均未进入本应用：")
                        .font(.system(size: 12))
                        .lineSpacing(4)
                        .foregroundStyle(Ink.secondaryText(scheme))
                    Text("lunar-javascript（MIT）· 历法\nichingshifa（MIT）· 筮法\niztro（MIT）· 紫微\nmingyu（AGPL）· 摇卦体例")
                        .font(.system(size: 12))
                        .lineSpacing(6)
                        .foregroundStyle(Ink.text(scheme))
                    Text("三钱摇卦是大衍筮法的通行简化，属传统公有领域体例。")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                }
            }

            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("版权")
                        .font(.system(size: 11, weight: .semibold))
                        .tracking(1.5)
                        .foregroundStyle(Ink.secondaryText(scheme))
                    Text("本应用的算法均为原创实现，未使用第三方代码，与上述项目无隶属或授权关系。卦辞与象传出自《周易》，为先秦文本，属公有领域；断事要诀及其他术数内容据传统典籍整理或自撰。")
                        .font(.system(size: 12))
                        .lineSpacing(4)
                        .foregroundStyle(Ink.secondaryText(scheme))
                    Text(QiguaDisclaimer.text)
                        .font(.system(size: 11.5))
                        .lineSpacing(4)
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

enum QiguaDisclaimer {
    static let text = "本应用为传统文化研究与娱乐参考，不构成医疗、投资、法律、婚姻等任何专业建议。涉及健康、财务、法律等重大决定，请咨询相应专业人士。"
}
