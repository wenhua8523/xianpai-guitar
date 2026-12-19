import SwiftUI
import UIKit

/// 弦拍配色：暖米底 + 橙红 + 暖绿，深色模式自动适配。
enum Palette {
    static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark ? dark : light
        })
    }
    static var bg: Color { dynamic(light: UIColor(red: 0.965, green: 0.945, blue: 0.905, alpha: 1),
                                   dark: UIColor(red: 0.09, green: 0.085, blue: 0.075, alpha: 1)) }
    static var card: Color { dynamic(light: .white,
                                     dark: UIColor(red: 0.16, green: 0.15, blue: 0.14, alpha: 1)) }
    static var cardSoft: Color { dynamic(light: UIColor(red: 0.94, green: 0.915, blue: 0.86, alpha: 1),
                                         dark: UIColor(red: 0.21, green: 0.20, blue: 0.18, alpha: 1)) }
    static var ink: Color { dynamic(light: UIColor(red: 0.13, green: 0.11, blue: 0.10, alpha: 1),
                                    dark: UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1)) }
    static var subInk: Color { dynamic(light: UIColor(red: 0.45, green: 0.42, blue: 0.38, alpha: 1),
                                       dark: UIColor(red: 0.72, green: 0.69, blue: 0.64, alpha: 1)) }
    static var line: Color { dynamic(light: UIColor(red: 0.85, green: 0.81, blue: 0.75, alpha: 1),
                                     dark: UIColor(red: 0.32, green: 0.30, blue: 0.28, alpha: 1)) }
    /// 底部 Tab 选中态（浅色黑底白字，深色反过来）
    static var tabSelectedBg: Color { dynamic(light: UIColor(red: 0.13, green: 0.11, blue: 0.10, alpha: 1),
                                              dark: UIColor(red: 0.96, green: 0.94, blue: 0.90, alpha: 1)) }
    static var tabSelectedFg: Color { dynamic(light: .white,
                                              dark: UIColor(red: 0.13, green: 0.11, blue: 0.10, alpha: 1)) }
    static let accent = Color(red: 0.93, green: 0.32, blue: 0.13)      // 橙红
    static let accentSoft = Color(red: 0.98, green: 0.88, blue: 0.83)
    static let green = Color(red: 0.62, green: 0.78, blue: 0.22)       // 暖绿
    static let greenDeep = Color(red: 0.35, green: 0.62, blue: 0.20)

    // 莫兰迪色系（低饱和灰调，用于乐理/和弦库/节奏型等页面的点缀）
    static let morandiMistBlue = Color(red: 0.58, green: 0.66, blue: 0.71)   // 雾蓝
    static let morandiDustyPink = Color(red: 0.80, green: 0.65, blue: 0.62)  // 灰粉
    static let morandiSage = Color(red: 0.62, green: 0.69, blue: 0.60)       // 鼠尾草绿
    static let morandiLatte = Color(red: 0.76, green: 0.68, blue: 0.58)      // 奶咖
    static let morandiMauve = Color(red: 0.66, green: 0.60, blue: 0.69)      // 烟灰紫
    static let morandiClay = Color(red: 0.74, green: 0.58, blue: 0.50)       // 陶土灰
    static let morandiSlate = Color(red: 0.52, green: 0.58, blue: 0.62)      // 青灰
    static let morandiPalette: [Color] = [morandiMistBlue, morandiDustyPink, morandiSage,
                                          morandiLatte, morandiMauve, morandiClay, morandiSlate]
}

/// 原创拨片小图形（与市面产品吉祥物不同：无表情、带弦线纹）
struct PickGlyph: View {
    var size: CGFloat = 30
    var color: Color = Palette.accent
    var body: some View {
        ZStack {
            PickShape()
                .fill(color)
                .frame(width: size, height: size * 1.12)
            VStack(spacing: size * 0.10) {
                ForEach(0..<3, id: \.self) { i in
                    Capsule()
                        .fill(Color.white.opacity(0.85))
                        .frame(width: size * (0.42 - CGFloat(i) * 0.09), height: max(2, size * 0.055))
                }
            }
            .offset(y: -size * 0.10)
        }
        .frame(width: size, height: size * 1.12)
    }
}

struct PickShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: rect.minX + w * 0.50, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.minX + w * 0.06, y: rect.minY + h * 0.34),
                   control1: CGPoint(x: rect.minX + w * 0.30, y: rect.minY + h * 0.78),
                   control2: CGPoint(x: rect.minX + w * 0.02, y: rect.minY + h * 0.55))
        p.addCurve(to: CGPoint(x: rect.minX + w * 0.94, y: rect.minY + h * 0.34),
                   control1: CGPoint(x: rect.minX + w * 0.14, y: rect.minY + h * 0.06),
                   control2: CGPoint(x: rect.minX + w * 0.86, y: rect.minY + h * 0.06))
        p.addCurve(to: CGPoint(x: rect.minX + w * 0.50, y: rect.maxY),
                   control1: CGPoint(x: rect.minX + w * 0.98, y: rect.minY + h * 0.55),
                   control2: CGPoint(x: rect.minX + w * 0.70, y: rect.minY + h * 0.78))
        p.closeSubpath()
        return p
    }
}

struct CardModifier: ViewModifier {
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        content
            .background(Palette.card)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .stroke(Palette.line.opacity(0.55), lineWidth: 1)
            )
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func xpCard(radius: CGFloat = 22) -> some View { modifier(CardModifier(radius: radius)) }
}

/// 每页顶部标题栏：大标题 + 拨片 + 设置齿轮
struct PageHeader: View {
    let title: String
    @Binding var showSettings: Bool
    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Text(title)
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundColor(Palette.ink)
            PickGlyph(size: 26)
                .rotationEffect(.degrees(12))
            Spacer()
            Button {
                showSettings = true
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(Palette.ink)
                    .frame(width: 48, height: 48)
                    .background(Palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Palette.line.opacity(0.6), lineWidth: 1))
            }
        }
    }
}

struct ChipButton: View {
    let title: String
    var selected: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 16, weight: selected ? .bold : .medium))
                .foregroundColor(selected ? Palette.tabSelectedFg : Palette.ink)
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(selected ? Palette.tabSelectedBg : Palette.card)
                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .stroke(Palette.line.opacity(selected ? 0 : 0.6), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
