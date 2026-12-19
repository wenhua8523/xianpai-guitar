import SwiftUI
import UIKit

struct TunerView: View {
    @Binding var showSettings: Bool
    @StateObject private var detector = PitchDetector()
    @AppStorage("tuningPresetID") private var presetID = "standard"
    @State private var capo = 0
    @State private var autoMode = true
    @State private var selectedString = 0 // 0 = 6弦
    @State private var lastInTuneString: Int? = nil

    private var preset: TuningPreset {
        tuningPresets.first { $0.id == presetID } ?? tuningPresets[0]
    }
    /// 目标 MIDI（含变调夹）
    private func targetMidi(string: Int) -> Int { preset.midi[string] + capo }

    /// 当前判定：最接近的弦与音分偏差
    private var reading: (string: Int, cents: Double, freq: Double)? {
        guard let freq = detector.frequency, freq > 0 else { return nil }
        let midiFloat = NoteNames.midi(freq: freq)
        if autoMode {
            var best: (Int, Double)? = nil
            for s in 0..<6 {
                let cents = (midiFloat - Double(targetMidi(string: s))) * 100
                if best == nil || abs(cents) < abs(best!.1) { best = (s, cents) }
            }
            guard let b = best, abs(b.1) <= 100 else { return nil }
            return (b.0, b.1, freq)
        } else {
            let cents = (midiFloat - Double(targetMidi(string: selectedString))) * 100
            guard abs(cents) <= 100 else { return nil }
            return (selectedString, cents, freq)
        }
    }

    private var hintText: String {
        if detector.permissionDenied {
            return "麦克风权限没开，去系统设置里允许弦外使用麦克风。"
        }
        if !detector.isRunning {
            return "点开始聆听，拨一根弦就能调。"
        }
        guard let r = reading else {
            return detector.level < 0.08
                ? "声音有点轻，靠近一点再拨一根弦。"
                : "没听清是哪根弦，再拨一次试试。"
        }
        if abs(r.cents) <= 5 { return "准了，就是这个音。" }
        return r.cents < 0 ? "偏低了，弦钮往紧里拧一点。" : "偏高了，弦钮往松里退一点。"
    }

