import SwiftUI
import AVFoundation
import Vision
import PhotosUI

struct QRScannerView: View {
    @EnvironmentObject private var history: HistoryStore
    @StateObject private var scanner = CameraScannerModel()
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var result: String?
    @State private var errorMessage: String?
    @State private var secretMessage: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                ScreenHeader(title: "Quét thông minh", subtitle: "Đưa mã QR vào khung ngắm hoặc chọn ảnh")
                ZStack {
                    CameraPreview(session: scanner.session).clipShape(RoundedRectangle(cornerRadius: 24))
                    RoundedRectangle(cornerRadius: 24).fill(.black.opacity(0.18))
                    ScannerOverlay(isRunning: scanner.isRunning)
                    VStack {
                        HStack {
                            statusPill
                            Spacer()
                            Button { scanner.toggleTorch() } label: { Image(systemName: scanner.torchOn ? "flashlight.on.fill" : "flashlight.off.fill").font(.title3).foregroundStyle(.white).padding(11).background(.black.opacity(0.45), in: Circle()) }
                        }
                        Spacer()
                        if !scanner.permissionGranted {
                            VStack(spacing: 8) {
                                Image(systemName: "camera.fill").font(.title)
                                Text(scanner.permissionMessage).font(.caption).multilineTextAlignment(.center)
                                Button("Thử lại") { scanner.start() }.buttonStyle(.borderedProminent)
                            }.padding(14).background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        }
                    }.padding(16)
                }.frame(height: 330).rgbCard(radius: 24)
                HStack(spacing: 12) {
                    PhotosPicker(selection: $selectedPhoto, matching: .images) {
                        Label("Quét từ ảnh", systemImage: "photo.on.rectangle.angled").frame(maxWidth: .infinity).padding(14).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                    }
                    if scanner.permissionGranted {
                        Button { scanner.isRunning ? scanner.stop() : scanner.start() } label: {
                            Label(scanner.isRunning ? "Tạm dừng" : "Bật camera", systemImage: scanner.isRunning ? "pause.fill" : "play.fill").frame(maxWidth: .infinity).padding(14).background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                        }
                    }
                }.font(.subheadline.weight(.semibold)).buttonStyle(NeonButtonStyle())
                if let result { resultCard(result) }
                if let errorMessage { Text(errorMessage).font(.caption).foregroundStyle(.orange).frame(maxWidth: .infinity, alignment: .leading) }
            }.padding(20)
        }.foregroundStyle(.white)
            .onAppear { scanner.onCode = handleCode; scanner.start() }
            .onDisappear { scanner.stop() }
            .onChange(of: selectedPhoto) { item in if let item { Task { await scanPhoto(item) } } }
            .sheet(isPresented: Binding(get: { secretMessage != nil }, set: { if !$0 { secretMessage = nil } })) {
                if let secretMessage { SecretMessageReveal(message: secretMessage) }
            }
    }
    private var statusPill: some View {
        HStack(spacing: 6) { Circle().fill(scanner.isRunning ? .green : .orange).frame(width: 7, height: 7); Text(scanner.isRunning ? "ĐANG QUÉT" : "CAMERA TẠM DỪNG").font(.system(size: 9, weight: .bold)) }
            .padding(.horizontal, 10).padding(.vertical, 8).background(.black.opacity(0.48), in: Capsule())
    }
    private func resultCard(_ value: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack { Text(QRKind.detect(value).rawValue.uppercased()).font(.caption.bold()).foregroundStyle(.cyan); Spacer(); Button { result = nil } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.white.opacity(0.5)) } }
            Text(value).font(.subheadline).textSelection(.enabled).lineLimit(4)
            HStack {
                Button { UIPasteboard.general.string = value } label: { Label("Sao chép", systemImage: "doc.on.doc") }
                if let url = URL(string: value), ["http", "https"].contains(url.scheme?.lowercased() ?? "") { Link(destination: url) { Label("Mở link", systemImage: "arrow.up.right.square") } }
                ShareLink(item: value) { Label("Chia sẻ", systemImage: "square.and.arrow.up") }
            }.font(.caption.weight(.semibold)).buttonStyle(.bordered)
        }.padding(16).frame(maxWidth: .infinity, alignment: .leading).rgbCard()
    }
    private func handleCode(_ value: String) {
        result = value; history.add(value, created: false)
        if value.hasPrefix("SCANNERQR:SECRET:") { secretMessage = String(value.dropFirst("SCANNERQR:SECRET:".count)) }
    }
    private func scanPhoto(_ item: PhotosPickerItem) async {
        errorMessage = nil
        guard let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data), let cgImage = image.cgImage else { errorMessage = "Không đọc được ảnh đã chọn."; return }
        let request = VNDetectBarcodesRequest()
        request.symbologies = [.qr]
        do {
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            if let value = request.results?.first?.payloadStringValue { handleCode(value) } else { errorMessage = "Không tìm thấy mã QR trong ảnh." }
        } catch { errorMessage = "Không thể phân tích ảnh: \(error.localizedDescription)" }
    }
}

