import Foundation
import AVFoundation

/// 合成音引擎：Karplus-Strong 拨弦、节拍音、切音噪声。
/// 所有声音实时合成，无需音频素材文件。
final class AudioSynth {
    static let shared = AudioSynth()
    private let engine = AVAudioEngine()
    private let player = AVAudioPlayerNode()
    private let sampleRate: Double = 44100
    private var bufferCache: [String: AVAudioPCMBuffer] = [:]
    /// 调音器录音中时为 true：此时保持 .playAndRecord，不切回 .playback
    var recordingActive = false

    private init() {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 1
        player.volume = 1
        // 中断/路由变化后引擎可能被系统停掉，恢复时自动重启
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let self,
                  let typeRaw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  AVAudioSession.InterruptionType(rawValue: typeRaw) == .ended else { return }
            self.ensureStarted()
        }
        NotificationCenter.default.addObserver(
            forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
        ) { [weak self] _ in
            self?.ensureStarted()
        }
    }

    /// 配置音频会话并确保引擎在跑。每次播放前都调用（幂等、开销小），
    /// 避免会话被调音器/系统改掉或引擎被停后一直无声。
    func ensureStarted() {
        let session = AVAudioSession.sharedInstance()
        do {
            if recordingActive {
                // 录音中：保持 playAndRecord 并强制走扬声器，参考音也能外放。
                // 类别或模式任一不对都重设（只查类别会漏掉 .measurement 残留）
                if session.category != .playAndRecord || session.mode != .default {
                    try session.setCategory(.playAndRecord, mode: .default,
                                            options: [.defaultToSpeaker])
                }
                try session.overrideOutputAudioPort(.speaker)
            } else if session.category != .playback || session.mode != .default {
                // .playback 不受静音开关影响
                try session.setCategory(.playback, mode: .default, options: [])
            }
            try session.setActive(true)
        } catch { }
        if !engine.isRunning {
            engine.prepare()
            do { try engine.start() } catch { }
        }
        if engine.isRunning && !player.isPlaying {
            player.play()
        }
    }

    /// 停止录音后切回纯播放会话
    func configureForPlayback() {
        recordingActive = false
        ensureStarted()
    }

    private func makeBuffer(samples: [Float]) -> AVAudioPCMBuffer? {
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format,
                                            frameCapacity: AVAudioFrameCount(samples.count)) else { return nil }
        buffer.frameLength = AVAudioFrameCount(samples.count)
        if let ch = buffer.floatChannelData?[0] {
            for i in 0..<samples.count { ch[i] = samples[i] }
        }
        return buffer
    }

    private func play(_ buffer: AVAudioPCMBuffer?, delay: Double = 0, volume: Float = 1) {
        guard let buffer else { return }
        ensureStarted()
        if delay <= 0 {
            schedule(buffer, volume: volume)
        } else {
            // 延迟播放（扫弦/分解/连播）到点时再确认一次会话与引擎，
            // 防止等待期间引擎被系统停掉导致后面的音全哑
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self else { return }
                self.ensureStarted()
                self.schedule(buffer, volume: volume)
            }
        }
    }

    private func schedule(_ buffer: AVAudioPCMBuffer, volume: Float) {
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        // 双保险：schedule 后确保 player 真的在播
        if engine.isRunning && !player.isPlaying {
            player.play()
        }
    }

    // MARK: 拨弦（Karplus-Strong）
    func pluck(midi: Int, delay: Double = 0, volume: Float = 0.9, bright: Bool = true) {
        let key = "pluck-\(midi)-\(bright)"
        if let cached = bufferCache[key] {
            play(cached, delay: delay, volume: volume)
            return
        }
        let freq = NoteNames.freq(midi: Double(midi))
        let duration = 2.2
        let count = Int(sampleRate * duration)
        let period = max(2, Int(sampleRate / freq))
        var ring = [Float](repeating: 0, count: period)
        // 初始噪声激励（带一点低通让音色更像尼龙/钢弦）
        var last: Float = 0
        for i in 0..<period {
            let noise = Float.random(in: -1...1)
            last = bright ? noise * 0.7 + last * 0.3 : noise * 0.4 + last * 0.6
            ring[i] = last
        }
        var samples = [Float](repeating: 0, count: count)
        var idx = 0
        let damping: Float = bright ? 0.996 : 0.994
        for i in 0..<count {
            let cur = ring[idx]
            let next = ring[(idx + 1) % period]
            let v = damping * 0.5 * (cur + next)
            ring[idx] = v
            samples[i] = cur * 0.85
            idx = (idx + 1) % period
        }
        // 尾部淡出
        let fade = Int(sampleRate * 0.15)
        for i in 0..<fade {
            samples[count - 1 - i] *= Float(i) / Float(fade)
        }
        if let buffer = makeBuffer(samples: samples) {
            bufferCache[key] = buffer
            play(buffer, delay: delay, volume: volume)
        }
    }

    /// 参考音（纯净正弦+泛音，方便对音）
    func referenceTone(midi: Int) {
        let key = "ref-\(midi)"
        if let cached = bufferCache[key] { play(cached); return }
        let freq = NoteNames.freq(midi: Double(midi))
        let count = Int(sampleRate * 1.6)
        var samples = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            let env = min(1.0, t * 30) * exp(-t * 1.6)
            let v = sin(2 * Double.pi * freq * t) * 0.75
                + sin(2 * Double.pi * freq * 2 * t) * 0.18
                + sin(2 * Double.pi * freq * 3 * t) * 0.06
            samples[i] = Float(v * env * 0.8)
        }
        if let buffer = makeBuffer(samples: samples) {
            bufferCache[key] = buffer
            play(buffer)
        }
    }

    /// 扫弦：down 从低音弦到高音弦，up 反向且略轻
    func strum(fingering: Fingering, down: Bool = true, delay: Double = 0, volume: Float = 0.9) {
        let midis = fingering.midis()
        var order = Array(0..<6)
        if !down { order.reverse() }
        var d = delay
        for s in order {
            if let m = midis[s] {
                pluck(midi: m, delay: d, volume: down ? volume : volume * 0.8)
                d += down ? 0.028 : 0.022
            }
        }
    }

    /// 分解：逐弦依次拨
    func arpeggio(fingering: Fingering, interval: Double = 0.32) {
        let midis = fingering.midis()
        var d = 0.0
        for s in 0..<6 {
            if let m = midis[s] {
                pluck(midi: m, delay: d)
                d += interval
            }
        }
    }

    /// 逐弦试听：每根弦间隔更长
    func stringByString(fingering: Fingering) {
        arpeggio(fingering: fingering, interval: 0.55)
    }

    // MARK: 节拍音
    enum ClickSound: String, CaseIterable, Identifiable {
        case stick = "鼓棒"
        case wood = "木鱼"
        case electronic = "电子音"
        case shaker = "沙锤"
        var id: String { rawValue }
    }

    func click(sound: ClickSound, accent: Bool) {
        let key = "click-\(sound.rawValue)-\(accent)"
        if let cached = bufferCache[key] { play(cached, volume: accent ? 1 : 0.8); return }
        var samples: [Float] = []
        switch sound {
        case .stick:
            let freq = accent ? 2100.0 : 1600.0
            let count = Int(sampleRate * 0.07)
            samples = (0..<count).map { i in
                let t = Double(i) / sampleRate
                return Float(sin(2 * Double.pi * freq * t) * exp(-t * 90) * 0.9)
            }
        case .wood:
            let freq = accent ? 880.0 : 660.0
            let count = Int(sampleRate * 0.12)
            samples = (0..<count).map { i in
                let t = Double(i) / sampleRate
                let v = sin(2 * Double.pi * freq * t) + 0.4 * sin(2 * Double.pi * freq * 2.76 * t)
                return Float(v * exp(-t * 45) * 0.7)
            }
        case .electronic:
            let freq = accent ? 1568.0 : 1046.0
            let count = Int(sampleRate * 0.09)
            samples = (0..<count).map { i in
                let t = Double(i) / sampleRate
                let sq = sin(2 * Double.pi * freq * t) >= 0 ? 1.0 : -1.0
                return Float(sq * exp(-t * 55) * 0.45)
            }
        case .shaker:
            let count = Int(sampleRate * 0.09)
            var last: Float = 0
            samples = (0..<count).map { i in
                let t = Double(i) / sampleRate
                let noise = Float.random(in: -1...1)
                let hp = noise - last * 0.6
                last = noise
                return hp * Float(exp(-t * 40)) * 0.65
            }
        }
        if let buffer = makeBuffer(samples: samples) {
            bufferCache[key] = buffer
            play(buffer, volume: accent ? 1 : 0.8)
        }
    }

    /// 切音（闷扫噪声）
    func muteStrum(delay: Double = 0) {
        let key = "mute"
        if let cached = bufferCache[key] { play(cached, delay: delay, volume: 0.7); return }
        let count = Int(sampleRate * 0.11)
        var last: Float = 0
        var samples = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let t = Double(i) / sampleRate
            let noise = Float.random(in: -1...1)
            last = noise * 0.35 + last * 0.65
            samples[i] = last * Float(exp(-t * 35)) * 0.9
        }
        if let buffer = makeBuffer(samples: samples) {
            bufferCache[key] = buffer
            play(buffer, delay: delay, volume: 0.7)
        }
    }
}
