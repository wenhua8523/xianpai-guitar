import SwiftUI

final class RhythmPlayer: ObservableObject {
    @Published var playingID: String? = nil
    @Published var activeStep: Int? = nil
    @Published var bpm: Int = 90
    @Published var chordName = "C"
    private var timer: Timer?
    private var stepIndex = 0
    private var pattern: RhythmPattern?

    var isPlaying: Bool { playingID != nil }

    func toggle(pattern: RhythmPattern) {
        if playingID == pattern.id {
            stop()
        } else {
            start(pattern: pattern)
        }
    }

    func start(pattern: RhythmPattern) {
        stop()
        self.pattern = pattern
        playingID = pattern.id
        stepIndex = 0
        AudioSynth.shared.ensureStarted()
        scheduleTimer()
        playStep()
    }

    func setBPM(_ value: Int) {
        bpm = max(40, min(200, value))
        if isPlaying { scheduleTimer() }
    }

    private func scheduleTimer() {
        timer?.invalidate()
        guard let pattern else { return }
        let stepDuration = 60.0 / Double(bpm) * pattern.beatsPerBar / Double(pattern.steps.count)
        let t = Timer(timeInterval: stepDuration, repeats: true) { [weak self] _ in
            self?.advance()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func advance() {
        guard let pattern else { return }
        stepIndex = (stepIndex + 1) % pattern.steps.count
        playStep()
    }

    private func playStep() {
        guard let pattern else { return }
        activeStep = stepIndex
        let step = pattern.steps[stepIndex]
        let chord = Chord.parse(chordName) ?? Chord(rootPC: 0, type: .major)
        let fingering = ChordLibrary.fingerings(for: chord, limit: 1).first
            ?? Fingering(frets: [-1, 3, 2, 0, 1, 0])
        switch step {
        case .down:
            AudioSynth.shared.strum(fingering: fingering, down: true)
        case .up:
            AudioSynth.shared.strum(fingering: fingering, down: false, volume: 0.75)
        case .mute:
            AudioSynth.shared.muteStrum()
        case .root:
            if let bass = fingering.bassMidi() {
                AudioSynth.shared.pluck(midi: bass, volume: 1)
            }
        case .pick(let string):
            let idx = 6 - string
            if idx >= 0 && idx < 6, let midi = fingering.midis()[idx] {
                AudioSynth.shared.pluck(midi: midi)
            } else if let bass = fingering.bassMidi() {
                AudioSynth.shared.pluck(midi: bass + 12)
            }
        case .rest:
            break
        }
        // 每小节第一步加节拍提示
        if stepIndex == 0 {
            AudioSynth.shared.click(sound: .stick, accent: true)
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        playingID = nil
        activeStep = nil
        pattern = nil
    }
}

struct RhythmView: View {
    @Binding var showSettings: Bool
    @StateObject private var player = RhythmPlayer()
    @State private var category = "全部"
    @State private var selected: RhythmPattern? = nil

    private var filtered: [RhythmPattern] {
        category == "全部" ? RhythmLibrary.patterns
            : RhythmLibrary.patterns.filter { $0.category == category }
    }
    private var grouped: [(String, [RhythmPattern])] {
        var order: [String] = []
        var dict: [String: [RhythmPattern]] = [:]
        for p in filtered {
            if dict[p.category] == nil { order.append(p.category) }
            dict[p.category, default: []].append(p)
        }
        return order.map { ($0, dict[$0] ?? []) }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(title: "节奏型", showSettings: $showSettings)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(RhythmLibrary.categories, id: \.self) { c in
                            ChipButton(title: c, selected: category == c) {
                                category = c
                            }
                        }
                    }
                }

                ForEach(grouped, id: \.0) { group in
                    HStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(morandiColor(for: group.0))
                            .frame(width: 5, height: 22)
                        Text(group.0)
                            .font(.system(size: 19, weight: .semibold))
                            .foregroundColor(Palette.subInk)
                    }
                    .padding(.top, 4)

                    ForEach(group.1) { pattern in
                        Button {
                            selected = pattern
                            player.bpm = pattern.defaultBPM
                        } label: {
                            HStack(spacing: 16) {
                                StrumNotation(steps: pattern.steps, height: 58)
                                    .frame(width: 128)
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(pattern.name)
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundColor(Palette.ink)
                                        .multilineTextAlignment(.leading)
                                    Text("\(pattern.meter) · \(pattern.bpmRange.lowerBound)–\(pattern.bpmRange.upperBound) BPM")
                                        .font(.system(size: 16))
                                        .foregroundColor(Palette.subInk)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .foregroundColor(Palette.subInk)
                            }
                            .padding(16)
                            .xpCard(radius: 20)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 110)
        }
        .onDisappear { player.stop() }
        .sheet(item: $selected) { pattern in
            RhythmDetailView(pattern: pattern, player: player)
                .presentationDetents([.medium, .large])
        }
    }

    private func morandiColor(for category: String) -> Color {
        switch category {
        case "民谣": return Palette.morandiClay
        case "流行": return Palette.morandiMistBlue
        case "R&B / 慢摇": return Palette.morandiMauve
        case "摇滚": return Palette.morandiSlate
        case "放克": return Palette.morandiSage
        case "三拍子与 6/8": return Palette.morandiDustyPink
        default: return Palette.morandiLatte
        }
    }
}

struct RhythmDetailView: View {
    let pattern: RhythmPattern
    @ObservedObject var player: RhythmPlayer
    private let demoChords = ["C", "G", "Am", "F", "Em", "Dm"]