    var body: some View {
        GeometryReader { geo in
            // 按可用高度自适应：表盘和间距随屏幕缩小，保证一屏显示全部
            let dialH = min(198, max(136, geo.size.height * 0.235))
            let gap: CGFloat = geo.size.height < 720 ? 8 : 12
            let stringH: CGFloat = geo.size.height < 720 ? 52 : 60
            ScrollView(showsIndicators: false) {
            VStack(spacing: gap) {
                PageHeader(title: "调音器", showSettings: $showSettings)

                HStack(spacing: 12) {
                    Menu {
                        ForEach(tuningPresets) { p in
                            Button {
                                presetID = p.id
                            } label: {
                                if p.id == presetID {
                                    Label(p.name, systemImage: "checkmark")
                                } else {
                                    Text(p.name)
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 6) {
                            Text(preset.name)
                                .font(.system(size: 17, weight: .semibold))
                            Image(systemName: "chevron.down")
                                .font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundColor(Palette.ink)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 14)
                        .background(Palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                    Spacer()
                    HStack(spacing: 0) {
                        Button { capo = max(0, capo - 1) } label: {
                            Image(systemName: "minus")
                                .frame(width: 44, height: 48)
                        }
                        .disabled(capo == 0)
                        Divider().frame(height: 26)
                        Text(capo == 0 ? "变调夹" : "夹 \(capo) 品")
                            .font(.system(size: 17, weight: .semibold))
                            .frame(minWidth: 76)
                        Divider().frame(height: 26)
                        Button { capo = min(7, capo + 1) } label: {
                            Image(systemName: "plus")
                                .frame(width: 44, height: 48)
                        }
                        .disabled(capo == 7)
                    }
                    // 白底卡片 + 橙红字（与左边「标准调弦」同为白底风格）
                    .foregroundColor(Palette.accent)
                    .background(Palette.card)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                }

                // 表盘卡片
                VStack(spacing: 0) {
                    HStack {
                        HStack(spacing: 7) {
                            Circle()
                                .fill(detector.isRunning ? Palette.accent : Palette.subInk.opacity(0.4))
                                .frame(width: 10, height: 10)
                            Text("440 Hz")
                                .font(.system(size: 15, weight: .semibold, design: .monospaced))
                                .foregroundColor(Palette.subInk)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Palette.cardSoft)
                        .clipShape(Capsule())
                        Spacer()
                        Button {
                            autoMode.toggle()
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: autoMode ? "checkmark.circle.fill" : "circle")
                                    .foregroundColor(autoMode ? Palette.accent : Palette.subInk)
                                Text("自动")
                                    .font(.system(size: 17, weight: .semibold))
                                    .foregroundColor(Palette.ink)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                            .background(Palette.card)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                        }
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 16)

                    TunerDial(cents: reading?.cents,
                              inTune: (reading.map { abs($0.cents) <= 5 } ?? false),
                              noteName: reading.map { NoteNames.midiName(targetMidi(string: $0.string)) },
                              placeholder: autoMode ? "拨一根弦" : NoteNames.midiName(targetMidi(string: selectedString)))
                        .frame(height: dialH)
                        .padding(.horizontal, 10)

                    VStack(spacing: 6) {
                        if let r = reading {
                            Text("\(r.cents >= 0 ? "+" : "")\(Int(r.cents.rounded())) 音分")
                                .font(.system(size: 21, weight: .semibold, design: .rounded))
                                .foregroundColor(abs(r.cents) <= 5 ? Palette.greenDeep : Palette.ink)
                            Text(String(format: "%.1f Hz", r.freq))
                                .font(.system(size: 17, design: .monospaced))
                                .foregroundColor(Palette.subInk)
                        } else {
                            Text("-- 音分")
                                .font(.system(size: 21, weight: .semibold, design: .rounded))
                                .foregroundColor(Palette.subInk.opacity(0.7))
                            Text("-- Hz")
                                .font(.system(size: 17, design: .monospaced))
                                .foregroundColor(Palette.subInk)
                        }
                    }
                    .padding(.bottom, capo > 0 ? 10 : 14)

                    // 变调夹状态行：与右上角品数同步，右边可归零
                    if capo > 0 {
                        HStack(spacing: 8) {
                            Image(systemName: "music.note.list")
                                .foregroundColor(Palette.accent)
                            Text("变调夹 · 第 \(capo) 品")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(Palette.accent)
                            Spacer()
                            Button {
                                capo = 0
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 12, weight: .bold))
                                    Text("归零")
                                        .font(.system(size: 15, weight: .semibold))
                                }
                                .foregroundColor(Palette.accent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Palette.card)
                                .clipShape(Capsule())
                                .overlay(Capsule().stroke(Palette.accent.opacity(0.45), lineWidth: 1))
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Palette.accentSoft.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .padding(.horizontal, 14)
                        .padding(.bottom, 14)
                    }
                }
                .xpCard(radius: 26)

                Text(hintText)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(Palette.ink)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 24)

                // 六根弦
                HStack(spacing: 9) {
                    ForEach(0..<6, id: \.self) { s in
                        let isActive = reading?.string == s
                        let isSelected = !autoMode && selectedString == s
                        VStack(spacing: 7) {
                            Button {
                                autoMode = false
                                selectedString = s
                            } label: {
                                ZStack(alignment: .topLeading) {
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(isActive && abs(reading?.cents ?? 99) <= 5
                                              ? Palette.green.opacity(0.35)
                                              : (isSelected ? Palette.accentSoft : Palette.card))
                                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .stroke(isActive ? Palette.accent : Palette.line.opacity(0.6),
                                                    lineWidth: isActive ? 2 : 1))
                                    Circle()
                                        .fill(isActive ? Palette.accent : Palette.line)
                                        .frame(width: 9, height: 9)
                                        .padding(8)
                                    Text(NoteNames.name(pc: targetMidi(string: s)))
                                        .font(.system(size: 23, weight: .bold, design: .rounded))
                                        .foregroundColor(Palette.ink)
                                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                                }
                                .frame(height: stringH)
                            }
                            .buttonStyle(.plain)
                            Text("第 \(6 - s) 弦")
                                .font(.system(size: 14))
                                .foregroundColor(Palette.subInk)
                        }
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        AudioSynth.shared.referenceTone(midi: targetMidi(string: autoMode ? (reading?.string ?? 0) : selectedString))
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "speaker.wave.2.fill")
                                .foregroundColor(Palette.accent)
                            Text("听听 \(NoteNames.midiName(targetMidi(string: autoMode ? (reading?.string ?? 0) : selectedString)))")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(Palette.ink)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Palette.card)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                    Button {
                        if detector.isRunning {
                            detector.stop()
                        } else {
                            detector.start()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: detector.isRunning ? "stop.fill" : "mic.fill")
                            Text(detector.isRunning ? "停止聆听" : "开始聆听")
                                .font(.system(size: 18, weight: .bold))
                        }
                        .foregroundColor(detector.isRunning ? Palette.ink : .white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(detector.isRunning ? Palette.green : Palette.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                    }
                }
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 66)
            .frame(minHeight: geo.size.height, alignment: .top)
            }
        }
        .onAppear {
            detector.start()
        }
        .onDisappear {
            detector.stop()
        }
        .onChange(of: reading?.string) { _, newValue in
            checkInTuneHaptic()
            _ = newValue
        }
        .onChange(of: reading?.cents) { _, _ in
            checkInTuneHaptic()
        }
    }

