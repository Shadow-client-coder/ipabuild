import SwiftUI

struct ThemeSettingsView: View {
    @EnvironmentObject private var preferences: ThemePreferences
    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(title: "Cài đặt Theme", subtitle: "Tùy chỉnh ánh sáng neon theo phong cách của bạn")
                VStack(alignment: .leading, spacing: 16) {
                    Text("BẢNG MÀU NEON").font(.caption.bold()).foregroundStyle(.white.opacity(0.55))
                    ForEach(NeonPalette.allCases) { palette in
                        Button { preferences.paletteName = palette.rawValue } label: {
                            HStack {
                                HStack(spacing: 6) { ForEach(Array(palette.colors.enumerated()), id: \.offset) { _, color in Circle().fill(color).frame(width: 19, height: 19) } }
                                Text(palette.title).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                                Spacer()
                                if preferences.paletteName == palette.rawValue { Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.colors[0]) }
                            }.padding(13).background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }.padding(16).rgbCard()
                VStack(alignment: .leading, spacing: 14) {
                    HStack { Text("Tốc độ RGB"); Spacer(); Text("\(preferences.rgbSpeed, specifier: "%.1f") giây").foregroundStyle(.white.opacity(0.55)) }
                    Slider(value: $preferences.rgbSpeed, in: 2...10, step: 0.5)
                    Text("Thời gian một vòng chuyển màu quanh viền thẻ.").font(.caption).foregroundStyle(.white.opacity(0.45))
                }.padding(16).rgbCard()
                Toggle(isOn: $preferences.hapticsEnabled) { Label("Rung phản hồi", systemImage: "waveform") }.padding(16).rgbCard()
                VStack(spacing: 5) { Text("ScannerQR · Theme V4.0").font(.caption.bold()); Text("Made by HMTCoder").font(.caption).foregroundStyle(.white.opacity(0.5)) }.foregroundStyle(.white.opacity(0.8)).padding(.top, 8)
            }.padding(20)
        }.foregroundStyle(.white)
    }
}
