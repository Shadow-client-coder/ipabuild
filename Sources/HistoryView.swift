import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var history: HistoryStore
    @State private var search = ""
    @State private var selected: QRRecord?
    private var filtered: [QRRecord] { history.records.filter { search.isEmpty || $0.value.localizedCaseInsensitiveContains(search) } }
    var body: some View {
        VStack(spacing: 16) {
            ScreenHeader(title: "Lịch sử", subtitle: "Các mã QR đã quét và tạo trên thiết bị")
            HStack { Image(systemName: "magnifyingglass").foregroundStyle(.white.opacity(0.45)); TextField("Tìm trong lịch sử", text: $search) }.padding(12).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 13))
            if history.records.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "clock.arrow.circlepath").font(.system(size: 40)).foregroundStyle(.white.opacity(0.35))
                    Text("Chưa có lịch sử").font(.headline)
                    Text("Mã QR bạn quét hoặc tạo sẽ xuất hiện ở đây.").font(.caption).foregroundStyle(.white.opacity(0.5)).multilineTextAlignment(.center)
                }.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(filtered) { record in
                        Button { selected = record } label: {
                            HStack(spacing: 12) {
                                Image(systemName: record.isCreated ? "qrcode" : "viewfinder").font(.title3).foregroundStyle(record.isCreated ? .purple : .cyan).frame(width: 40, height: 40).background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack { Text(record.kind.rawValue).font(.caption.bold()); Text(record.isCreated ? "Tạo" : "Quét").font(.system(size: 9, weight: .bold)).padding(.horizontal, 7).padding(.vertical, 3).background(.white.opacity(0.08), in: Capsule()) }
                                    Text(record.value).font(.caption).foregroundStyle(.white.opacity(0.55)).lineLimit(1)
                                    Text(record.date.formatted(date: .abbreviated, time: .shortened)).font(.system(size: 9)).foregroundStyle(.white.opacity(0.35))
                                }
                                Spacer()
                            }.foregroundStyle(.white).padding(.vertical, 4)
                        }.listRowBackground(Color.white.opacity(0.035))
                    }.onDelete { offsets in for index in offsets { history.remove(filtered[index]) } }
                }.scrollContentBackground(.hidden).listStyle(.plain)
                Button("Xóa toàn bộ lịch sử", role: .destructive) { history.clear() }.font(.caption)
            }
        }.padding(20).foregroundStyle(.white)
            .sheet(item: $selected) { record in HistoryDetail(record: record) }
    }
}

struct HistoryDetail: View {
    let record: QRRecord
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            ZStack {
                ScreenBackground()
                VStack(alignment: .leading, spacing: 18) {
                    Label(record.kind.rawValue, systemImage: record.isCreated ? "qrcode" : "viewfinder").font(.headline).foregroundStyle(.cyan)
                    Text(record.value).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(16).rgbCard()
                    HStack { Button { UIPasteboard.general.string = record.value } label: { Label("Sao chép", systemImage: "doc.on.doc") }.buttonStyle(.bordered); ShareLink(item: record.value) { Label("Chia sẻ", systemImage: "square.and.arrow.up") }.buttonStyle(.bordered) }
                    Spacer()
                }.padding(20)
            }.navigationTitle("Chi tiết QR").navigationBarTitleDisplayMode(.inline).toolbar { ToolbarItem(placement: .navigationBarTrailing) { Button("Đóng") { dismiss() } } }
        }.preferredColorScheme(.dark).presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
    }
}
