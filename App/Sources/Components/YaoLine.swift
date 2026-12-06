import SwiftUI

/// 一爻的爻象。值取 6/7/8/9（阳爻七九、阴爻六八）；`nil` 表示这一爻还没摇出来。
struct YaoLineView: View {
    var value: Int?
    var isMoving: Bool = false
    var width: CGFloat = 54
    var tint: Color
    var ink: Color
    var placeholder: Color

    private var isYang: Bool? { value.map { $0 == 7 || $0 == 9 } }

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .stroke(tint, lineWidth: 1.2)
                .frame(width: 6, height: 6)
                .opacity(isMoving ? 1 : 0)

            HStack(spacing: 5) {
                if let isYang {
                    if isYang {
                        bar(isMoving ? tint : ink)
                    } else {
                        bar(isMoving ? tint : ink)
                        bar(isMoving ? tint : ink)
                    }
                } else {
                    Capsule()
                        .fill(placeholder)
                        .frame(width: width * 0.62, height: 2)
                }
            }
            .frame(width: width)
        }
        .frame(height: 9)
    }

    private func bar(_ fill: Color) -> some View {
        RoundedRectangle(cornerRadius: 2)
            .fill(fill)
            .frame(height: 8)
    }
}

/// 六爻卦象：自上而下排（上爻在前），动爻用朱砂标出
struct HexagramGlyph: View {
    let lines: [Int]
    var movingLines: [Int] = []
    var width: CGFloat = 54
    var tint: Color
    var ink: Color

    var body: some View {
        VStack(spacing: 5) {
            ForEach((0..<6).reversed(), id: \.self) { i in
                YaoLineView(value: lines[i],
                            isMoving: movingLines.contains(i + 1),
                            width: width,
                            tint: tint,
                            ink: ink,
                            placeholder: .clear)
            }
        }
    }
}