    private func checkInTuneHaptic() {
        guard let r = reading, abs(r.cents) <= 5 else {
            if reading == nil || abs(reading?.cents ?? 99) > 12 {
                lastInTuneString = nil
            }
            return
        }
        if lastInTuneString != r.string {
            lastInTuneString = r.string
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }
}

/// 半圆刻度表盘：-100 ~ +100 音分，拨片指示点沿弧移动
struct TunerDial: View {
    let cents: Double?
    let inTune: Bool
    let noteName: String?
    let placeholder: String

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let center = CGPoint(x: w / 2, y: h * 0.92)
            let radius = min(w * 0.40, h * 0.86)
            ZStack {
                // 刻度
                ForEach(-10...10, id: \.self) { i in
                    let angle = Double(i) / 10.0 * 75.0 // -75°...75°
                    let isMajor = i % 5 == 0
                    let len: CGFloat = isMajor ? 20 : 11
                    Path { p in
                        let a = (angle - 90) * Double.pi / 180
                        let x1 = center.x + radius * CGFloat(cos(a))
                        let y1 = center.y + radius * CGFloat(sin(a))
                        let x2 = center.x + (radius - len) * CGFloat(cos(a))
                        let y2 = center.y + (radius - len) * CGFloat(sin(a))
                        p.move(to: CGPoint(x: x1, y: y1))
                        p.addLine(to: CGPoint(x: x2, y: y2))
                    }
                    .stroke(i == 0 ? Palette.greenDeep : Palette.subInk.opacity(0.55),
                            lineWidth: isMajor ? 2.4 : 1.6)
                }
                Text("-100")
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(Palette.subInk)
                    .position(x: center.x - radius * 0.98, y: center.y - radius * 0.16)
                Text("0")
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(Palette.subInk)
                    .position(x: center.x, y: center.y - radius + 34)
                Text("+100")
                    .font(.system(size: 15, design: .monospaced))
                    .foregroundColor(Palette.subInk)
                    .position(x: center.x + radius * 0.98, y: center.y - radius * 0.16)

                // 中心音名：检测到显示大音名，未检测显示浅色占位
                Group {
                    if let noteName {
                        Text(noteName)
                            .font(.system(size: 54, weight: .bold, design: .rounded))
                            .foregroundColor(inTune ? Palette.greenDeep : Palette.ink)
                    } else {
                        VStack(spacing: 4) {
                            PickGlyph(size: 22, color: Palette.subInk.opacity(0.45))
                            Text(placeholder)
                                .font(.system(size: 20, weight: .semibold, design: .rounded))
                                .foregroundColor(Palette.subInk.opacity(0.6))
                        }
                    }
                }
                .frame(height: 64)
                .position(x: center.x, y: center.y - radius * 0.42)

                // 拨片指示点
                let clamped = max(-100, min(100, cents ?? 0))
                let angle = clamped / 100 * 75
                let a = (angle - 90) * Double.pi / 180
                let px = center.x + (radius + 26) * CGFloat(cos(a))
                let py = center.y + (radius + 26) * CGFloat(sin(a))
                PickGlyph(size: 34, color: inTune ? Palette.greenDeep : Palette.accent)
                    .rotationEffect(.degrees(angle))
                    .position(x: px, y: py)
                    .opacity(cents == nil ? 0.35 : 1)
                    .animation(.easeOut(duration: 0.18), value: clamped)
            }
        }
    }
}
