import SwiftUI

final class MetronomeModel: ObservableObject {
    @Published var bpm: Double = 120
    @Published var beatsPerBar: Int = 4
    @Published var beatUnit: Int = 4
    @Published var sound: AudioSynth.ClickSound = .stick
    @Published var isPlaying = false
    @Published var currentBeat = -1
    @Published var pendulumAngle: Double = 0

    private var timer: Timer?
    private var startTime: Date?
    private var lastBeatIndex = -1

    var meterLabel: String { "\(beatsPerBar)/\(beatUnit)" }
    var meterName: String {
        switch beatUnit {
        case 2: return "二分音符拍"
        case 4: return "四分音符拍"
        case 8: return "八分音符拍"
        default: return ""
        }
    }

    func toggle() {
        isPlaying ? stop() : start()
    }

    func start() {
        AudioSynth.shared.ensureStarted()
        isPlaying = true
        startTime = Date()
        lastBeatIndex = -1
        currentBeat = -1
        timer?.invalidate()
        let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(t, forMode: .common)
        timer = t
        tick()
    }

    func stop() {
        isPlaying = false
        timer?.invalidate()
        timer = nil
        currentBeat = -1
        pendulumAngle = 0
        lastBeatIndex = -1
    }

    private func tick() {
        guard isPlaying, let start = startTime else { return }
        let interval = 60.0 / bpm
        let elapsed = Date().timeIntervalSince(start)
        let beatFloat = elapsed / interval
        let beatIndex = Int(floor(beatFloat))
        // 摆针：每拍从一侧摆到另一侧
        let phase = beatFloat - floor(beatFloat)
        let swing = cos(phase * Double.pi) // 1 → -1
        let direction: Double = beatIndex % 2 == 0 ? 1 : -1
        pendulumAngle = 26 * swing * direction
        if beatIndex != lastBeatIndex {
            lastBeatIndex = beatIndex
            let beat = ((beatIndex % beatsPerBar) + beatsPerBar) % beatsPerBar
            currentBeat = beat
            AudioSynth.shared.click(sound: sound, accent: beat == 0)
        }
    }

    /// 改 BPM 时保持相位连续
    func setBPM(_ newValue: Double) {
        let clamped = max(30, min(300, newValue))
        if isPlaying, let start = startTime {
            let oldInterval = 60.0 / bpm
            let elapsed = Date().timeIntervalSince(start)
            let beatFloat = elapsed / oldInterval
            bpm = clamped
            let newInterval = 60.0 / bpm
            startTime = Date().addingTimeInterval(-beatFloat * newInterval)
        } else {
            bpm = clamped
        }
    }
}

struct MetronomeView: View {
    @Binding var showSettings: Bool
    @StateObject private var model = MetronomeModel()
    @State private var mode = 0 // 0 摆针 1 圆盘
    @State private var tapTimes: [Date] = []
    @State private var showMeterPicker = false
    @State private var showSoundPicker = false

    private let meters: [(Int, Int)] = [(2, 4), (3, 4), (4, 4), (6, 8), (3, 8), (5, 4), (7, 8), (12, 8)]

    var body: some View {
        GeometryReader { geo in
            // 摆针/圆盘高度随屏幕自适应，保证一屏显示全部
            let stageH = min(268, max(190, geo.size.height * 0.33))
            let gap: CGFloat = geo.size.height < 720 ? 8 : 12
            ScrollView(showsIndicators: false) {
            VStack(spacing: gap) {
                PageHeader(title: "节拍器", showSettings: $showSettings)

                // 模式切换
                HStack(spacing: 0) {
                    ForEach(0..<2, id: \.self) { i in
                        Button {
                            mode = i
                        } label: {
                            Text(i == 0 ? "摆针" : "圆盘")
                                .font(.system(size: 17, weight: mode == i ? .bold : .medium))
                                .foregroundColor(mode == i ? Palette.ink : Palette.subInk)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(mode == i ? Palette.card : Color.clear)
                                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(5)
                .background(Palette.cardSoft)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))

                if mode == 0 {
                    PendulumView(angle: model.pendulumAngle, bpm: Int(model.bpm))
                        .frame(height: stageH)
                } else {
                    DiscView(bpm: Int(model.bpm), isPlaying: model.isPlaying,
                             currentBeat: model.currentBeat, beatsPerBar: model.beatsPerBar) {
                        model.toggle()
                    }
                    .frame(height: stageH)
                }

                if mode == 0 {
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Button { model.toggle() } label: {
                            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 26, weight: .bold))
                                .foregroundColor(Palette.ink)
                        }
                        Text("\(Int(model.bpm))")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.ink)
                        Text("BPM")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Palette.subInk)
                    }
                    beatDots
                }

