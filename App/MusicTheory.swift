import Foundation

// MARK: - 基础音高

enum NoteNames {
    static let sharp = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    static let flat  = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]
    static func name(pc: Int, preferFlat: Bool = false) -> String {
        let p = ((pc % 12) + 12) % 12
        return preferFlat ? flat[p] : sharp[p]
    }
    static func midiName(_ midi: Int) -> String {
        "\(name(pc: midi))\(midi / 12 - 1)"
    }
    static func freq(midi: Double, a4: Double = 440) -> Double {
        a4 * pow(2.0, (midi - 69.0) / 12.0)
    }
    static func midi(freq: Double, a4: Double = 440) -> Double {
        69.0 + 12.0 * log2(freq / a4)
    }
    static func pc(ofName name: String) -> Int? {
        if let i = sharp.firstIndex(of: name) { return i }
        if let i = flat.firstIndex(of: name) { return i }
        return nil
    }
}

/// 六根弦空弦 MIDI（6弦→1弦）
let standardTuningMidi = [40, 45, 50, 55, 59, 64] // E2 A2 D3 G3 B3 E4

struct TuningPreset: Identifiable, Hashable {
    let id: String
    let name: String
    let midi: [Int] // 6弦→1弦
    var label: String { midi.map { NoteNames.midiName($0) }.joined(separator: " · ") }
}

let tuningPresets: [TuningPreset] = [
    TuningPreset(id: "standard", name: "标准调弦", midi: [40, 45, 50, 55, 59, 64]),
    TuningPreset(id: "halfDown", name: "降半音", midi: [39, 44, 49, 54, 58, 63]),
    TuningPreset(id: "wholeDown", name: "降全音", midi: [38, 43, 48, 53, 57, 62]),
    TuningPreset(id: "dropD", name: "Drop D", midi: [38, 45, 50, 55, 59, 64]),
    TuningPreset(id: "dadgad", name: "DADGAD", midi: [38, 45, 50, 55, 57, 62]),
    TuningPreset(id: "openG", name: "Open G", midi: [38, 43, 50, 55, 59, 62]),
    TuningPreset(id: "openD", name: "Open D", midi: [38, 45, 50, 54, 57, 62]),
]

// MARK: - 和弦

enum ChordType: String, CaseIterable, Identifiable {
    case major, minor, dom7, maj7, min7, sus2, sus4, add9, dim, aug, m7b5, six, min6
    var id: String { rawValue }
    var suffix: String {
        switch self {
        case .major: return ""
        case .minor: return "m"
        case .dom7: return "7"
        case .maj7: return "maj7"
        case .min7: return "m7"
        case .sus2: return "sus2"
        case .sus4: return "sus4"
        case .add9: return "add9"
        case .dim: return "dim"
        case .aug: return "aug"
        case .m7b5: return "m7b5"
        case .six: return "6"
        case .min6: return "m6"
        }
    }
    var chineseName: String {
        switch self {
        case .major: return "大三和弦"
        case .minor: return "小三和弦"
        case .dom7: return "属七和弦"
        case .maj7: return "大七和弦"
        case .min7: return "小七和弦"
        case .sus2: return "挂二和弦"
        case .sus4: return "挂四和弦"
        case .add9: return "加九和弦"
        case .dim: return "减三和弦"
        case .aug: return "增三和弦"
        case .m7b5: return "半减七和弦"
        case .six: return "大六和弦"
        case .min6: return "小六和弦"
        }
    }
    /// 相对根音的半音
    var intervals: [Int] {
        switch self {
        case .major: return [0, 4, 7]
        case .minor: return [0, 3, 7]
        case .dom7: return [0, 4, 7, 10]
        case .maj7: return [0, 4, 7, 11]
        case .min7: return [0, 3, 7, 10]
        case .sus2: return [0, 2, 7]
        case .sus4: return [0, 5, 7]
        case .add9: return [0, 4, 7, 14]
        case .dim: return [0, 3, 6]
        case .aug: return [0, 4, 8]
        case .m7b5: return [0, 3, 6, 10]
        case .six: return [0, 4, 7, 9]
        case .min6: return [0, 3, 7, 9]
        }
    }
    /// 音级标记
    var degrees: [String] {
        switch self {
        case .major: return ["1", "3", "5"]
        case .minor: return ["1", "b3", "5"]
        case .dom7: return ["1", "3", "5", "b7"]
        case .maj7: return ["1", "3", "5", "7"]
        case .min7: return ["1", "b3", "5", "b7"]
        case .sus2: return ["1", "2", "5"]
        case .sus4: return ["1", "4", "5"]
        case .add9: return ["1", "3", "5", "9"]
        case .dim: return ["1", "b3", "b5"]
        case .aug: return ["1", "3", "#5"]
        case .m7b5: return ["1", "b3", "b5", "b7"]
        case .six: return ["1", "3", "5", "6"]
        case .min6: return ["1", "b3", "5", "6"]
        }
    }
}