struct SecretMessageReveal: View {
    let message: String
    @State private var isUnlocked = false
    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 20) {
                Image(systemName: isUnlocked ? "gift.fill" : "lock.fill").font(.system(size: 48)).foregroundStyle(.pink).scaleEffect(isUnlocked ? 1.12 : 1).animation(.spring(), value: isUnlocked)
                Text("HỘP QUÀ BÍ MẬT").font(.caption.bold()).tracking(2).foregroundStyle(.white.opacity(0.55))
                if isUnlocked { Text(message).font(.title2.bold()).multilineTextAlignment(.center).transition(.scale.combined(with: .opacity)) }
                Button(isUnlocked ? "Đã mở ✨" : "MỞ QUÀ 🎁") { withAnimation(.spring()) { isUnlocked = true } }.buttonStyle(.borderedProminent)
            }.padding(30)
        }.presentationDetents([.medium, .large]).presentationDragIndicator(.visible).preferredColorScheme(.dark)
    }
}

final class CameraScannerModel: NSObject, ObservableObject, AVCaptureMetadataOutputObjectsDelegate {
    let session = AVCaptureSession()
    @Published var isRunning = false
    @Published var permissionGranted = false
    @Published var permissionMessage = "Cho phép camera để bắt đầu quét QR."
    @Published var torchOn = false
    var onCode: ((String) -> Void)?
    private let queue = DispatchQueue(label: "scannerqr.camera")
    private var configured = false
    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: configureAndRun()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
                DispatchQueue.main.async { self?.permissionGranted = allowed; if !allowed { self?.permissionMessage = "Camera chưa được cấp quyền." } }
                if allowed { self?.configureAndRun() }
            }
        default:
            permissionGranted = false; permissionMessage = "Hãy bật quyền Camera trong Cài đặt để quét QR."
        }
    }
    private func configureAndRun() {
        queue.async {
            if !self.configured {
                self.session.beginConfiguration(); self.session.sessionPreset = .high
                guard let camera = AVCaptureDevice.default(for: .video), let input = try? AVCaptureDeviceInput(device: camera), self.session.canAddInput(input) else { self.session.commitConfiguration(); return }
                self.session.addInput(input)
                let output = AVCaptureMetadataOutput()
                guard self.session.canAddOutput(output) else { self.session.commitConfiguration(); return }
                self.session.addOutput(output); output.setMetadataObjectsDelegate(self, queue: .main)
                if output.availableMetadataObjectTypes.contains(.qr) { output.metadataObjectTypes = [.qr] }
                self.session.commitConfiguration(); self.configured = true
            }
            if !self.session.isRunning { self.session.startRunning() }
            DispatchQueue.main.async { self.permissionGranted = true; self.isRunning = true }
        }
    }
    func stop() { queue.async { if self.session.isRunning { self.session.stopRunning() }; DispatchQueue.main.async { self.isRunning = false } } }
    func toggleTorch() {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
        do { try device.lockForConfiguration(); device.torchMode = torchOn ? .off : .on; torchOn.toggle(); device.unlockForConfiguration() } catch { }
    }
    func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {
        guard let value = metadataObjects.first as? AVMetadataMachineReadableCodeObject, let text = value.stringValue else { return }
        session.stopRunning(); DispatchQueue.main.async { self.isRunning = false; self.onCode?(text) }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    func makeUIView(context: Context) -> PreviewView { let view = PreviewView(); view.previewLayer.session = session; view.previewLayer.videoGravity = .resizeAspectFill; return view }
    func updateUIView(_ uiView: PreviewView, context: Context) { uiView.previewLayer.session = session }
}
final class PreviewView: UIView {
    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }
}

struct ScannerOverlay: View {
    var isRunning: Bool
    @State private var animate = false
    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width - 70, geo.size.height - 80)
            ZStack {
                RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.82), lineWidth: 1.3).frame(width: side, height: side)
                ForEach(0..<4) { corner in
                    CornerMark().stroke(Color.cyan, style: StrokeStyle(lineWidth: 4, lineCap: .round)).frame(width: 28, height: 28)
                        .rotationEffect(.degrees(Double(corner) * 90)).offset(x: corner % 2 == 0 ? -side / 2 : side / 2, y: corner < 2 ? -side / 2 : side / 2)
                }
                if isRunning { Rectangle().fill(LinearGradient(colors: [.clear, .cyan, .white, .cyan, .clear], startPoint: .leading, endPoint: .trailing)).frame(width: side - 26, height: 2).shadow(color: .cyan, radius: 8).offset(y: animate ? side / 2 - 14 : -side / 2 + 14).animation(.linear(duration: 2.2).repeatForever(autoreverses: true), value: animate) }
            }.frame(maxWidth: .infinity, maxHeight: .infinity).onAppear { animate = true }
        }.allowsHitTesting(false)
    }
}
struct CornerMark: Shape {
    func path(in rect: CGRect) -> Path { Path { p in p.move(to: CGPoint(x: rect.maxX, y: rect.minY)); p.addLine(to: CGPoint(x: rect.minX, y: rect.minY)); p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY)) } }
}