                // BPM 滑杆
                HStack(spacing: 14) {
                    Button { model.setBPM(model.bpm - 1) } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Palette.ink)
                            .frame(width: 56, height: 56)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                    VStack(spacing: 4) {
                        Slider(value: Binding(get: { model.bpm },
                                              set: { model.setBPM($0.rounded()) }),
                               in: 30...300)
                            .tint(Palette.accent)
                        HStack {
                            Text("30").font(.system(size: 14)).foregroundColor(Palette.subInk)
                            Spacer()
                            Text("300").font(.system(size: 14)).foregroundColor(Palette.subInk)
                        }
                    }
                    Button { model.setBPM(model.bpm + 1) } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(Palette.ink)
                            .frame(width: 56, height: 56)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                }

                HStack(spacing: 12) {
                    Button { showMeterPicker = true } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("拍号").font(.system(size: 15)).foregroundColor(Palette.subInk)
                                Text(model.meterLabel)
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundColor(Palette.ink)
                                Text(model.meterName).font(.system(size: 14)).foregroundColor(Palette.subInk)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(Palette.subInk)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .xpCard(radius: 18)
                    }
                    .buttonStyle(.plain)
                    Button { showSoundPicker = true } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text("声音").font(.system(size: 15)).foregroundColor(Palette.subInk)
                                Text(model.sound.rawValue)
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundColor(Palette.ink)
                                Text("点选试听").font(.system(size: 14)).foregroundColor(Palette.subInk)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(Palette.subInk)
                        }
                        .padding(16)
                        .frame(maxWidth: .infinity)
                        .xpCard(radius: 18)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    tapTempo()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "hand.tap.fill")
                        Text("跟着手指点出速度")
                            .font(.system(size: 19, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Palette.accent)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 66)
            .frame(minHeight: geo.size.height, alignment: .top)
            }
        }
        .onDisappear { model.stop() }
        .confirmationDialog("选择拍号", isPresented: $showMeterPicker, titleVisibility: .visible) {
            ForEach(Array(meters.enumerated()), id: \.offset) { _, m in
                Button("\(m.0)/\(m.1)") {
                    model.beatsPerBar = m.0
                    model.beatUnit = m.1
                    if model.isPlaying { model.stop(); model.start() }
                }
            }
            Button("取消", role: .cancel) {}
        }
        .confirmationDialog("选择声音", isPresented: $showSoundPicker, titleVisibility: .visible) {
            ForEach(AudioSynth.ClickSound.allCases) { s in
                Button(s.rawValue) {
                    model.sound = s
                    AudioSynth.shared.click(sound: s, accent: true)
                }
            }
            Button("取消", role: .cancel) {}
        }
    }

    private var beatDots: some View {
        HStack(spacing: 16) {
            ForEach(0..<model.beatsPerBar, id: \.self) { i in
                Circle()
                    .fill(model.currentBeat == i
                          ? (i == 0 ? Palette.accent : Palette.greenDeep)
                          : Palette.line)
                    .frame(width: model.currentBeat == i ? 16 : 12,
                           height: model.currentBeat == i ? 16 : 12)
                    .animation(.easeOut(duration: 0.12), value: model.currentBeat)
            }
        }
        .frame(height: 18)
    }

    private func tapTempo() {
        let now = Date()
        tapTimes = tapTimes.filter { now.timeIntervalSince($0) < 2.5 }
        tapTimes.append(now)
        if tapTimes.count >= 2 {
            let intervals = zip(tapTimes.dropFirst(), tapTimes).map { $0.timeIntervalSince($1) }
            let avg = intervals.reduce(0, +) / Double(intervals.count)
            if avg > 0.15 {
                model.setBPM((60 / avg).rounded())
            }
        }
        AudioSynth.shared.click(sound: model.sound, accent: false)
    }
}

