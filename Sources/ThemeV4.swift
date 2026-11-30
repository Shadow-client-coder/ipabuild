import SwiftUI
import UIKit

enum NeonPalette: String, CaseIterable, Identifiable {
    case cyber, sunset, ocean
    var id: String { rawValue }
    var title: String {
        switch self { case .cyber: return "Cyber"; case .sunset: return "Sunset"; case .ocean: return "Ocean" }
    }
    var colors: [Color] {
        switch self {
        case .cyber: return [Color(hex: 0x00F5FF), Color(hex: 0x9D4EDD), Color(hex: 0xFF2E93)]
        case .sunset: return [Color(hex: 0xFF6B35), Color(hex: 0xFF2E93), Color(hex: 0xFFD166)]
        case .ocean: return [Color(hex: 0x00D4FF), Color(hex: 0x2D6BFF), Color(hex: 0x36E0B8)]
        }
    }
}

final class ThemePreferences: ObservableObject {
    @Published var paletteName: String {
        didSet { UserDefaults.standard.set(paletteName, forKey: "neonPalette") }
    }
    @Published var rgbSpeed: Double {
        didSet { UserDefaults.standard.set(rgbSpeed, forKey: "rgbSpeed") }
    }
    @Published var hapticsEnabled: Bool {
        didSet { UserDefaults.standard.set(hapticsEnabled, forKey: "hapticsEnabled") }
    }
    init() {
        paletteName = UserDefaults.standard.string(forKey: "neonPalette") ?? NeonPalette.cyber.rawValue
        let savedSpeed = UserDefaults.standard.double(forKey: "rgbSpeed")
        rgbSpeed = savedSpeed == 0 ? 4 : savedSpeed
        hapticsEnabled = UserDefaults.standard.object(forKey: "hapticsEnabled") as? Bool ?? true
    }
    var palette: NeonPalette { NeonPalette(rawValue: paletteName) ?? .cyber }
}

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xff) / 255,
                  green: Double((hex >> 8) & 0xff) / 255,
                  blue: Double(hex & 0xff) / 255, opacity: 1)
    }
}

struct RGBBorder: ViewModifier {
    @EnvironmentObject private var preferences: ThemePreferences
    @State private var phase = false
    var radius: CGFloat = 22
    func body(content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: radius))
            .overlay {
                RoundedRectangle(cornerRadius: radius)
                    .stroke(AngularGradient(colors: preferences.palette.colors + [preferences.palette.colors[0]], center: .center, angle: .degrees(phase ? 360 : 0)), lineWidth: 1.2)
                    .shadow(color: preferences.palette.colors.first?.opacity(0.25) ?? .cyan, radius: 8)
                    .allowsHitTesting(false)
            }
            .onAppear { restartAnimation() }
            .onChange(of: preferences.rgbSpeed) { _ in restartAnimation() }
    }
    private func restartAnimation() {
        phase = false
        DispatchQueue.main.async {
            withAnimation(.linear(duration: preferences.rgbSpeed).repeatForever(autoreverses: false)) { phase = true }
        }
    }
}

extension View {
    func rgbCard(radius: CGFloat = 22) -> some View { modifier(RGBBorder(radius: radius)) }
}

struct ScreenBackground: View {
    var body: some View {
        ZStack {
            Color(hex: 0x07080F).ignoresSafeArea()
            RadialGradient(colors: [Color(hex: 0x15233E).opacity(0.6), .clear], center: .topTrailing, startRadius: 5, endRadius: 420).ignoresSafeArea()
        }
    }
}

struct ScreenHeader: View {
    var title: String
    var subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text(subtitle).font(.subheadline).foregroundStyle(.white.opacity(0.55))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct NeonButtonStyle: ButtonStyle {
    @EnvironmentObject private var preferences: ThemePreferences
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .shadow(color: preferences.palette.colors.first?.opacity(configuration.isPressed ? 0.65 : 0.25) ?? .cyan, radius: configuration.isPressed ? 16 : 8)
            .animation(.spring(response: 0.28, dampingFraction: 0.56), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { pressed in
                guard pressed, preferences.hapticsEnabled else { return }
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
            }
    }
}
