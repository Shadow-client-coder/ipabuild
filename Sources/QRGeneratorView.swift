import SwiftUI
import PhotosUI

struct QRGeneratorView: View {
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var preferences: ThemePreferences
    @State private var text = ""
    @State private var foreground = Color.black
    @State private var background = Color.white
    @State private var cornerRadius = 18.0
    @State private var logoItem: PhotosPickerItem?
    @State private var logo: UIImage?
    @State private var artPhoto: UIImage?
    @State private var isSharing = false
    @State private var copiedError: String?
    @State private var generated: UIImage?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(title: "Tạo mã QR", subtitle: "Biến link, lời nhắn hoặc ảnh thành QR")
                VStack(alignment: .leading, spacing: 12) {
                    Text("NỘI DUNG").font(.caption.bold()).foregroundStyle(.white.opacity(0.55))
                    TextEditor(text: $text).scrollContentBackground(.hidden).frame(minHeight: 90).padding(10).background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 15)).overlay(alignment: .topLeading) { if text.isEmpty { Text("Nhập URL hoặc nội dung bất kỳ…").font(.subheadline).foregroundStyle(.white.opacity(0.35)).padding(.horizontal, 15).padding(.vertical, 20).allowsHitTesting(false) } }
                    HStack(spacing: 14) { ColorPicker("Mã QR", selection: $foreground, supportsOpacity: false); ColorPicker("Nền", selection: $background, supportsOpacity: false) }.font(.caption)
                    HStack { Text("Bo góc thẻ"); Slider(value: $cornerRadius, in: 0...32); Text("\(Int(cornerRadius))").monospacedDigit() }.font(.caption)
                    HStack {
                        PhotosPicker(selection: $logoItem, matching: .images) { Label(logo == nil ? "Thêm logo" : "Đổi logo", systemImage: "photo") }
                        Spacer()
                        if logo != nil { Button("Xóa logo") { logo = nil }.foregroundStyle(.orange) }
                    }.font(.caption.weight(.semibold))
                    if let copiedError { Text(copiedError).font(.caption).foregroundStyle(.orange) }
                }.padding(16).rgbCard()
                if let generated {
                    VStack(spacing: 12) {
                        ZStack {
                            RoundedRectangle(cornerRadius: cornerRadius).fill(background).frame(width: 240, height: 240).shadow(color: preferences.palette.colors.first?.opacity(0.25) ?? .cyan, radius: 18)
                            Image(uiImage: generated).interpolation(.none).resizable().scaledToFit().padding(12)
                            if let logo { Image(uiImage: logo).resizable().scaledToFill().frame(width: 43, height: 43).clipShape(RoundedRectangle(cornerRadius: 10)).padding(4).background(background, in: RoundedRectangle(cornerRadius: 13)) }
                        }
                        HStack {
                            Button { saveToPhotos(generated) } label: { Label("Lưu ảnh", systemImage: "square.and.arrow.down") }
                            if let imageData = generated.pngData() {
                                ShareLink(item: imageData, preview: SharePreview("ScannerQR", image: Image(uiImage: generated))) { Label("Chia sẻ", systemImage: "square.and.arrow.up") }
                            }
                        }.buttonStyle(.bordered)
                    }.padding(18).frame(maxWidth: .infinity).rgbCard()
                }
                PhotosPicker(selection: $logoItem, matching: .images) { Label("Chọn ảnh để tạo QR Art", systemImage: "photo.badge.plus").frame(maxWidth: .infinity).padding(14).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 15)) }.font(.subheadline.weight(.semibold))
                Button(action: generate) { Label("TẠO MÃ QR", systemImage: "qrcode").font(.headline).frame(maxWidth: .infinity).padding(16).background(LinearGradient(colors: preferences.palette.colors, startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 17)).foregroundStyle(.black) }.buttonStyle(NeonButtonStyle()).disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty).opacity(text.isEmpty ? 0.5 : 1)
            }.padding(20)
        }.foregroundStyle(.white)
            .onChange(of: logoItem) { item in guard let item else { return }; Task { if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) { logo = image; artPhoto = image; prepareArt(image) } } }
            .alert("Ảnh QR Art", isPresented: Binding(get: { copiedError != nil }, set: { if !$0 { copiedError = nil } })) { Button("Đã hiểu", role: .cancel) { copiedError = nil } } message: { Text(copiedError ?? "") }
    }
    private func generate() {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let image = QRImageFactory.make(text: value, foreground: foreground, background: background) else { copiedError = "Không thể tạo QR. Hãy thử nội dung ngắn hơn."; return }
        generated = image; history.add(value, created: true)
        if let artPhoto { _ = artPhoto }
    }
    private func prepareArt(_ image: UIImage) {
        guard let data = image.jpegData(compressionQuality: 0.42) else { return }
        let payload = "data:image/jpeg;base64," + data.base64EncodedString()
        if payload.utf8.count < 1400 { text = payload; copiedError = nil }
        else { copiedError = "Ảnh quá lớn để nhúng an toàn vào QR. Hãy dùng logo nhỏ hoặc chia sẻ ảnh qua dịch vụ lưu trữ rồi tạo QR bằng đường dẫn." }
    }
    private func saveToPhotos(_ image: UIImage) { UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil) }
}
