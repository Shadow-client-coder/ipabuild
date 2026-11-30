import SwiftUI

struct FunQRView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var preferences: ThemePreferences
    @State private var mode = 0
    @State private var ssid = ""
    @State private var password = ""
    @State private var security = "WPA"
    @State private var name = ""
    @State private var phone = ""
    @State private var email = ""
    @State private var message = ""
    @State private var generated: UIImage?
    @State private var showSecret = false
    @State private var secret = "✨ Bạn thật tuyệt! Hãy gửi nụ cười này cho một người bạn hôm nay."

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(title: "QR vui nhộn", subtitle: "Chia sẻ Wi-Fi, lời nhắn bí mật hoặc danh thiếp")
                Picker("Loại QR", selection: $mode) {
                    Text("Wi-Fi").tag(0); Text("Bí mật").tag(1); Text("vCard").tag(2)
                }.pickerStyle(.segmented)
                VStack(alignment: .leading, spacing: 13) {
                    if mode == 0 { wifiForm }
                    else if mode == 1 { secretForm }
                    else { contactForm }
                }.padding(17).rgbCard()
                Button(action: create) { Label("TẠO QR", systemImage: "sparkles").font(.headline).frame(maxWidth: .infinity).padding(15).background(LinearGradient(colors: preferences.palette.colors, startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16)).foregroundStyle(.black) }.buttonStyle(NeonButtonStyle())
                if let generated {
                    VStack(spacing: 12) {
                        Image(uiImage: generated).interpolation(.none).resizable().scaledToFit().frame(width: 230, height: 230).padding(10).background(.white, in: RoundedRectangle(cornerRadius: 18))
                        if let imageData = generated.pngData() {
                            ShareLink(item: imageData, preview: SharePreview("ScannerQR", image: Image(uiImage: generated))) { Label("Chia sẻ QR", systemImage: "square.and.arrow.up") }.buttonStyle(.bordered)
                        }
                    }.frame(maxWidth: .infinity).padding().rgbCard()
                }
            }.padding(20)
        }.foregroundStyle(.white)
        .sheet(isPresented: $showSecret) { SecretMessageReveal(message: secret) }
    }
    private var wifiForm: some View {
        Group {
            field("Tên mạng Wi-Fi", text: $ssid, icon: "wifi")
            field("Mật khẩu", text: $password, icon: "key.fill", secure: true)
            Picker("Bảo mật", selection: $security) { Text("WPA / WPA2").tag("WPA"); Text("WEP").tag("WEP"); Text("Mở").tag("nopass") }.pickerStyle(.segmented)
            Text("Quét mã để kết nối Wi-Fi nhanh chóng.").font(.caption).foregroundStyle(.white.opacity(0.5))
        }
    }
    private var secretForm: some View {
        Group {
            Text("Viết điều dễ thương, lời tỏ tình hoặc câu đùa cho một chiếc QR bí mật.").font(.subheadline).foregroundStyle(.white.opacity(0.65))
            TextEditor(text: $secret).scrollContentBackground(.hidden).frame(height: 120).padding(9).background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 13))
        }
    }
    private var contactForm: some View {
        Group {
            field("Họ và tên", text: $name, icon: "person")
            field("Điện thoại", text: $phone, icon: "phone")
            field("Email", text: $email, icon: "envelope")
        }
    }
    private func field(_ title: String, text: Binding<String>, icon: String, secure: Bool = false) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(.cyan).frame(width: 20)
            if secure { SecureField(title, text: text) } else { TextField(title, text: text).textInputAutocapitalization(.never) }
        }.padding(13).background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 13))
    }
    private func escapeWiFi(_ value: String) -> String { value.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ";", with: "\\;").replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: ":", with: "\\:").replacingOccurrences(of: "\"", with: "\\\"") }
    private func create() {
        let payload: String
        switch mode {
        case 0:
            guard !ssid.isEmpty else { return }
            payload = "WIFI:T:\(security);S:\(escapeWiFi(ssid));P:\(escapeWiFi(password));;"
        case 1:
            guard !secret.isEmpty else { return }
            payload = "SCANNERQR:SECRET:\(secret)"
        default:
            payload = "BEGIN:VCARD\nVERSION:3.0\nFN:\(name)\nTEL:\(phone)\nEMAIL:\(email)\nEND:VCARD"
            guard !name.isEmpty else { return }
        }
        guard let image = QRImageFactory.make(text: payload) else { return }
        generated = image; history.add(payload, created: true)
        if mode == 1 { showSecret = true }
    }
}
