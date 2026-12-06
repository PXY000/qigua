import SwiftUI
import QiguaCore

/// 掌诀盘：按规则集的宫数画出扇区，高亮当前落宫
struct PalaceRing: View {
    let palaces: [XiaoliurenPalace]
    let highlight: Int
    let coreTitle: String
    let corePhase: String
    let coreColor: Color
    var diameter: CGFloat = 268

    private var span: Double { 360.0 / Double(palaces.count) }

    var body: some View {
        ZStack {
            Canvas { context, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let outer = min(size.width, size.height) * 0.49
                let inner = palaces.count > 6 ? outer * 0.62 : outer * 0.55

                for i in palaces.indices {
                    let start = Angle.degrees(-90 + Double(i) * span + span * 0.05)
                    let end = Angle.degrees(-90 + Double(i + 1) * span - span * 0.05)
                    var path = Path()
                    path.addArc(center: c, radius: outer, startAngle: start, endAngle: end, clockwise: false)
                    path.addArc(center: c, radius: inner, startAngle: end, endAngle: start, clockwise: true)
                    path.closeSubpath()

                    let isOn = i == highlight
                    let color = Ink.palaceColor(i)
                    context.fill(path, with: .color(color.opacity(isOn ? 0.34 : 0.10)))
                    context.stroke(path, with: .color(color.opacity(isOn ? 0.85 : 0.22)),
                                   lineWidth: isOn ? 1.6 : 0.8)
                }

                let innerRect = CGRect(x: c.x - inner, y: c.y - inner, width: inner * 2, height: inner * 2)
                context.stroke(Path(ellipseIn: innerRect),
                               with: .color(Ink.hairline(.light)), lineWidth: 0.5)
            }
            .frame(width: diameter, height: diameter)

            // 宫名
            ForEach(palaces.indices, id: \.self) { i in
                let angle = Double(-90 + (Double(i) + 0.5) * span) * .pi / 180
                let radius = diameter * 0.49 * 0.81
                Text(palaces[i].name)
                    .font(.serif(palaces.count > 6 ? 15 : 18, weight: .medium))
                    .foregroundStyle(i == highlight ? Ink.text(.dark) : .secondary)
                    .offset(x: cos(angle) * radius, y: sin(angle) * radius)
            }

            // 中心
            VStack(spacing: 3) {
                Text(corePhase)
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(2)
                    .foregroundStyle(.secondary)
                Text(coreTitle)
                    .font(.serif(34, weight: .semibold))
                    .foregroundStyle(coreColor)
                    .contentTransition(.interpolate)
            }
        }
        .frame(width: diameter, height: diameter)
        .animation(.spring(response: 0.28, dampingFraction: 0.7), value: highlight)
    }
}
