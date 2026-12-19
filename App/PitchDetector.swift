import Foundation
import AVFoundation

/// 麦克风实时音高检测：归一化自相关 + 抛物线插值。
final class PitchDetector: ObservableObject {
    @Published var frequency: Double? = nil
    @Published var level: Float = 0          // 0...1 音量电平
    @Published var isRunning = false
    @Published var permissionDenied = false

    private let engine = AVAudioEngine()
    private var smoothed: Double? = nil

    func start() {
        guard !isRunning else { return }
        let session = AVAudioSession.sharedInstance()
        session.requestRecordPermission { [weak self] granted in
            DispatchQueue.main.async {
                guard let self else { return }
                if granted {
                    self.permissionDenied = false
                    self.beginCapture()
                } else {
                    self.permissionDenied = true
                }
            }
        }
    }

    private func beginCapture() {
        do {
            let session = AVAudioSession.sharedInstance()
            // mode 用 .default 而不是 .measurement：measurement 会压低/关掉输出处理，
            // 导致聆听时参考音几乎听不见；defaultToSpeaker 保证外放
            try session.setCategory(.playAndRecord, mode: .default,
                                    options: [.defaultToSpeaker])
            try session.setActive(true)
            AudioSynth.shared.recordingActive = true
            // 会话切到 playAndRecord 后，合成引擎可能被系统停掉，
            // 立刻确认它在新会话下跑着，聆听中点「听听」参考音才能外放
            AudioSynth.shared.ensureStarted()
        } catch { }
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { [weak self] buffer, _ in
            self?.analyze(buffer: buffer, sampleRate: format.sampleRate)
        }
        do {
            try engine.start()
            isRunning = true
        } catch {
            isRunning = false
        }
    }

    func stop() {
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        // 切回 .playback，保证之后节拍器/扫弦/参考音正常外放且不受静音开关影响
        AudioSynth.shared.configureForPlayback()
        isRunning = false
        frequency = nil
        level = 0
        smoothed = nil
    }

    private func analyze(buffer: AVAudioPCMBuffer, sampleRate: Double) {
        guard let ch = buffer.floatChannelData?[0] else { return }
        let n = Int(buffer.frameLength)
        guard n > 1024 else { return }
        var samples = [Float](repeating: 0, count: n)
        var sumSq: Float = 0
        for i in 0..<n {
            samples[i] = ch[i]
            sumSq += ch[i] * ch[i]
        }
        let rms = sqrt(sumSq / Float(n))
        DispatchQueue.main.async { [weak self] in
            self?.level = min(1, rms * 6)
        }
        guard rms > 0.012 else {
            DispatchQueue.main.async { [weak self] in
                self?.frequency = nil
                self?.smoothed = nil
            }
            return
        }
        // 去直流
        let mean = samples.reduce(0, +) / Float(n)
        for i in 0..<n { samples[i] -= mean }

        // 吉他音域约 60Hz（Drop 调低音）~ 500Hz（1弦高把位）
        let minLag = max(2, Int(sampleRate / 520))
        let maxLag = min(n / 2, Int(sampleRate / 58))
        guard maxLag > minLag else { return }

        // 归一化自相关
        var corr = [Float](repeating: 0, count: maxLag + 2)
        var energy0: Float = 0
        for i in 0..<n { energy0 += samples[i] * samples[i] }
        guard energy0 > 0 else { return }
        for lag in minLag...maxLag {
            var sum: Float = 0
            var energyLag: Float = 0
            let limit = n - lag
            for i in 0..<limit {
                sum += samples[i] * samples[i + lag]
                energyLag += samples[i + lag] * samples[i + lag]
            }
            let denom = sqrt(energy0 * energyLag)
            corr[lag] = denom > 0 ? sum / denom : 0
        }
        // 找第一个足够强的峰，避免倍频误判
        var bestLag = -1
        var bestVal: Float = 0
        for lag in minLag...maxLag where corr[lag] > bestVal {
            bestVal = corr[lag]
            bestLag = lag
        }
        guard bestLag > 0, bestVal > 0.55 else {
            DispatchQueue.main.async { [weak self] in self?.frequency = nil }
            return
        }
        // 若半周期处也有强峰，优先取更短周期（防低八度误判的反向检查从略，取全局最强）
        var lag = Double(bestLag)
        // 抛物线插值细化
        if bestLag > minLag && bestLag < maxLag {
            let a = Double(corr[bestLag - 1]), b = Double(corr[bestLag]), c = Double(corr[bestLag + 1])
            let denom = a - 2 * b + c
            if denom != 0 {
                lag += 0.5 * (a - c) / denom
            }
        }
        let freq = sampleRate / lag
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if let s = self.smoothed, abs(log2(freq / s)) < 0.5 {
                self.smoothed = s * 0.55 + freq * 0.45
            } else {
                self.smoothed = freq
            }
            self.frequency = self.smoothed
        }
    }
}
