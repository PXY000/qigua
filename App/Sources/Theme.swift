import SwiftUI

/// 中国风配色：宣纸 / 夜墨两套底，朱砂为强调，配以靛青与五色
enum Ink {
    static let cinnabar = Color(red: 0.76, green: 0.31, blue: 0.20)   // 朱砂
    static let indigo   = Color(red: 0.20, green: 0.27, blue: 0.42)   // 靛青
    static let gold     = Color(red: 0.79, green: 0.60, blue: 0.22)

    static let good = Color(red: 0.20, green: 0.55, blue: 0.40)
    static let mid  = Color(red: 0.78, green: 0.58, blue: 0.18)
    static let bad  = Color(red: 0.74, green: 0.27, blue: 0.21)

    static func paper(_ s: ColorScheme) -> Color {
        s == .dark
            ? Color(red: 0.045, green: 0.05, blue: 0.065)
            : Color(red: 0.965, green: 0.945, blue: 0.912)
    }

    static func surface(_ s: ColorScheme) -> Color {
        s == .dark ? Color(red: 0.09, green: 0.10, blue: 0.125) : Color(red: 1.0, green: 0.995, blue: 0.98)
    }

    static func text(_ s: ColorScheme) -> Color {
        s == .dark ? Color(red: 0.94, green: 0.94, blue: 0.96) : Color(red: 0.10, green: 0.11, blue: 0.14)
    }

    static func secondaryText(_ s: ColorScheme) -> Color {
        s == .dark ? Color(red: 0.62, green: 0.65, blue: 0.72) : Color(red: 0.40, green: 0.42, blue: 0.48)
    }

    static func hairline(_ s: ColorScheme) -> Color {
        s == .dark ? Color.white.opacity(0.10) : Color.black.opacity(0.08)
    }

    /// 九宫配色：大安青、留连靛、速喜朱、赤口暗赭、小吉藤黄、空亡灰紫、病符苔绿、桃花桃粉、天德暗金
    /// （前六位与六宫本一致）
    static let palaces: [Color] = [
        Color(red: 0.18, green: 0.62, blue: 0.48),   // 大安 青绿
        Color(red: 0.23, green: 0.42, blue: 0.71),   // 留连 靛蓝
        Color(red: 0.82, green: 0.29, blue: 0.18),   // 速喜 朱红
        Color(red: 0.48, green: 0.18, blue: 0.24),   // 赤口 暗赭
        Color(red: 0.85, green: 0.63, blue: 0.15),   // 小吉 藤黄
        Color(red: 0.42, green: 0.42, blue: 0.53),   // 空亡 灰紫
        Color(red: 0.37, green: 0.48, blue: 0.34),   // 病符 苔绿
        Color(red: 0.77, green: 0.42, blue: 0.56),   // 桃花 桃粉
        Color(red: 0.66, green: 0.51, blue: 0.24)    // 天德 暗金
    ]

    /// 取某宫的配色（九宫、六宫共用前六位）
    static func palaceColor(_ index: Int) -> Color {
        palaces[((index % palaces.count) + palaces.count) % palaces.count]
    }

    static func verdictColor(_ v: String) -> Color {
        switch v {
        case "大吉", "吉": return good
        case "凶", "大凶": return bad
        default: return mid
        }
    }

    static func levelColor(_ v: String) -> Color {
        switch v {
        case "大吉", "吉", "小吉": return good
        case "凶", "大凶": return bad
        default: return mid
        }
    }
}

/// 全局圆角尺度。界面只允许这两档：卡片、卡内小块。
/// 之前 20/22/24/26 混用，卡片摞在一起就能看出参差。
enum Radius {
    static let card: CGFloat = 22
    static let inner: CGFloat = 12
}

extension View {
    /// 液态玻璃表面（iOS 26+ 用系统玻璃，以下版本退回毛玻璃材质）
    @ViewBuilder
    func glassSurface(cornerRadius: CGFloat = Radius.card, tint: Color? = nil, interactive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            let glass: Glass = {
                var g: Glass = .regular
                if let tint { g = g.tint(tint) }
                if interactive { g = g.interactive() }
                return g
            }()
            self.glassEffect(glass, in: .rect(cornerRadius: cornerRadius))
        } else {
            self.background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(.white.opacity(0.16), lineWidth: 0.5)
                }
        }
    }
}

extension Font {
    /// 卦辞、宫名用宋体，界面文字用系统字体
    static func serif(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}
