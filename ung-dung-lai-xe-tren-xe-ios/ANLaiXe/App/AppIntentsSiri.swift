import AppIntents
import Foundation

/// Lenh Siri "Đơn tiếp theo" — doc chuyen, doc dia chi don tiep, va mo Maps dan duong (du phong khi nut
/// widget khong mo duoc ban do tren man xe — docs/137 muc 2/3). Chay duoc bang giong tren CarPlay.
@available(iOS 16.0, *)
struct DonTiepTheoIntent: AppIntent {
    static var title: LocalizedStringResource = "Đơn tiếp theo"
    static var description = IntentDescription("Đọc đơn giao tiếp theo của chuyến và mở chỉ đường.")
    /// Mo app de app chinh mo Maps (tranh phai chia se token sang extension / dung URL ngoai tu Intent).
    static var openAppWhenRun: Bool = true

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let k = TacVu.donTiepTheo()
        if k.don.coChuyen, let id = k.don.diemId, k.don.soConLai > 0 {
            ViecChoLam.themChay(id)      // app se mo Maps khi active
            return .result(dialog: IntentDialog("Đơn tiếp: \(k.don.diaChi). \(k.don.dongTien)"))
        }
        if k.don.coChuyen {
            return .result(dialog: IntentDialog("Đã giao xong hết. Alle Bestellungen zugestellt."))
        }
        return .result(dialog: IntentDialog("Chưa có chuyến. Keine Tour."))
    }
}

/// Lenh Siri "Đã giao" — danh dau don dang giao la da giao (soat: ghi KHONG xoa phien khi loi).
@available(iOS 16.0, *)
struct DaGiaoIntent: AppIntent {
    static var title: LocalizedStringResource = "Đã giao"
    static var description = IntentDescription("Đánh dấu đơn đang giao là đã giao.")

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let hien = TacVu.donTiepTheo()
        guard hien.don.coChuyen, let id = hien.don.diemId, hien.don.soConLai > 0 else {
            return .result(dialog: IntentDialog("Không có đơn để đánh dấu. Keine offene Bestellung."))
        }
        let k = TacVu.daGiao(id)
        let sau = k.don.soConLai > 0 ? "Đơn tiếp: \(k.don.diaChi)." : "Giao xong hết."
        return .result(dialog: IntentDialog(stringLiteral: k.ok ? "Đã giao. \(sau)" : k.tin))
    }
}

/// Khai bao cau lenh goi Siri (Duc + Viet). Ten app \(.applicationName) thay trong cau.
@available(iOS 16.0, *)
struct ANLaiXeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: DonTiepTheoIntent(),
                    phrases: [
                        "Đơn tiếp theo trong \(.applicationName)",
                        "\(.applicationName) đơn tiếp theo",
                        "Nächste Bestellung in \(.applicationName)",
                    ],
                    shortTitle: "Đơn tiếp theo",
                    systemImageName: "shippingbox")
        AppShortcut(intent: DaGiaoIntent(),
                    phrases: [
                        "Đã giao trong \(.applicationName)",
                        "\(.applicationName) đã giao",
                        "Zugestellt in \(.applicationName)",
                    ],
                    shortTitle: "Đã giao",
                    systemImageName: "checkmark.circle")
    }
}
