import Foundation
import SwiftUI
import UIKit

enum QRKind: String, Codable {
    case link = "Link", wifi = "Wi-Fi", contact = "Danh thiếp", location = "Tọa độ", text = "Văn bản"
    static func detect(_ value: String) -> QRKind {
        let upper = value.uppercased()
        if upper.hasPrefix("WIFI:") { return .wifi }
        if upper.hasPrefix("BEGIN:VCARD") { return .contact }
        if upper.hasPrefix("GEO:") { return .location }
        if value.range(of: #"^(https?://|www\.)"#, options: .regularExpression) != nil { return .link }
        return .text
    }
}

struct QRRecord: Codable, Identifiable {
    var id: UUID
    var value: String
    var kind: QRKind
    var date: Date
    var isCreated: Bool
    init(value: String, isCreated: Bool) {
        self.id = UUID(); self.value = value; self.kind = QRKind.detect(value)
        self.date = Date(); self.isCreated = isCreated
    }
}

@MainActor final class HistoryStore: ObservableObject {
    @Published private(set) var records: [QRRecord] = []
    private let key = "scannerQR.history.v1"
    init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let saved = try? JSONDecoder().decode([QRRecord].self, from: data) { records = saved }
    }
    func add(_ value: String, created: Bool) {
        guard !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        records.insert(QRRecord(value: value, isCreated: created), at: 0)
        records = Array(records.prefix(200)); save()
    }
    func remove(_ record: QRRecord) { records.removeAll { $0.id == record.id }; save() }
    func clear() { records.removeAll(); save() }
    private func save() { if let data = try? JSONEncoder().encode(records) { UserDefaults.standard.set(data, forKey: key) } }
}

enum QRImageFactory {
    static func make(text: String, foreground: Color = .black, background: Color = .white, correction: String = "M") -> UIImage? {
        guard !text.isEmpty, let data = text.data(using: .utf8),
              let filter = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filter.setValue(data, forKey: "inputMessage")
        filter.setValue(correction, forKey: "inputCorrectionLevel")
        guard let output = filter.outputImage else { return nil }
        let colorFilter = CIFilter(name: "CIFalseColor")
        colorFilter?.setValue(output, forKey: kCIInputImageKey)
        colorFilter?.setValue(CIColor(cgColor: foreground.cgColor ?? UIColor.black.cgColor), forKey: "inputColor0")
        colorFilter?.setValue(CIColor(cgColor: background.cgColor ?? UIColor.white.cgColor), forKey: "inputColor1")
        guard let colored = colorFilter?.outputImage,
              let cg = CIContext().createCGImage(colored.transformed(by: CGAffineTransform(scaleX: 12, y: 12)), from: colored.transformed(by: CGAffineTransform(scaleX: 12, y: 12)).extent) else { return nil }
        return UIImage(cgImage: cg, scale: 1, orientation: .up)
    }
}
