import SwiftUI

/// 竖版和弦指法图：6 弦在左、1 弦在右，手指编号圆点、根音橙红高亮、横按条
struct ChordDiagram: View {
    let fingering: Fingering
    let rootPC: Int
    var compact: Bool = false

    var body: some View {
        let frets = fingering.frets
        let startFret = fingering.isOpenPosition ? 1 : fingering.minFret
        let rows = 4
        let fingers = fingering.fingers()
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let leftPad: CGFloat = compact ? 14 : 26
            let topPad: CGFloat = compact ? 16 : 30
            let gridW = w - leftPad * 2
            let gridH = h - topPad - (compact ? 6 : 26)
            let colW = gridW / 5
            let rowH = gridH / CGFloat(rows)
            ZStack {
                // 品丝与琴弦
                ForEach(0...rows, id: \.self) { r in
                    Path { p in
                        let y = topPad + rowH * CGFloat(r)
                        p.move(to: CGPoint(x: leftPad, y: y))
                        p.addLine(to: CGPoint(x: leftPad + gridW, y: y))
                    }
                    .stroke(Palette.subInk.opacity(r == 0 && startFret == 1 ? 1 : 0.45),
                            lineWidth: r == 0 && startFret == 1 ? 4 : 1.2)
                }
                ForEach(0..<6, id: \.self) { s in
                    Path { p in
                        let x = leftPad + colW * CGFloat(s)
                        p.move(to: CGPoint(x: x, y: topPad))
                        p.addLine(to: CGPoint(x: x, y: topPad + gridH))
                    }
                    .stroke(Palette.subInk.opacity(0.55), lineWidth: s == 0 ? 2 : 1.2)
                }
                // 起始品位标记
                if startFret > 1 {
                    Text("\(startFret)")
                        .font(.system(size: compact ? 11 : 15, weight: .semibold))
                        .foregroundColor(Palette.subInk)
                        .position(x: leftPad - (compact ? 8 : 14), y: topPad + rowH * 0.5)
                }
                // 横按条
                if let barre = fingering.barreFret {
                    let row = barre - startFret
                    if row >= 0 && row < rows {
                        let stringsAtBarre = frets.enumerated().filter { $0.element == barre }.map { $0.offset }
                        if let first = stringsAtBarre.min(), let last = stringsAtBarre.max() {
                            Capsule()
                                .fill(Palette.accent)
                                .frame(width: colW * CGFloat(last - first) + (compact ? 16 : 30),
                                       height: compact ? 13 : 24)
                                .position(x: leftPad + colW * CGFloat(first + last) / 2,
                                          y: topPad + rowH * (CGFloat(row) + 0.5))
                        }
                    }
                }
                // 空弦 / 闷弦标记 + 按弦圆点 + 弦音名
                ForEach(0..<6, id: \.self) { s in
                    let x = leftPad + colW * CGFloat(s)
                    let f = frets[s]
                    if f < 0 {
                        Text("×")
                            .font(.system(size: compact ? 14 : 22, weight: .medium))
                            .foregroundColor(Palette.ink)
                            .position(x: x, y: topPad - (compact ? 9 : 16))
                    } else if f == 0 {
                        Circle()
                            .stroke(Palette.ink, lineWidth: compact ? 1.4 : 2)
                            .frame(width: compact ? 10 : 17, height: compact ? 10 : 17)
                            .position(x: x, y: topPad - (compact ? 9 : 16))
                    } else {
                        let row = f - startFret
                        if row >= 0 && row < rows {
                            let isRoot = (standardTuningMidi[s] + f) % 12 == rootPC
                            let onBarre = fingering.barreFret == f
                            ZStack {
                                Circle()
                                    .fill(isRoot ? Palette.accent : Palette.ink)
                                    .frame(width: compact ? 15 : 30, height: compact ? 15 : 30)
                                if !compact && fingers[s] > 0 {
                                    Text("\(fingers[s])")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            .opacity(onBarre && compact ? 0 : 1)
                            .position(x: x, y: topPad + rowH * (CGFloat(row) + 0.5))
                        }
                    }
                    if !compact && f >= 0 {
                        let pc = (standardTuningMidi[s] + f) % 12
                        Text(NoteNames.name(pc: pc))
                            .font(.system(size: 15, weight: pc == rootPC ? .bold : .medium))
                            .foregroundColor(pc == rootPC ? Palette.accent : Palette.subInk)
                            .position(x: x, y: topPad + gridH + 15)
                    }
                }
            }
        }
    }
}

/// 横版指板（CAGED 串联 / 音阶把位）：弦横排，品位竖线
struct HorizontalFretboard: View {
    /// dots: (string 0=6弦...5=1弦, fret, isRoot, label?)
    let dots: [(Int, Int, Bool, String?)]
    var maxFret: Int = 15
    var highlightRange: ClosedRange<Int>? = nil

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let leftPad: CGFloat = 8
            let topPad: CGFloat = 8
            let bottomPad: CGFloat = 22
            let gridW = w - leftPad * 2
            let gridH = h - topPad - bottomPad
            let fretW = gridW / CGFloat(maxFret)
            let stringH = gridH / 5
            ZStack {
                if let range = highlightRange {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Palette.accent.opacity(0.14))
                        .overlay(RoundedRectangle(cornerRadius: 10)
                            .stroke(Palette.accent, lineWidth: 2))
                        .frame(width: fretW * CGFloat(range.count), height: gridH + 14)
                        .position(x: leftPad + fretW * (CGFloat(range.lowerBound - 1) + CGFloat(range.count) / 2),
                                  y: topPad + gridH / 2)
                }
                ForEach(0..<6, id: \.self) { s in
                    Path { p in
                        let y = topPad + stringH * CGFloat(s)
                        p.move(to: CGPoint(x: leftPad, y: y))
                        p.addLine(to: CGPoint(x: leftPad + gridW, y: y))
                    }
                    .stroke(Palette.subInk.opacity(0.5), lineWidth: s == 0 ? 1.8 : 1)
                }
                ForEach(0...maxFret, id: \.self) { f in
                    Path { p in
                        let x = leftPad + fretW * CGFloat(f)
                        p.move(to: CGPoint(x: x, y: topPad))
                        p.addLine(to: CGPoint(x: x, y: topPad + gridH))
                    }
                    .stroke(Palette.subInk.opacity(f == 0 ? 1 : 0.4), lineWidth: f == 0 ? 3.5 : 1)
                }
                // 品位标记点
                ForEach([3, 5, 7, 9, 12, 15], id: \.self) { f in
                    if f <= maxFret {
                        Circle()
                            .fill(Palette.subInk.opacity(0.35))
                            .frame(width: 7, height: 7)
                            .position(x: leftPad + fretW * (CGFloat(f) - 0.5),
                                      y: topPad + gridH / 2)
                    }
                }
                ForEach(Array(dots.enumerated()), id: \.offset) { _, dot in
                    let (s, f, isRoot, label) = dot
                    if f >= 0 && f <= maxFret {
                        let x = f == 0 ? leftPad + 2 : leftPad + fretW * (CGFloat(f) - 0.5)
                        ZStack {
                            Circle()
                                .fill(isRoot ? Palette.accent : Palette.ink)
                                .frame(width: label == nil ? 13 : 21, height: label == nil ? 13 : 21)
                            if let label {
                                Text(label)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundColor(.white)
                            }
                        }
                        .position(x: x, y: topPad + stringH * CGFloat(s))
                    }
                }
                ForEach([3, 5, 7, 9, 12, 15], id: \.self) { f in
                    if f <= maxFret {
                        Text("\(f)")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(Palette.subInk)
                            .position(x: leftPad + fretW * (CGFloat(f) - 0.5),
                                      y: topPad + gridH + 13)
                    }
                }
            }
        }
    }
}