/// 梯形摆针节拍器
struct PendulumView: View {
    let angle: Double
    let bpm: Int
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let bodyW = min(w * 0.62, 260)
            let bodyH = h * 0.96
            let cx = w / 2
            let topY: CGFloat = 6
            ZStack {
                // 机身
                Trapezoid()
                    .fill(Palette.cardSoft)
                    .overlay(Trapezoid().stroke(Palette.ink.opacity(0.75), lineWidth: 2))
                    .frame(width: bodyW, height: bodyH)
                    .position(x: cx, y: topY + bodyH / 2)
                Trapezoid()
                    .fill(Palette.card)
                    .frame(width: bodyW * 0.72, height: bodyH * 0.80)
                    .position(x: cx, y: topY + bodyH * 0.47)
                // 刻度
                ForEach([40, 80, 120, 160, 200, 240], id: \.self) { mark in
                    let frac = CGFloat(mark - 30) / 270
                    let y = topY + bodyH * (0.16 + frac * 0.52)
                    HStack(spacing: 6) {
                        Text("\(mark)")
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundColor(Palette.subInk)
                            .frame(width: 34, alignment: .trailing)
                        Rectangle()
                            .fill(Palette.subInk.opacity(0.6))
                            .frame(width: 26, height: 1.4)
                    }
                    .position(x: cx - bodyW * 0.16, y: y)
                }
                // 摆杆（绕底部支点旋转）
                ZStack {
                    Rectangle()
                        .fill(Palette.ink)
                        .frame(width: 2.4, height: bodyH * 0.78)
                        .offset(y: -bodyH * 0.39)
                    // 摆锤滑块，位置随 BPM 上下
                    let frac = CGFloat(max(30, min(300, bpm)) - 30) / 270
                    RoundedRectangle(cornerRadius: 5)
                        .fill(Palette.accent)
                        .overlay(
                            Rectangle().fill(Color.white).frame(width: 14, height: 2.4)
                        )
                        .frame(width: 30, height: 38)
                        .offset(y: -bodyH * (0.72 - frac * 0.48))
                }
                .position(x: cx, y: topY + bodyH * 0.90)
                .rotationEffect(.degrees(angle), anchor: .center)
                // 支点
                Circle()
                    .stroke(Palette.ink, lineWidth: 2.4)
                    .background(Circle().fill(Palette.card))
                    .frame(width: 20, height: 20)
                    .position(x: cx, y: topY + bodyH * 0.90)
                Circle()
                    .fill(Palette.ink)
                    .frame(width: 6, height: 6)
                    .position(x: cx, y: topY + bodyH * 0.90)
            }
        }
    }
}

struct Trapezoid: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let inset = rect.width * 0.20
        p.move(to: CGPoint(x: rect.minX + inset, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX - inset, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// 圆盘模式
struct DiscView: View {
    let bpm: Int
    let isPlaying: Bool
    let currentBeat: Int
    let beatsPerBar: Int
    var onTap: () -> Void
    var body: some View {
        GeometryReader { geo in
            let d = min(geo.size.width * 0.86, geo.size.height * 0.98)
            ZStack {
                Circle()
                    .fill(Palette.green)
                    .overlay(Circle().stroke(Palette.ink.opacity(0.8), lineWidth: 2))
                    .frame(width: d, height: d)
                VStack(spacing: 4) {
                    Text("\(bpm)")
                        .font(.system(size: 92, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 0.10, green: 0.12, blue: 0.05))
                    Text("BPM")
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(Color(red: 0.10, green: 0.12, blue: 0.05).opacity(0.75))
                    Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundColor(Color(red: 0.10, green: 0.12, blue: 0.05))
                        .padding(.top, 8)
                    HStack(spacing: 14) {
                        ForEach(0..<beatsPerBar, id: \.self) { i in
                            Circle()
                                .fill(currentBeat == i
                                      ? Color(red: 0.10, green: 0.12, blue: 0.05)
                                      : Color(red: 0.10, green: 0.12, blue: 0.05).opacity(0.3))
                                .frame(width: 13, height: 13)
                        }
                    }
                    .padding(.top, 14)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Circle())
            .onTapGesture { onTap() }
        }
    }
}