struct Chord: Identifiable, Hashable {
    let rootPC: Int
    let type: ChordType
    var id: String { "\(rootPC)-\(type.rawValue)" }
    var rootName: String { NoteNames.name(pc: rootPC) }
    var name: String { rootName + type.suffix }
    var tonePCs: [Int] { type.intervals.map { (rootPC + $0) % 12 } }
    var toneNames: [String] {
        zip(tonePCs, type.degrees).map { "\(NoteNames.name(pc: $0.0)) \($0.1)" }
    }
    static func parse(_ s: String) -> Chord? {
        let roots = ["C#", "Db", "D#", "Eb", "F#", "Gb", "G#", "Ab", "A#", "Bb",
                     "C", "D", "E", "F", "G", "A", "B"]
        for r in roots where s.hasPrefix(r) {
            guard let pc = NoteNames.pc(ofName: r) else { continue }
            let rest = String(s.dropFirst(r.count))
            for t in ChordType.allCases where t.suffix == rest {
                return Chord(rootPC: pc, type: t)
            }
            if rest.isEmpty { return Chord(rootPC: pc, type: .major) }
        }
        return nil
    }
}

/// 一个按法：frets[0] 是 6 弦 … frets[5] 是 1 弦，-1 闷弦，0 空弦
struct Fingering: Identifiable, Hashable {
    let frets: [Int]
    var id: String { frets.map(String.init).joined(separator: ",") }
    var minFret: Int { frets.filter { $0 > 0 }.min() ?? 0 }
    var maxFret: Int { frets.max() ?? 0 }
    var isOpenPosition: Bool { minFret <= 1 }
    /// 每根弦的 MIDI（闷弦为 nil）
    func midis(tuning: [Int] = standardTuningMidi) -> [Int?] {
        zip(frets, tuning).map { f, open in f < 0 ? nil : open + f }
    }
    func bassMidi(tuning: [Int] = standardTuningMidi) -> Int? {
        midis(tuning: tuning).compactMap { $0 }.min()
    }
    /// 手指编号（按品位从低到高分配 1-4，横按同品同号）
    func fingers() -> [Int] {
        let pressed = Array(Set(frets.filter { $0 > 0 })).sorted()
        return frets.map { f in
            guard f > 0, let idx = pressed.firstIndex(of: f) else { return 0 }
            return min(idx + 1, 4)
        }
    }
    /// 横按：最低品位上 ≥3 根弦（或 ≥2 根且跨度大）
    var barreFret: Int? {
        let m = minFret
        guard m > 0 else { return nil }
        let count = frets.filter { $0 == m }.count
        return count >= 3 ? m : nil
    }
}

