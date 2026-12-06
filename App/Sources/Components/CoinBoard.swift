import SwiftUI
import QiguaCore

/// 手动摇卦盘：三枚铜钱掷六次，自初爻起，摇满成卦。
///
/// 三枚铜钱各记正反，背为阳、字为阴，一背二背逐枚相加即为爻值，
/// 与蓍草十八变的四象同分布。
struct CoinBoard: View {
    @Environment(AppState.self) private var state
    @Environment(\.colorScheme) private var scheme

    @State private var spin: Double = 0

    private static let positionNames = ["初", "二", "三", "四", "五", "上"]

    private var lastThrow: YaoThrow? { state.tosses.last }
    /// 摇动中不显正反，落定后显上一爻的三枚钱面
    private var faces: [Bool]? { state.tossing ? nil : lastThrow?.coins }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            coins
            resultLine
            tossButton

            Divider().opacity(0.4)

            lines

            if !state.tosses.isEmpty {
                footer
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface()
    }

    // MARK: 铜钱

    private var coins: some View {
        HStack(spacing: 20) {
            ForEach(0..<3, id: \.self) { i in coin(i) }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }

    private func coin(_ index: Int) -> some View {
        let back = faces?[index]
        return ZStack {
            Circle()
                .fill(fillStyle(back))
                .overlay {
                    Circle().strokeBorder(Ink.gold.opacity(back == false ? 0.45 : 0.85), lineWidth: 1)
                }
            RoundedRectangle(cornerRadius: 2.5)
                .fill(Ink.paper(scheme))
                .frame(width: 15, height: 15)
                .overlay {
                    RoundedRectangle(cornerRadius: 2.5)
                        .strokeBorder(Ink.gold.opacity(0.4), lineWidth: 0.8)
                }
        }
        .frame(width: 56, height: 56)
        .rotation3DEffect(.degrees(spin + Double(index) * 360), axis: (x: 1, y: 0, z: 0))
        .animation(.easeInOut(duration: 0.5).delay(Double(index) * 0.05), value: spin)
        .shadow(color: Ink.gold.opacity(state.tossing ? 0.4 : 0.2), radius: 6, y: 3)
    }

    private func fillStyle(_ back: Bool?) -> AnyShapeStyle {
        guard let back else {
            return AnyShapeStyle(Ink.gold.opacity(0.35))
        }
        if back {
            return AnyShapeStyle(LinearGradient(colors: [Ink.gold, Ink.gold.opacity(0.72)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        return AnyShapeStyle(Ink.gold.opacity(0.12))
    }

    // MARK: 这一爻

    @ViewBuilder
    private var resultLine: some View {
        HStack(spacing: 8) {
            if state.tossing {
                Text("铜钱摇动中…")
                    .font(.system(size: 12))
                    .foregroundStyle(Ink.secondaryText(scheme))
                Spacer(minLength: 0)
            } else if let t = lastThrow {
                Text("\(Self.positionNames[state.tosses.count - 1])爻")
                    .font(.serif(13, weight: .semibold))
                    .foregroundStyle(Ink.secondaryText(scheme))
                Text("\(t.signName) · \(t.signNote)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(t.isMoving ? Ink.cinnabar : Ink.text(scheme))
                Text(t.coinsText)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Ink.secondaryText(scheme))
                if t.isMoving {
                    Text("动")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Ink.cinnabar)
                        .padding(.horizontal, 5).padding(.vertical, 1)
                        .background(Ink.cinnabar.opacity(0.14), in: RoundedRectangle(cornerRadius: 4))
                }
                Spacer(minLength: 0)
            } else {
                Text("一背为单 · 二背为拆 · 三背为重 · 无背为交")
                    .font(.system(size: 12))
                    .foregroundStyle(Ink.secondaryText(scheme))
                Spacer(minLength: 0)
            }
        }
        .frame(minHeight: 20)
    }

    private var tossButton: some View {
        Button {
            Task { await toss() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: state.tossesComplete ? "checkmark.seal" : "hand.tap")
                Text(state.tossesComplete ? "六爻已成" : "摇第\(state.nextYaoName)爻")
                    .font(.system(size: 15, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(
                LinearGradient(colors: [Ink.cinnabar, Ink.cinnabar.opacity(0.8)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: Capsule(style: .continuous)
            )
            .shadow(color: Ink.cinnabar.opacity(0.28), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
        .disabled(!state.canToss)
        .opacity(state.canToss ? 1 : 0.5)
        .accessibilityIdentifier("cast.toss")
    }

    // MARK: 六爻

    private var lines: some View {
        VStack(spacing: 1) {
            ForEach((0..<6).reversed(), id: \.self) { i in
                let t = i < state.tosses.count ? state.tosses[i] : nil
                let isNext = i == state.tosses.count && !state.casting
                HStack(spacing: 10) {
                    Text(Self.positionNames[i])
                        .font(.serif(12))
                        .foregroundStyle(t == nil ? Ink.secondaryText(scheme) : Ink.text(scheme))
                        .frame(width: 16, alignment: .leading)

                    YaoLineView(value: t?.value,
                                isMoving: t?.isMoving ?? false,
                                width: 62,
                                tint: Ink.cinnabar,
                                ink: t == nil ? Ink.secondaryText(scheme).opacity(0.5) : Ink.text(scheme),
                                placeholder: Ink.hairline(scheme))

                    Text(t.map { "\($0.signName) · \($0.signNote)" } ?? "未摇")
                        .font(.system(size: 11))
                        .foregroundStyle(t?.isMoving == true ? Ink.cinnabar : Ink.secondaryText(scheme))
                        .frame(width: 78, alignment: .leading)

                    Spacer(minLength: 0)
                }
                .padding(.vertical, 2)
                .padding(.horizontal, 6)
                .background(isNext ? Ink.cinnabar.opacity(0.07) : .clear,
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 10) {
            Button {
                state.undoToss()
            } label: {
                Text("撤销一爻")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Ink.secondaryText(scheme))
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(.white.opacity(scheme == .dark ? 0.06 : 0.5),
                                in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(state.tossing || state.casting || state.tossesComplete)
            .accessibilityIdentifier("cast.undo")

            Button {
                state.resetToss()
            } label: {
                Text("重摇")
                    .font(.system(size: 12.5))
                    .foregroundStyle(Ink.cinnabar)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(Ink.cinnabar.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: Radius.inner, style: .continuous))
            }
            .buttonStyle(.plain)
            .disabled(state.tossing || state.casting)
            .accessibilityIdentifier("cast.reset")
        }
        .opacity(state.tossing || state.casting ? 0.5 : 1)
    }

    // MARK: 动作

    @MainActor
    private func toss() async {
        guard state.canToss else { return }
        state.tossing = true
        spin += 720
        try? await Task.sleep(nanoseconds: 460_000_000)
        state.tossOne()
        state.tossing = false
    }
}
