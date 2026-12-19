import SwiftUI

struct ContentView: View {
    @State private var tab = 0
    @State private var showSettings = false

    private let tabs: [(String, String)] = [
        ("调音器", "tuningfork"),
        ("节拍器", "metronome"),
        ("和弦库", "square.grid.3x3.fill"),
        ("节奏型", "music.note.list"),
        ("乐理", "circle.circle"),
    ]

    var body: some View {
        ZStack(alignment: .bottom) {
            Palette.bg.ignoresSafeArea()
            Group {
                switch tab {
                case 0: TunerView(showSettings: $showSettings)
                case 1: MetronomeView(showSettings: $showSettings)
                case 2: ChordsView(showSettings: $showSettings)
                case 3: RhythmView(showSettings: $showSettings)
                default: TheoryView(showSettings: $showSettings)
                }
            }
            tabBar
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
    }

    private var tabBar: some View {
        HStack(spacing: 2) {
            ForEach(0..<tabs.count, id: \.self) { i in
                Button {
                    tab = i
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: tabs[i].1)
                            .font(.system(size: 21, weight: .medium))
                        Text(tabs[i].0)
                            .font(.system(size: 13, weight: tab == i ? .bold : .medium))
                    }
                    .foregroundColor(tab == i ? Palette.tabSelectedFg : Palette.subInk)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(tab == i ? Palette.tabSelectedBg : Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(6)
        .background(Palette.card.opacity(0.96))
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous)
            .stroke(Palette.line.opacity(0.55), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.10), radius: 16, x: 0, y: 6)
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
    }
}