enum ChordLibrary {
    /// 常用开放把位按法（保证手感与习惯一致），其余把位由算法搜索补齐
    static let openShapes: [String: [[Int]]] = [
        "C-major": [[-1, 3, 2, 0, 1, 0]],
        "G-major": [[3, 2, 0, 0, 0, 3], [3, 2, 0, 0, 3, 3]],
        "D-major": [[-1, -1, 0, 2, 3, 2]],
        "A-major": [[-1, 0, 2, 2, 2, 0]],
        "E-major": [[0, 2, 2, 1, 0, 0]],
        "F-major": [[1, 3, 3, 2, 1, 1], [-1, -1, 3, 2, 1, 1]],
        "B-major": [[-1, 2, 4, 4, 4, 2]],
        "A-minor": [[-1, 0, 2, 2, 1, 0]],
        "E-minor": [[0, 2, 2, 0, 0, 0]],
        "D-minor": [[-1, -1, 0, 2, 3, 1]],
        "B-minor": [[-1, 2, 4, 4, 3, 2]],
        "F#-minor": [[2, 4, 4, 2, 2, 2]],
        "G7-dom7": [[3, 2, 0, 0, 0, 1]],
        "C7-dom7": [[-1, 3, 2, 3, 1, 0]],
        "D7-dom7": [[-1, -1, 0, 2, 1, 2]],
        "A7-dom7": [[-1, 0, 2, 0, 2, 0]],
        "E7-dom7": [[0, 2, 0, 1, 0, 0]],
        "B7-dom7": [[-1, 2, 1, 2, 0, 2]],
        "Cmaj7-maj7": [[-1, 3, 2, 0, 0, 0]],
        "Gmaj7-maj7": [[3, 2, 0, 0, 0, 2]],
        "Dmaj7-maj7": [[-1, -1, 0, 2, 2, 2]],
        "Fmaj7-maj7": [[-1, -1, 3, 2, 1, 0]],
        "Am7-min7": [[-1, 0, 2, 0, 1, 0]],
        "Em7-min7": [[0, 2, 2, 0, 3, 0], [0, 2, 0, 0, 0, 0]],
        "Dm7-min7": [[-1, -1, 0, 2, 1, 1]],
        "Bm7-min7": [[-1, 2, 4, 2, 3, 2]],
        "Asus2-sus2": [[-1, 0, 2, 2, 0, 0]],
        "Dsus2-sus2": [[-1, -1, 0, 2, 3, 0]],
        "Esus2-sus2": [[0, 2, 4, 4, 0, 0]],
        "Asus4-sus4": [[-1, 0, 2, 2, 3, 0]],
        "Dsus4-sus4": [[-1, -1, 0, 2, 3, 3]],
        "Esus4-sus4": [[0, 2, 2, 2, 0, 0]],
        "Cadd9-add9": [[-1, 3, 2, 0, 3, 3]],
        "Gadd9-add9": [[3, 0, 0, 2, 0, 3]],
    ]

    private static var fingeringCache: [String: [Fingering]] = [:]

    /// 为和弦生成多个把位按法：开放表优先，其余在各把位窗口内搜索最优指法
    static func fingerings(for chord: Chord, limit: Int = 5) -> [Fingering] {
        let cacheKey = "\(chord.id)-\(limit)"
        if let cached = fingeringCache[cacheKey] { return cached }
        let computed = computeFingerings(for: chord, limit: limit)
        fingeringCache[cacheKey] = computed
        return computed
    }

    private static func computeFingerings(for chord: Chord, limit: Int) -> [Fingering] {
        var result: [Fingering] = []
        var seen = Set<String>()
        let key = "\(chord.name)-\(chord.type.rawValue)"
        if let shapes = openShapes[key] {
            for s in shapes {
                let f = Fingering(frets: s)
                if seen.insert(f.id).inserted { result.append(f) }
            }
        }
        for base in [0, 2, 3, 5, 7, 8, 10, 12] {
            if result.count >= limit { break }
            if let best = search(chord: chord, base: base) {
                if seen.insert(best.id).inserted { result.append(best) }
            }
        }
        return Array(result.prefix(limit))
    }

