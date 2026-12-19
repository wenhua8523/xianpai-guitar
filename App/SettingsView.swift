import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("appearance") private var appearance = "system"
    @AppStorage("thumbFretting") private var thumbFretting = true
    @AppStorage("tuningPresetID") private var presetID = "standard"
    @State private var page: SettingsPage? = nil

    enum SettingsPage: String, Identifiable {
        case tuning, watch, help, privacy, about
        var id: String { rawValue }
        var title: String {
            switch self {
            case .tuning: return "调弦管理"
            case .watch: return "Apple Watch 抬腕调音"
            case .help: return "帮助"
            case .privacy: return "隐私"
            case .about: return "关于弦外"
            }
        }
    }

    private var currentPreset: TuningPreset {
        tuningPresets.first { $0.id == presetID } ?? tuningPresets[0]
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 18) {
                    // 免费说明卡
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("全部功能免费开放")
                                .font(.system(size: 24, weight: .bold, design: .rounded))
                                .foregroundColor(Palette.ink)
                            Text("调音、节拍、和弦、节奏、乐理，没有付费墙，也没有试用倒计时，打开就能用。")
                                .font(.system(size: 15))
                                .foregroundColor(Palette.subInk)
                        }
                        Spacer()
                        PickGlyph(size: 52)
                            .rotationEffect(.degrees(12))
                    }
                    .padding(20)
                    .background(Palette.morandiSage.opacity(0.22))
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Palette.morandiSage.opacity(0.5), lineWidth: 1))

                    VStack(spacing: 0) {
                        settingRow(icon: "circle.lefthalf.filled", color: Palette.accent, title: "外观") {
                            Menu {
                                Button("跟随系统") { appearance = "system" }
                                Button("浅色") { appearance = "light" }
                                Button("深色") { appearance = "dark" }
                            } label: {
                                HStack(spacing: 5) {
                                    Text(appearanceName).foregroundColor(Palette.subInk)
                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 12))
                                        .foregroundColor(Palette.subInk)
                                }
                            }
                        }
                        Divider().padding(.leading, 68)
                        settingRow(icon: "globe", color: Palette.greenDeep, title: "语言") {
                            Text("跟随系统").foregroundColor(Palette.subInk)
                        }
                    }
                    .xpCard(radius: 20)

                    VStack(spacing: 0) {
                        Button { page = .tuning } label: {
                            settingRow(icon: "guitars", color: Palette.accent, title: "调弦管理") {
                                HStack(spacing: 6) {
                                    Text(currentPreset.name).foregroundColor(Palette.subInk)
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(Palette.subInk)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 68)
                        settingRow(icon: "hand.raised.fill", color: Palette.greenDeep,
                                   title: "和弦库允许拇指按弦") {
                            Toggle("", isOn: $thumbFretting)
                                .labelsHidden()
                                .tint(Palette.accent)
                        }
                        Divider().padding(.leading, 68)
                        Button { page = .watch } label: {
                            settingRow(icon: "applewatch", color: Palette.accent,
                                       title: "Apple Watch 抬腕调音") {
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundColor(Palette.subInk)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .xpCard(radius: 20)

                    VStack(spacing: 0) {
                        Button { page = .help } label: {
                            settingRow(icon: "questionmark.circle.fill", color: Palette.accent, title: "帮助") {
                                chevron
                            }
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 68)
                        Button { page = .privacy } label: {
                            settingRow(icon: "lock.fill", color: Palette.greenDeep, title: "隐私") {
                                chevron
                            }
                        }
                        .buttonStyle(.plain)
                        Divider().padding(.leading, 68)
                        Button { page = .about } label: {
                            settingRow(icon: "info.circle.fill", color: Palette.accent, title: "关于") {
                                chevron
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .xpCard(radius: 20)

                    Text("弦外 1.0 · 愿你每次拨弦都准")
                        .font(.system(size: 14))
                        .foregroundColor(Palette.subInk)
                        .padding(.top, 4)
                }
                .padding(18)
            }
            .background(Palette.bg)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(Palette.accent)
                            .frame(width: 38, height: 38)
                            .background(Palette.card)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Palette.line.opacity(0.6), lineWidth: 1))
                    }
                }
            }
            .sheet(item: $page) { p in
                SettingsDetailPage(page: p, presetID: $presetID)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var appearanceName: String {
        switch appearance {
        case "light": return "浅色"
        case "dark": return "深色"
        default: return "跟随系统"
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(Palette.subInk)
    }

    private func settingRow<Accessory: View>(icon: String, color: Color, title: String,
                                             @ViewBuilder accessory: () -> Accessory) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 19, weight: .semibold))
                .foregroundColor(.white)
                .frame(width: 40, height: 40)
                .background(color)
                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
            Text(title)
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(Palette.ink)
            Spacer()
            accessory()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

struct SettingsDetailPage: View {
    let page: SettingsView.SettingsPage
    @Binding var presetID: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Text(page.title)
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundColor(Palette.ink)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(Palette.ink)
                            .frame(width: 38, height: 38)
                            .background(Palette.cardSoft)
                            .clipShape(Circle())
                    }
                }
                content
                Spacer(minLength: 20)
            }
            .padding(22)
        }
        .background(Palette.bg)
    }

    @ViewBuilder
    private var content: some View {
        switch page {
        case .tuning:
            VStack(spacing: 10) {
                ForEach(tuningPresets) { preset in
                    Button {
                        presetID = preset.id
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(preset.name)
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(Palette.ink)
                                Text(preset.label)
                                    .font(.system(size: 15, design: .monospaced))
                                    .foregroundColor(Palette.subInk)
                            }
                            Spacer()
                            if preset.id == presetID {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(Palette.accent)
                                    .font(.system(size: 22))
                            }
                        }
                        .padding(16)
                        .xpCard(radius: 17)
                    }
                    .buttonStyle(.plain)
                }
                Text("选好的调弦会同步到调音器页。")
                    .font(.system(size: 15))
                    .foregroundColor(Palette.subInk)
            }
        case .watch:
            VStack(alignment: .leading, spacing: 14) {
                paragraph("手表版还在路上。")
                paragraph("第一版弦外先把手机上的调音、节拍、和弦、节奏和乐理做扎实，Apple Watch 抬腕调音暂时还没有，咱不假装有。")
                paragraph("现在调音时把手机放在音孔附近，自动模式会认出你拨的是哪根弦，调准了会震一下提醒你。")
            }
        case .help:
            VStack(alignment: .leading, spacing: 14) {
                paragraph("调音：打开调音器页就会开始聆听，拨一根弦，指针回到中间、变绿就是准了。偏低往紧拧，偏高往松退。")
                paragraph("节拍器：摆针和圆盘两种样子，滑杆调速度，也可以跟着手指点出速度。")
                paragraph("和弦库：选根音和类型看指法图，点按法左右切换把位，听扫弦、听分解、逐弦试听都在图下面。")
                paragraph("节奏型：按风格筛选，点进任意一个可以选示范和弦、调速度播放。")
                paragraph("乐理：点五度圈换调，看顺阶和弦与经典进行，点播放连播试听。")
            }
        case .privacy:
            VStack(alignment: .leading, spacing: 14) {
                paragraph("弦外不联网、不收集任何数据。")
                paragraph("麦克风只在调音器页打开时用于实时分析音高，声音不会被录制、保存或上传，离开调音器页就停止聆听。")
                paragraph("你的设置（外观、调弦等）只保存在这台手机本地。")
            }
        case .about:
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 14) {
                    PickGlyph(size: 54).rotationEffect(.degrees(12))
                    VStack(alignment: .leading, spacing: 4) {
                        Text("弦外")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundColor(Palette.ink)
                        Text("吉他工具箱 · 版本 1.0")
                            .font(.system(size: 15))
                            .foregroundColor(Palette.subInk)
                    }
                }
                paragraph("弦外是一款为练琴日常做的小工具：调音、节拍、和弦、节奏、乐理五件套，打开就能用，全部免费。")
                paragraph("所有声音都是实时合成的，不占地方，也不联网。愿你每次拨弦都准，每次扫弦都稳。")
            }
        }
    }

    private func paragraph(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 17))
            .foregroundColor(Palette.ink)
            .lineSpacing(6)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
