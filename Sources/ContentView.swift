import SwiftUI

enum AppTab: String, CaseIterable, Identifiable {
    case scan = "Quét", create = "Tạo QR", fun = "Vui nhộn", history = "Lịch sử", settings = "Theme"
    var id: String { rawValue }
    var icon: String { switch self { case .scan: return "viewfinder"; case .create: return "qrcode"; case .fun: return "sparkles"; case .history: return "clock.arrow.circlepath"; case .settings: return "slider.horizontal.3" } }
}

struct ContentView: View {
    @State private var selection: AppTab = .scan
    @EnvironmentObject private var preferences: ThemePreferences
    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 0) {
                header
                Group {
                    switch selection {
                    case .scan: QRScannerView()
                    case .create: QRGeneratorView()
                    case .fun: FunQRView()
                    case .history: HistoryView()
                    case .settings: ThemeSettingsView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                dock
            }
        }
        .tint(preferences.palette.colors.first ?? .cyan)
    }
    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("ScannerQR").font(.system(size: 24, weight: .heavy, design: .rounded))
                    Text("THEME V4.0").font(.system(size: 9, weight: .bold, design: .rounded)).padding(.horizontal, 8).padding(.vertical, 5).background(.white.opacity(0.09), in: Capsule()).foregroundStyle(preferences.palette.colors[0])
                }
                Text("Made by HMTCoder").font(.caption).foregroundStyle(.white.opacity(0.5))
            }
            Spacer()
            Image(systemName: "qrcode.viewfinder").font(.title2).foregroundStyle(preferences.palette.colors[0])
        }.foregroundStyle(.white).padding(.horizontal, 22).padding(.top, 12).padding(.bottom, 12)
    }
    private var dock: some View {
        HStack(spacing: 3) {
            ForEach(AppTab.allCases) { tab in
                Button { selection = tab } label: {
                    VStack(spacing: 5) {
                        Image(systemName: tab.icon).font(.system(size: 17, weight: .semibold))
                        Text(tab.rawValue).font(.system(size: 9, weight: .medium)).lineLimit(1)
                    }
                    .foregroundStyle(selection == tab ? preferences.palette.colors[0] : .white.opacity(0.58))
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background(selection == tab ? .white.opacity(0.08) : .clear, in: RoundedRectangle(cornerRadius: 15))
                }.buttonStyle(NeonButtonStyle())
            }
        }.padding(7).rgbCard(radius: 24).padding(.horizontal, 16).padding(.bottom, 8)
    }
}
