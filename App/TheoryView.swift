import SwiftUI

struct TheoryView: View {
    @Binding var showSettings: Bool
    @State private var circleIndex = 0        // 五度圈位置
    @State private var minorKey = false
    @State private var scaleType: ScaleType = .major
    @State private var seventh = false
    @State private var capo = 0
    @State private var playingProgression: String? = nil
    @State private var showScaleBoard = false

    private var rootPC: Int {
        let major = CircleOfFifths.majorPCs[circleIndex]
        return minorKey ? (major + 9) % 12 : major
    }
    private var keyName: String {
        minorKey ? CircleOfFifths.minorNames[circleIndex] : CircleOfFifths.majorNames[circleIndex]
    }
    private var scaleNotes: [String] {
        scaleType.intervals.map { NoteNames.name(pc: rootPC + $0) }
    }
    private var diatonic: [DiatonicChord] {
        Theory.diatonic(rootPC: rootPC, minor: minorKey, seventh: seventh)
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(title: "乐理", showSettings: $showSettings)

                // 五度圈卡片
                VStack(spacing: 14) {
                    HStack {
                        HStack(spacing: 8) {
                            Circle().fill(Palette.accent).frame(width: 11, height: 11)
                            Text(keyName)
                                .font(.system(size: 30, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                            Menu {
                                ForEach(ScaleType.allCases) { s in
                                    Button(s.name) {
                                        scaleType = s
                                        minorKey = (s == .naturalMinor || s == .harmonicMinor || s == .minorPentatonic)
                                    }
                                }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(scaleType.name)
                                        .font(.system(size: 15, weight: .semibold))
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundColor(Palette.ink)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(Palette.cardSoft)
                                .clipShape(Capsule())
                            }
                        }
                        Spacer()
                        HStack(spacing: 10) {
                            Button { circleIndex = (circleIndex + 11) % 12 } label: {
                                Image(systemName: "chevron.left")
                                    .frame(width: 52, height: 52)
                                    .background(Palette.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                            }
                            Button { circleIndex = (circleIndex + 1) % 12 } label: {
                                Image(systemName: "chevron.right")
                                    .frame(width: 52, height: 52)
                                    .background(Palette.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
                                        .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                            }
                        }
                        .foregroundColor(Palette.ink)
                    }
                    Text(CircleOfFifths.signatures[circleIndex])
                        .font(.system(size: 16))
                        .foregroundColor(Palette.subInk)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    CircleOfFifthsView(selected: circleIndex, minorKey: minorKey) { idx, isMinor in
                        circleIndex = idx
                        minorKey = isMinor
                        scaleType = isMinor ? .naturalMinor : .major
                    }
                    .frame(height: 330)

                    HStack(spacing: 18) {
                        HStack(spacing: 6) {
                            Circle().fill(Palette.accent).frame(width: 10, height: 10)
                            Text("主调").font(.system(size: 15)).foregroundColor(Palette.subInk)
                        }
                        HStack(spacing: 6) {
                            Circle().fill(Palette.morandiDustyPink.opacity(0.55)).frame(width: 10, height: 10)
                            Text("关系与邻调").font(.system(size: 15)).foregroundColor(Palette.subInk)
                        }
                        Spacer()
                    }

                    Button { showScaleBoard.toggle() } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "guitars")
                                .font(.system(size: 22))
                                .foregroundColor(Palette.morandiClay)
                                .frame(width: 52, height: 52)
                                .background(Palette.morandiDustyPink.opacity(0.25))
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("查看音阶把位")
                                    .font(.system(size: 19, weight: .bold))
                                    .foregroundColor(Palette.ink)
                                Text(scaleNotes.joined(separator: "  "))
                                    .font(.system(size: 16, design: .monospaced))
                                    .foregroundColor(Palette.subInk)
                            }
                            Spacer()
                            Image(systemName: showScaleBoard ? "chevron.up" : "chevron.right")
                                .foregroundColor(Palette.subInk)
                        }
                        .padding(14)
                        .background(Palette.cardSoft.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                    .buttonStyle(.plain)

                    if showScaleBoard {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(keyName) \(scaleType.name) · 指板音位（橙色为根音）")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(Palette.ink)
                            HorizontalFretboard(dots: scaleDots(), maxFret: 12)
                                .frame(height: 140)
                        }
                    }
                }
                .padding(18)
                .xpCard(radius: 26)

                // 顺阶和弦
                HStack {
                    Text("顺阶和弦")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    Text("点和弦试听")
                        .font(.system(size: 15))
                        .foregroundColor(Palette.morandiClay)
                }

                VStack(spacing: 16) {
                    HStack(spacing: 12) {
                        Menu {
                            ForEach(0..<12, id: \.self) { i in
                                Button("\(CircleOfFifths.majorNames[i]) 自然大调") {
                                    circleIndex = i
                                    minorKey = false
                                    scaleType = .major
                                }
                            }
                            Divider()
                            ForEach(0..<12, id: \.self) { i in
                                Button("\(CircleOfFifths.minorNames[i]) 自然小调") {
                                    circleIndex = i
                                    minorKey = true
                                    scaleType = .naturalMinor
                                }
                            }
                        } label: {
                            HStack(spacing: 6) {
                                Text("\(keyName) \(minorKey ? "自然小调" : "自然大调")")
                                    .font(.system(size: 17, weight: .semibold))
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundColor(Palette.ink)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                        }
                        Spacer()
                        HStack(spacing: 0) {
                            ForEach([false, true], id: \.self) { sev in
                                Button { seventh = sev } label: {
                                    Text(sev ? "七和弦" : "三和弦")
                                        .font(.system(size: 16, weight: seventh == sev ? .bold : .medium))
                                        .foregroundColor(seventh == sev ? Palette.ink : Palette.subInk)
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 12)
                                        .background(seventh == sev ? Palette.card : Color.clear)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(4)
                        .background(Palette.cardSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                    }

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("变调夹推算")
                                .font(.system(size: 19, weight: .bold))
                                .foregroundColor(Palette.ink)
                            Text(capo == 0
                                 ? "不夹变调夹 · 按原调 \(keyName) 指法"
                                 : "夹 \(capo) 品 · 按 \(NoteNames.name(pc: rootPC - capo))\(minorKey ? "m" : "") 指法弹，实际音高 \(keyName)")
                                .font(.system(size: 15))
                                .foregroundColor(Palette.subInk)
                        }
                        Spacer()
                        HStack(spacing: 12) {
                            Button { capo = max(0, capo - 1) } label: {
                                Image(systemName: "minus")
                                    .frame(width: 52, height: 52)
                                    .background(Palette.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                            }
                            .disabled(capo == 0)
                            Text("\(capo) 品")
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                                .frame(minWidth: 52)
                            Button { capo = min(9, capo + 1) } label: {
                                Image(systemName: "plus")
                                    .frame(width: 52, height: 52)
                                    .background(Palette.card)
                                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                            }
                            .disabled(capo == 9)
                        }
                        .foregroundColor(Palette.ink)
                    }

                    HStack(spacing: 7) {
                        ForEach(Array(diatonic.enumerated()), id: \.offset) { i, item in
                            Button {
                                playChord(item.chord)
                            } label: {
                                VStack(spacing: 5) {
                                    Text(item.degree)
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(i == 0 ? Palette.accent : Palette.subInk)
                                    Text(item.chord.name)
                                        .font(.system(size: item.chord.name.count > 3 ? 15 : 19,
                                                      weight: .bold, design: .rounded))
                                        .foregroundColor(Palette.ink)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                    Text(item.function)
                                        .font(.system(size: 14))
                                        .foregroundColor(i == 0 ? Palette.accent : Palette.subInk)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(i == 0
                                            ? Palette.morandiDustyPink.opacity(0.30)
                                            : Palette.morandiPalette[i % Palette.morandiPalette.count].opacity(0.16))
                                .clipShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .stroke(i == 0 ? Palette.accent : Palette.line.opacity(0.5),
                                            lineWidth: i == 0 ? 1.6 : 1))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(18)
                .xpCard(radius: 24)

                // 经典和弦进行
                Text("经典和弦进行 · 点击连播")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.ink)

                VStack(spacing: 0) {
                    ForEach(Array(classicProgressions.enumerated()), id: \.offset) { i, prog in
                        HStack(spacing: 14) {
                            VStack(alignment: .leading, spacing: 5) {
                                Text(prog.title)
                                    .font(.system(size: 19, weight: .bold, design: .rounded))
                                    .foregroundColor(Palette.ink)
                                Text(prog.chords.joined(separator: "  →  "))
                                    .font(.system(size: 16))
                                    .foregroundColor(Palette.subInk)
                            }
                            Spacer()
                            Button {
                                playProgression(prog)
                            } label: {
                                Image(systemName: playingProgression == prog.id ? "speaker.wave.2.fill" : "play.fill")
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundColor(Palette.accent)
                                    .frame(width: 50, height: 50)
                                    .background(Palette.morandiDustyPink.opacity(0.30))
                                    .clipShape(Circle())
                            }
                        }
                        .padding(.vertical, 15)
                        .padding(.horizontal, 18)
                        if i < classicProgressions.count - 1 {
                            Divider().padding(.leading, 18)
                        }
                    }
                }
                .xpCard(radius: 24)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
    }

    private func scaleDots() -> [(Int, Int, Bool, String?)] {
        let pcs = Set(scaleType.intervals.map { (rootPC + $0) % 12 })
        var dots: [(Int, Int, Bool, String?)] = []
        for s in 0..<6 {
            for f in 0...12 {
                let pc = (standardTuningMidi[s] + f) % 12
                if pcs.contains(pc) {
                    dots.append((s, f, pc == rootPC, NoteNames.name(pc: pc)))
                }
            }
        }
        return dots
    }

    private func playChord(_ chord: Chord) {
        if let f = ChordLibrary.fingerings(for: chord, limit: 1).first {
            AudioSynth.shared.strum(fingering: f)
        }
    }

    private func playProgression(_ prog: Progression) {
        playingProgression = prog.id
        var delay = 0.0
        for name in prog.chords {
            if let chord = Chord.parse(name),
               let f = ChordLibrary.fingerings(for: chord, limit: 1).first {
                AudioSynth.shared.strum(fingering: f, down: true, delay: delay)
            }
            delay += 1.15
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            if playingProgression == prog.id { playingProgression = nil }
        }
    }
}

/// 五度圈：外圈大调、内圈关系小调，莫兰迪扇区
struct CircleOfFifthsView: View {
    let selected: Int
    let minorKey: Bool
    var onSelect: (Int, Bool) -> Void

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let outerR = size / 2 - 4
            let midR = outerR * 0.68
            let innerR = outerR * 0.40
            ZStack {
                ForEach(0..<12, id: \.self) { i in
                    let start = Double(i) * 30 - 105
                    let isSelectedMajor = i == selected && !minorKey
                    let isNeighbor = i == selected || i == (selected + 1) % 12 || i == (selected + 11) % 12
                    Wedge(startAngle: start, endAngle: start + 29, innerRadius: midR, outerRadius: outerR)
                        .fill(isSelectedMajor ? Palette.accent
                              : (isNeighbor ? Palette.morandiDustyPink.opacity(0.45)
                                            : Palette.morandiPalette[i % Palette.morandiPalette.count].opacity(0.30)))
                        .onTapGesture { onSelect(i, false) }
                    Wedge(startAngle: start, endAngle: start + 29, innerRadius: innerR, outerRadius: midR - 3)
                        .fill(i == selected && minorKey ? Palette.accent
                              : (i == selected ? Palette.morandiDustyPink.opacity(0.40)
                                               : Palette.cardSoft.opacity(0.75)))
                        .onTapGesture { onSelect(i, true) }
                    // 外圈文字
                    let a = (start + 15) * Double.pi / 180
                    Text(CircleOfFifths.majorNames[i])
                        .font(.system(size: 21, weight: .bold, design: .rounded))
                        .foregroundColor(isSelectedMajor ? .white : Palette.ink)
                        .position(x: center.x + (midR + outerR) / 2 * CGFloat(cos(a)),
                                  y: center.y + (midR + outerR) / 2 * CGFloat(sin(a)))
                        .allowsHitTesting(false)
                    Text(CircleOfFifths.minorNames[i])
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundColor(i == selected && minorKey ? .white : Palette.subInk)
                        .position(x: center.x + (innerR + midR) / 2 * CGFloat(cos(a)),
                                  y: center.y + (innerR + midR) / 2 * CGFloat(sin(a)))
                        .allowsHitTesting(false)
                }
                Circle()
                    .stroke(Palette.ink.opacity(0.8), lineWidth: 2)
                    .background(Circle().fill(Palette.card))
                    .frame(width: innerR * 2 - 6, height: innerR * 2 - 6)
                    .position(center)
                VStack(spacing: 2) {
                    Text(CircleOfFifths.majorNames[selected])
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text(CircleOfFifths.minorNames[selected])
                        .font(.system(size: 17, weight: .medium))
                        .foregroundColor(Palette.subInk)
                }
                .position(center)
                .allowsHitTesting(false)
            }
        }
    }
}

struct Wedge: Shape {
    let startAngle: Double
    let endAngle: Double
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var p = Path()
        p.addArc(center: center, radius: outerRadius,
                 startAngle: .degrees(startAngle), endAngle: .degrees(endAngle), clockwise: false)
        p.addArc(center: center, radius: innerRadius,
                 startAngle: .degrees(endAngle), endAngle: .degrees(startAngle), clockwise: true)
        p.closeSubpath()
        return p
    }
}