    private static func search(chord: Chord, base: Int) -> Fingering? {
        let tones = Set(chord.tonePCs)
        // 每根弦的可选品位
        var options: [[Int]] = []
        for s in 0..<6 {
            var opts: [Int] = [-1]
            let lo = base == 0 ? 0 : base
            let hi = base == 0 ? 4 : base + 3
            for f in lo...hi where tones.contains((standardTuningMidi[s] + f) % 12) {
                opts.append(f)
            }
            if base > 0 && tones.contains(standardTuningMidi[s] % 12) && base <= 3 {
                opts.append(0)
            }
            options.append(opts)
        }
        var best: (score: Double, frets: [Int])? = nil
        var current = [Int](repeating: -1, count: 6)
        func evaluate() {
            let sounding = current.enumerated().filter { $0.element >= 0 }
            guard sounding.count >= 4 else { return }
            let pcs = Set(sounding.map { (standardTuningMidi[$0.offset] + $0.element) % 12 })
            // 必须包含根音与三音（挂留和弦为挂留音）
            guard pcs.contains(chord.rootPC) else { return }
            let thirdPC = (chord.rootPC + chord.type.intervals[1]) % 12
            guard pcs.contains(thirdPC) else { return }
            let pressed = current.filter { $0 > 0 }
            let span = (pressed.max() ?? 0) - (pressed.min() ?? 0)
            guard span <= 3 else { return }
            var score = Double(sounding.count) * 10
            // 低音是根音加分
            if let first = sounding.first,
               (standardTuningMidi[first.offset] + first.element) % 12 == chord.rootPC {
                score += 18
            }
            // 组成音齐全加分
            score += Double(pcs.intersection(tones).count) * 4
            // 空弦加分（好按），闷弦在中间扣分
            score += Double(current.filter { $0 == 0 }.count) * 2
            for i in 1..<5 where current[i] < 0 { score -= 6 }
            score -= Double(span) * 2
            score -= Double(pressed.min() ?? 0) * 0.4
            if best == nil || score > best!.score {
                best = (score, current)
            }
        }
        func dfs(_ string: Int) {
            if string == 6 { evaluate(); return }
            for opt in options[string] {
                current[string] = opt
                dfs(string + 1)
            }
            current[string] = -1
        }
        dfs(0)
        guard let b = best else { return nil }
        return Fingering(frets: b.frets)
    }

    /// CAGED 五把位（大三和弦）：返回 (指型名, 按法)，按把位从低到高排序
    static func cagedShapes(rootPC: Int) -> [(String, Fingering)] {
        func wrap(_ r: Int) -> Int { r < 0 ? r + 12 : r }
        let rE = wrap((rootPC - 4 + 12) % 12)          // 6弦根音品位
        let rA = wrap((rootPC - 9 + 12) % 12)          // 5弦根音品位
        let rD = wrap((rootPC - 2 + 12) % 12)          // 4弦根音品位
        let eShape = Fingering(frets: [rE, rE + 2, rE + 2, rE + 1, rE, rE])
        let aShape = Fingering(frets: [-1, rA, rA + 2, rA + 2, rA + 2, rA])
        let dShape = Fingering(frets: [-1, -1, rD, rD + 2, rD + 3, rD + 2])
        var cBase = rA; if cBase < 3 { cBase += 12 }
        let cShape = Fingering(frets: [-1, cBase, cBase - 1, cBase - 3, cBase - 2, cBase - 3])
        var gBase = rE; if gBase < 3 { gBase += 12 }
        let gShape = Fingering(frets: [gBase, gBase - 1, gBase - 3, gBase - 3, gBase - 3, gBase])
        let all: [(String, Fingering)] = [("C 型", cShape), ("A 型", aShape), ("G 型", gShape),
                                          ("E 型", eShape), ("D 型", dShape)]
        return all.sorted { $0.1.minFret < $1.1.minFret }
    }
}

// MARK: - 节奏型

enum StrumStep: Equatable {
    case down          // 下扫
    case up            // 上扫
    case mute          // 切音
    case root          // 根音单音
    case pick(Int)     // 分解：弦号 6...1
    case rest          // 休止（空扫）
    var symbol: String {
        switch self {
        case .down: return "↓"
        case .up: return "↑"
        case .mute: return "×"
        case .root: return "●"
        case .pick(let s): return "\(s)"
        case .rest: return "·"
        }
    }
}

struct RhythmPattern: Identifiable {
    let name: String
    let category: String
    let meter: String
    let bpmRange: ClosedRange<Int>
    let beatsPerBar: Double
    let steps: [StrumStep]
    var id: String { name }
    var defaultBPM: Int { (bpmRange.lowerBound + bpmRange.upperBound) / 2 }
}