    var body: some View {
        VStack(spacing: 20) {
            Capsule()
                .fill(Palette.line)
                .frame(width: 44, height: 5)
                .padding(.top, 10)
            VStack(spacing: 6) {
                Text(pattern.name)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(Palette.ink)
                Text("\(pattern.meter) · 建议 \(pattern.bpmRange.lowerBound)–\(pattern.bpmRange.upperBound) BPM")
                    .font(.system(size: 16))
                    .foregroundColor(Palette.subInk)
            }
            StrumNotation(steps: pattern.steps,
                          activeIndex: player.playingID == pattern.id ? player.activeStep : nil,
                          height: 110)
                .padding(18)
                .background(Palette.morandiMistBlue.opacity(0.14))
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))

            HStack(spacing: 8) {
                ForEach(pattern.steps.indices, id: \.self) { i in
                    Text(pattern.steps[i].symbol)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(player.activeStep == i && player.playingID == pattern.id
                                         ? Palette.accent : Palette.subInk)
                        .frame(maxWidth: .infinity)
                }
            }

            HStack(spacing: 10) {
                Text("示范和弦")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(Palette.ink)
                ForEach(demoChords, id: \.self) { name in
                    ChipButton(title: name, selected: player.chordName == name) {
                        player.chordName = name
                    }
                }
            }

            HStack(spacing: 14) {
                Button { player.setBPM(player.bpm - 2) } label: {
                    Image(systemName: "minus")
                        .frame(width: 50, height: 50)
                        .background(Palette.cardSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                VStack(spacing: 2) {
                    Text("\(player.bpm)")
                        .font(.system(size: 34, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Text("BPM").font(.system(size: 13)).foregroundColor(Palette.subInk)
                }
                .frame(minWidth: 80)
                Slider(value: Binding(get: { Double(player.bpm) },
                                      set: { player.setBPM(Int($0.rounded())) }),
                       in: 40...200)
                    .tint(Palette.accent)
                Button { player.setBPM(player.bpm + 2) } label: {
                    Image(systemName: "plus")
                        .frame(width: 50, height: 50)
                        .background(Palette.cardSoft)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
            .foregroundColor(Palette.ink)

            Button {
                player.toggle(pattern: pattern)
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: player.playingID == pattern.id ? "stop.fill" : "play.fill")
                    Text(player.playingID == pattern.id ? "停止示范" : "播放示范")
                        .font(.system(size: 19, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 18)
                .background(player.playingID == pattern.id ? Palette.morandiSlate : Palette.accent)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            Spacer()
        }
        .padding(.horizontal, 22)
        .background(Palette.bg)
        .onDisappear { player.stop() }
    }
}