/// 节奏型六线谱式小图：六条弦线 + 扫弦箭头 / 切音 × / 根音点 / 分解弦号
struct StrumNotation: View {
    let steps: [StrumStep]
    var activeIndex: Int? = nil
    var height: CGFloat = 64

    var body: some View {
        Canvas { context, size in
            let topY: CGFloat = 6
            let lineGap = (size.height - 26) / 5
            // 六条弦线
            for s in 0..<6 {
                var p = Path()
                let y = topY + lineGap * CGFloat(s)
                p.move(to: CGPoint(x: 2, y: y))
                p.addLine(to: CGPoint(x: size.width - 2, y: y))
                context.stroke(p, with: .color(Palette.subInk.opacity(0.45)), lineWidth: 1)
            }
            guard !steps.isEmpty else { return }
            let stepW = size.width / CGFloat(steps.count)
            for (i, step) in steps.enumerated() {
                let cx = stepW * (CGFloat(i) + 0.5)
                let active = activeIndex == i
                let color: Color = active ? Palette.accent : Palette.ink
                let lw: CGFloat = active ? 3 : 2
                switch step {
                case .down, .up:
                    let isDown = step == .down
                    let yTop = topY - 2
                    let yBot = topY + lineGap * 5 + 2
                    var p = Path()
                    p.move(to: CGPoint(x: cx, y: isDown ? yBot : yTop))
                    p.addLine(to: CGPoint(x: cx, y: isDown ? yTop : yBot))
                    context.stroke(p, with: .color(color), lineWidth: lw)
                    // 箭头
                    var head = Path()
                    let tipY = isDown ? yTop : yBot
                    let dir: CGFloat = isDown ? 1 : -1
                    head.move(to: CGPoint(x: cx - 4, y: tipY + dir * 7))
                    head.addLine(to: CGPoint(x: cx, y: tipY))
                    head.addLine(to: CGPoint(x: cx + 4, y: tipY + dir * 7))
                    context.stroke(head, with: .color(color), lineWidth: lw)
                    // 节奏杆
                    var stem = Path()
                    stem.move(to: CGPoint(x: cx, y: yBot + 4))
                    stem.addLine(to: CGPoint(x: cx, y: size.height - 2))
                    context.stroke(stem, with: .color(color), lineWidth: lw)
                case .mute:
                    let cy = topY + lineGap * 2.5
                    var p = Path()
                    p.move(to: CGPoint(x: cx - 5, y: cy - 5)); p.addLine(to: CGPoint(x: cx + 5, y: cy + 5))
                    p.move(to: CGPoint(x: cx + 5, y: cy - 5)); p.addLine(to: CGPoint(x: cx - 5, y: cy + 5))
                    context.stroke(p, with: .color(color), lineWidth: lw)
                    var stem = Path()
                    stem.move(to: CGPoint(x: cx, y: topY + lineGap * 5 + 6))
                    stem.addLine(to: CGPoint(x: cx, y: size.height - 2))
                    context.stroke(stem, with: .color(color), lineWidth: lw)
                case .root:
                    let cy = topY + lineGap * 5
                    context.fill(Path(ellipseIn: CGRect(x: cx - 4, y: cy - 4, width: 8, height: 8)),
                                 with: .color(color))
                    var stem = Path()
                    stem.move(to: CGPoint(x: cx, y: cy + 6))
                    stem.addLine(to: CGPoint(x: cx, y: size.height - 2))
                    context.stroke(stem, with: .color(color), lineWidth: lw)
                case .pick(let string):
                    // string 6...1，6弦在最上面一行
                    let row = 6 - string
                    let cy = topY + lineGap * CGFloat(row)
                    context.fill(Path(ellipseIn: CGRect(x: cx - 4.5, y: cy - 4.5, width: 9, height: 9)),
                                 with: .color(color))
                    var stem = Path()
                    stem.move(to: CGPoint(x: cx, y: topY + lineGap * 5 + 6))
                    stem.addLine(to: CGPoint(x: cx, y: size.height - 2))
                    context.stroke(stem, with: .color(color), lineWidth: lw)
                case .rest:
                    let cy = topY + lineGap * 2.5
                    context.fill(Path(ellipseIn: CGRect(x: cx - 2.5, y: cy - 2.5, width: 5, height: 5)),
                                 with: .color(Palette.subInk.opacity(0.6)))
                }
            }
        }
        .frame(height: height)
    }
}