enum RhythmLibrary {
    static let categories = ["全部", "民谣", "流行", "R&B / 慢摇", "摇滚", "放克", "三拍子与 6/8"]
    static let patterns: [RhythmPattern] = [
        .init(name: "民谣 · 四分下扫", category: "民谣", meter: "4/4", bpmRange: 70...120, beatsPerBar: 4,
              steps: [.down, .down, .down, .down]),
        .init(name: "民谣 · 3/4 华尔兹扫", category: "三拍子与 6/8", meter: "3/4", bpmRange: 70...130, beatsPerBar: 3,
              steps: [.root, .down, .up, .down, .up]),
        .init(name: "民谣 · 2/4 进行曲扫", category: "民谣", meter: "2/4", bpmRange: 80...140, beatsPerBar: 2,
              steps: [.down, .down, .up]),
        .init(name: "民谣 · 下下上", category: "民谣", meter: "4/4", bpmRange: 60...110, beatsPerBar: 4,
              steps: [.down, .down, .up, .down, .down, .up]),
        .init(name: "民谣 · 根音接扫弦", category: "民谣", meter: "4/4", bpmRange: 72...118, beatsPerBar: 4,
              steps: [.root, .down, .root, .down, .up]),
        .init(name: "民谣 · 经典前八后十六扫", category: "民谣", meter: "4/4", bpmRange: 72...114, beatsPerBar: 4,
              steps: [.down, .down, .up, .down, .up, .down, .up, .down, .up]),
        .init(name: "民谣 · 5323 双音主歌分解", category: "民谣", meter: "4/4", bpmRange: 62...102, beatsPerBar: 4,
              steps: [.pick(5), .pick(3), .pick(2), .pick(3), .pick(5), .pick(3), .pick(2), .pick(3)]),
        .init(name: "民谣 · 下下上 上下上", category: "民谣", meter: "4/4", bpmRange: 60...110, beatsPerBar: 4,
              steps: [.down, .down, .up, .rest, .up, .down, .up]),
        .init(name: "民谣 · 切音扫弦", category: "民谣", meter: "4/4", bpmRange: 70...120, beatsPerBar: 4,
              steps: [.down, .mute, .down, .up, .mute, .up]),
        .init(name: "民谣 · 乡村火车律动", category: "民谣", meter: "4/4", bpmRange: 72...108, beatsPerBar: 4,
              steps: [.root, .down, .up, .root, .down, .up, .root, .down, .up, .root, .down, .up]),
        .init(name: "民谣 · 英伦副歌切分扫", category: "民谣", meter: "4/4", bpmRange: 76...112, beatsPerBar: 4,
              steps: [.down, .down, .up, .rest, .up, .down, .up, .down, .up]),
        .init(name: "民谣 · 4323 分解", category: "民谣", meter: "4/4", bpmRange: 60...100, beatsPerBar: 4,
              steps: [.pick(4), .pick(3), .pick(2), .pick(3), .pick(4), .pick(3), .pick(2), .pick(3)]),
        .init(name: "流行 · 八分音符推进", category: "流行", meter: "4/4", bpmRange: 84...132, beatsPerBar: 4,
              steps: [.down, .up, .down, .up, .down, .up, .down, .up]),
        .init(name: "流行 · 主歌轻扫", category: "流行", meter: "4/4", bpmRange: 72...108, beatsPerBar: 4,
              steps: [.down, .rest, .down, .up, .rest, .up, .down, .up]),
        .init(name: "流行 · 副歌大扫", category: "流行", meter: "4/4", bpmRange: 88...140, beatsPerBar: 4,
              steps: [.down, .down, .down, .up, .down, .up, .down, .up]),
        .init(name: "流行 · 6323 分解", category: "流行", meter: "4/4", bpmRange: 66...104, beatsPerBar: 4,
              steps: [.pick(6), .pick(3), .pick(2), .pick(3), .pick(5), .pick(3), .pick(2), .pick(3)]),
        .init(name: "流行 · 切分律动", category: "流行", meter: "4/4", bpmRange: 80...124, beatsPerBar: 4,
              steps: [.down, .rest, .up, .down, .rest, .up, .down, .up]),
        .init(name: "R&B · 慢摇闷扫", category: "R&B / 慢摇", meter: "4/4", bpmRange: 60...96, beatsPerBar: 4,
              steps: [.down, .mute, .up, .mute, .down, .mute, .up, .mute]),
        .init(name: "R&B · 滑音切分", category: "R&B / 慢摇", meter: "4/4", bpmRange: 66...100, beatsPerBar: 4,
              steps: [.down, .up, .mute, .up, .down, .up, .mute, .up]),
        .init(name: "R&B · 5321 柔分解", category: "R&B / 慢摇", meter: "4/4", bpmRange: 58...92, beatsPerBar: 4,
              steps: [.pick(5), .pick(3), .pick(2), .pick(1), .pick(4), .pick(3), .pick(2), .pick(1)]),
        .init(name: "摇滚 · 强力八分", category: "摇滚", meter: "4/4", bpmRange: 100...160, beatsPerBar: 4,
              steps: [.down, .down, .down, .down, .down, .down, .down, .down]),
        .init(name: "摇滚 · 闷音推进", category: "摇滚", meter: "4/4", bpmRange: 96...150, beatsPerBar: 4,
              steps: [.down, .mute, .down, .mute, .down, .mute, .down, .down]),
        .init(name: "摇滚 · 朋克十六分", category: "摇滚", meter: "4/4", bpmRange: 120...180, beatsPerBar: 4,
              steps: [.down, .up, .down, .up, .down, .up, .down, .up, .down, .up, .down, .up, .down, .up, .down, .up]),
        .init(name: "放克 · 十六分鬼音", category: "放克", meter: "4/4", bpmRange: 84...120, beatsPerBar: 4,
              steps: [.down, .mute, .up, .mute, .down, .mute, .up, .down, .mute, .up, .mute, .down, .mute, .up, .mute, .up]),
        .init(name: "放克 · 切音上扫", category: "放克", meter: "4/4", bpmRange: 88...126, beatsPerBar: 4,
              steps: [.mute, .up, .mute, .up, .down, .mute, .up, .mute]),
        .init(name: "放克 · 律动扫弦", category: "放克", meter: "4/4", bpmRange: 90...128, beatsPerBar: 4,
              steps: [.down, .up, .mute, .up, .mute, .up, .down, .up]),
        .init(name: "三拍子 · 圆舞曲分解", category: "三拍子与 6/8", meter: "3/4", bpmRange: 80...140, beatsPerBar: 3,
              steps: [.pick(5), .pick(3), .pick(2), .pick(3), .pick(2), .pick(3)]),
        .init(name: "6/8 · 摇篮曲扫", category: "三拍子与 6/8", meter: "6/8", bpmRange: 50...90, beatsPerBar: 2,
              steps: [.down, .up, .up, .down, .up, .up]),
        .init(name: "6/8 · 分解琶音", category: "三拍子与 6/8", meter: "6/8", bpmRange: 52...96, beatsPerBar: 2,
              steps: [.pick(6), .pick(3), .pick(2), .pick(1), .pick(2), .pick(3)]),
        .init(name: "6/8 · 布鲁斯摇摆", category: "三拍子与 6/8", meter: "6/8", bpmRange: 56...104, beatsPerBar: 2,
              steps: [.down, .mute, .up, .down, .mute, .up]),
        .init(name: "民谣 · 拍弦律动", category: "民谣", meter: "4/4", bpmRange: 74...116, beatsPerBar: 4,
              steps: [.down, .mute, .down, .up, .mute, .down, .up]),
        .init(name: "流行 · 副歌切音扫", category: "流行", meter: "4/4", bpmRange: 86...130, beatsPerBar: 4,
              steps: [.down, .mute, .down, .up, .down, .mute, .up, .down]),
    ]
}

