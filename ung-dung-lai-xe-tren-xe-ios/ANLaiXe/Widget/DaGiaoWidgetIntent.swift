import AppIntents
import Foundation

/// Nut "Đã giao" tren widget / Live Activity. iOS 17+ interactive widget.
/// Widget KHONG tu goi may chu (tranh chia se token sang extension) — chi day viec vao hang,
/// mo app de app chinh (BoChuyen) goi may chu theo dung luat an toan (ghi khong xoa phien).
@available(iOS 17.0, *)
struct DaGiaoWidgetIntent: AppIntent {
    static var title: LocalizedStringResource = "Đã giao"
    static var openAppWhenRun: Bool = true

    @Parameter(title: "Điểm") var diemId: Int

    init() {}
    init(diemId: Int64) { self.diemId = Int(diemId) }

    func perform() async throws -> some IntentResult {
        ViecChoLam.themDaGiao(Int64(diemId))
        return .result()
    }
}
