import SwiftUI

struct ChordsView: View {
    @Binding var showSettings: Bool
    @State private var rootPC = 0
    @State private var type: ChordType = .major
    @State private var fingeringIndex = 0
    @State private var searchText = ""
    @State private var showSearch = false
    @AppStorage("thumbFretting") private var thumbFretting = true

    private var chord: Chord { Chord(rootPC: rootPC, type: type) }
    private var fingerings: [Fingering] { ChordLibrary.fingerings(for: chord) }
    private var current: Fingering {
        let list = fingerings
        guard !list.isEmpty else { return Fingering(frets: [-1, -1, -1, -1, -1, -1]) }
        return list[min(fingeringIndex, list.count - 1)]
    }
    private var searchResults: [Chord] {
        let q = searchText.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return [] }
        var results: [Chord] = []
        for pc in 0..<12 {
            for t in ChordType.allCases {
                let c = Chord(rootPC: pc, type: t)
                if c.name.lowercased().hasPrefix(q) || c.name.lowercased() == q {
                    results.append(c)
                }
            }
        }
        return Array(results.prefix(24))
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                PageHeader(title: "和弦库", showSettings: $showSettings)

                // 筛选行：根音 / 类型 / 搜索
                HStack(spacing: 10) {
                    Menu {
                        ForEach(0..<12, id: \.self) { pc in
                            Button(NoteNames.name(pc: pc)) {
                                rootPC = pc
                                fingeringIndex = 0
                            }
                        }
                    } label: {
                        filterLabel(text: NoteNames.name(pc: rootPC))
                    }
                    Menu {
                        ForEach(ChordType.allCases) { t in
                            Button(t.chineseName) {
                                type = t
                                fingeringIndex = 0
                            }
                        }
                    } label: {
                        filterLabel(text: type.chineseName)
                    }
                    Spacer()
                    Button {
                        showSearch.toggle()
                    } label: {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundColor(Palette.ink)
                            .frame(width: 52, height: 52)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                }

                if showSearch {
                    VStack(spacing: 10) {
                        TextField("搜和弦，如 Am7、F#m、G7", text: $searchText)
                            .font(.system(size: 17))
                            .padding(14)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                        if !searchResults.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(searchResults) { c in
                                        ChipButton(title: c.name, selected: c == chord) {
                                            rootPC = c.rootPC
                                            type = c.type
                                            fingeringIndex = 0
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // 和弦卡片
                VStack(spacing: 0) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 10) {
                                Text(chord.name)
                                    .font(.system(size: 44, weight: .bold, design: .rounded))
                                    .foregroundColor(Palette.ink)
                                Text(current.isOpenPosition ? "开放把位" : "\(current.minFret) 品把位")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Palette.morandiClay)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Palette.morandiDustyPink.opacity(0.25))
                                    .clipShape(Capsule())
                            }
                            Text("\(type.chineseName) · \(current.isOpenPosition ? "开放把位" : "横按把位")")
                                .font(.system(size: 16))
                                .foregroundColor(Palette.subInk)
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Button {
                                fingeringIndex = max(0, fingeringIndex - 1)
                            } label: {
                                Image(systemName: "chevron.left")
                                    .frame(width: 34, height: 44)
                            }
                            .disabled(fingeringIndex == 0)
                            Text("按法 \(min(fingeringIndex, fingerings.count - 1) + 1) / \(fingerings.count)")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(Palette.ink)
                            Button {
                                fingeringIndex = min(fingerings.count - 1, fingeringIndex + 1)
                            } label: {
                                Image(systemName: "chevron.right")
                                    .frame(width: 34, height: 44)
                            }
                            .disabled(fingeringIndex >= fingerings.count - 1)
                        }
                        .foregroundColor(Palette.ink)
                        .padding(.horizontal, 8)
                        .background(Palette.cardSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 18)

                    ChordDiagram(fingering: current, rootPC: rootPC)
                        .frame(height: 300)
                        .padding(.horizontal, 34)
                        .padding(.vertical, 8)
                        .background(Palette.morandiLatte.opacity(0.13))
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .padding(.horizontal, 18)

                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("组成音").font(.system(size: 15)).foregroundColor(Palette.subInk)
                            Text(chord.toneNames.joined(separator: " · "))
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("最低音").font(.system(size: 15)).foregroundColor(Palette.subInk)
                            Text(current.bassMidi().map { NoteNames.midiName($0) } ?? "—")
                                .font(.system(size: 19, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .xpCard(radius: 26)

                // 试听按钮
                HStack(spacing: 10) {
                    Button {
                        AudioSynth.shared.strum(fingering: current, down: true)
                    } label: {
                        Label("听扫弦", systemImage: "play.fill")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(Palette.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                    }
                    Button {
                        AudioSynth.shared.arpeggio(fingering: current)
                    } label: {
                        Label("听分解", systemImage: "play.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(Palette.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                    Button {
                        AudioSynth.shared.stringByString(fingering: current)
                    } label: {
                        Label("逐弦试听", systemImage: "play.fill")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundColor(Palette.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 17)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 17, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                }

                // CAGED 五把位（大三和弦）
                if type == .major {
                    cagedSection
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("当前调弦 标准调弦")
                        .font(.system(size: 16))
                        .foregroundColor(Palette.subInk)
                    Text("E2 · A2 · D3 · G3 · B3 · E4")
                        .font(.system(size: 16, design: .monospaced))
                        .foregroundColor(Palette.subInk)
                    if thumbFretting {
                        Text("已允许拇指按弦：6 弦低品位可用拇指勾按。")
                            .font(.system(size: 14))
                            .foregroundColor(Palette.morandiSlate)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
    }

    private func filterLabel(text: String) -> some View {
        HStack(spacing: 6) {
            Text(text)
                .font(.system(size: 17, weight: .semibold))
            Image(systemName: "chevron.down")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundColor(Palette.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 15)
        .background(Palette.card)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(Palette.line.opacity(0.6), lineWidth: 1))
    }

    private var cagedSection: some View {
        let shapes = ChordLibrary.cagedShapes(rootPC: rootPC)
        return VStack(alignment: .leading, spacing: 12) {
            Text("CAGED 五把位")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(Palette.ink)
            VStack(spacing: 10) {
                HStack {
                    Text("CAGED 串联 · \(NoteNames.name(pc: rootPC)) 大三和弦")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    HStack(spacing: 5) {
                        Circle().fill(Palette.accent).frame(width: 9, height: 9)
                        Text("根音").font(.system(size: 14)).foregroundColor(Palette.subInk)
                    }
                }
                HorizontalFretboard(
                    dots: shapes.flatMap { _, f in
                        f.frets.enumerated().compactMap { s, fret -> (Int, Int, Bool, String?)? in
                            guard fret >= 0 else { return nil }
                            return (s, fret, (standardTuningMidi[s] + fret) % 12 == rootPC, nil)
                        }
                    },
                    maxFret: 15,
                    highlightRange: highlightRange(for: shapes)
                )
                .frame(height: 128)
            }
            .padding(16)
            .xpCard(radius: 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(Array(shapes.enumerated()), id: \.offset) { i, shape in
                        Button {
                            AudioSynth.shared.strum(fingering: shape.1)
                        } label: {
                            VStack(spacing: 4) {
                                ChordDiagram(fingering: shape.1, rootPC: rootPC, compact: true)
                                    .frame(width: 104, height: 118)
                                Text(shape.0)
                                    .font(.system(size: 16, weight: .bold))
                                    .foregroundColor(i == 0 ? Palette.accent : Palette.ink)
                            }
                            .padding(10)
                            .background(i == 0
                                        ? Palette.morandiDustyPink.opacity(0.28)
                                        : Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(i == 0 ? Palette.accent : Palette.line.opacity(0.6),
                                        lineWidth: i == 0 ? 2 : 1))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Text("点任意把位卡片可以听这个把位的扫弦。")
                .font(.system(size: 14))
                .foregroundColor(Palette.subInk)
        }
    }

    private func highlightRange(for shapes: [(String, Fingering)]) -> ClosedRange<Int>? {
        guard let first = shapes.first?.1 else { return nil }
        let lo = max(1, first.minFret == 0 ? 1 : first.minFret)
        let hi = min(15, max(lo, first.maxFret))
        return lo...hi
    }
}