// MARK: - 乐理

enum ScaleType: String, CaseIterable, Identifiable {
    case major, naturalMinor, harmonicMinor, majorPentatonic, minorPentatonic
    var id: String { rawValue }
    var name: String {
        switch self {
        case .major: return "自然大调"
        case .naturalMinor: return "自然小调"
        case .harmonicMinor: return "和声小调"
        case .majorPentatonic: return "大调五声音阶"
        case .minorPentatonic: return "小调五声音阶"
        }
    }
    var intervals: [Int] {
        switch self {
        case .major: return [0, 2, 4, 5, 7, 9, 11]
        case .naturalMinor: return [0, 2, 3, 5, 7, 8, 10]
        case .harmonicMinor: return [0, 2, 3, 5, 7, 8, 11]
        case .majorPentatonic: return [0, 2, 4, 7, 9]
        case .minorPentatonic: return [0, 3, 5, 7, 10]
        }
    }
}

/// 五度圈顺序（C 在正上方，顺时针升五度）
enum CircleOfFifths {
    static let majorPCs = [0, 7, 2, 9, 4, 11, 6, 1, 8, 3, 10, 5]
    static let majorNames = ["C", "G", "D", "A", "E", "B", "Gb", "Db", "Ab", "Eb", "Bb", "F"]
    static let minorNames = ["Am", "Em", "Bm", "F#m", "C#m", "G#m", "D#m", "A#m", "Fm", "Cm", "Gm", "Dm"]
    static let signatures = ["无升降号", "1 个升号", "2 个升号", "3 个升号", "4 个升号", "5 个升号",
                             "6 个降号", "5 个降号", "4 个降号", "3 个降号", "2 个降号", "1 个降号"]
}

struct DiatonicChord: Identifiable {
    let degree: String      // I ii iii...
    let function: String    // 主 / 上主 / 中 ...
    let chord: Chord
    var id: String { degree + chord.name }
}

enum Theory {
    static func diatonic(rootPC: Int, minor: Bool, seventh: Bool) -> [DiatonicChord] {
        if !minor {
            let degrees = ["I", "ii", "iii", "IV", "V", "vi", "vii°"]
            let functions = ["主", "上主", "中", "下属", "属", "下中", "导"]
            let offsets = [0, 2, 4, 5, 7, 9, 11]
            let triads: [ChordType] = [.major, .minor, .minor, .major, .major, .minor, .dim]
            let sevenths: [ChordType] = [.maj7, .min7, .min7, .maj7, .dom7, .min7, .m7b5]
            return (0..<7).map { i in
                DiatonicChord(degree: degrees[i], function: functions[i],
                              chord: Chord(rootPC: (rootPC + offsets[i]) % 12,
                                           type: seventh ? sevenths[i] : triads[i]))
            }
        } else {
            let degrees = ["i", "ii°", "III", "iv", "v", "VI", "VII"]
            let functions = ["主", "上主", "中", "下属", "属", "下中", "下主"]
            let offsets = [0, 2, 3, 5, 7, 8, 10]
            let triads: [ChordType] = [.minor, .dim, .major, .minor, .minor, .major, .major]
            let sevenths: [ChordType] = [.min7, .m7b5, .maj7, .min7, .min7, .maj7, .dom7]
            return (0..<7).map { i in
                DiatonicChord(degree: degrees[i], function: functions[i],
                              chord: Chord(rootPC: (rootPC + offsets[i]) % 12,
                                           type: seventh ? sevenths[i] : triads[i]))
            }
        }
    }
}

struct Progression: Identifiable {
    let title: String
    let chords: [String] // C 调示例
    var id: String { title }
}

let classicProgressions: [Progression] = [
    Progression(title: "1-6-4-5 流行经典", chords: ["C", "Am", "F", "G"]),
    Progression(title: "2-5-1 爵士核心", chords: ["Dm", "G", "C"]),
    Progression(title: "1-5-6-4 流行四和弦", chords: ["C", "G", "Am", "F"]),
    Progression(title: "4-5-3-6 华语抒情", chords: ["F", "G", "Em", "Am"]),
    Progression(title: "1-5-6-3-4-1-4-5 卡农进行", chords: ["C", "G", "Am", "Em", "F", "C", "F", "G"]),
    Progression(title: "4-5-3-6-2-5-1 黄金七连", chords: ["F", "G", "Em", "Am", "Dm", "G", "C"]),
    Progression(title: "6-4-1-5 励志副歌", chords: ["Am", "F", "C", "G"]),
    Progression(title: "1-4-5-1 民谣三和弦", chords: ["C", "F", "G", "C"]),
    Progression(title: "1-6-2-5 爵士循环", chords: ["C", "Am", "Dm", "G"]),
    Progression(title: "1-4-6-5 轻快流行", chords: ["C", "F", "Am", "G"]),
    Progression(title: "6-2-5-1 小调爵士", chords: ["Am", "Dm", "G", "C"]),
    Progression(title: "1-3-4-5 复古摇滚", chords: ["C", "E", "F", "G"]),
]
