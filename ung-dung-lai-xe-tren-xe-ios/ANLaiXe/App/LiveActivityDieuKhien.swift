import Foundation
import ActivityKit

/// Bat / cap nhat / ket Live Activity cua chuyen. Live Activity tu hien tren CarPlay Dashboard
/// (docs/137 muc 2) — KHONG can entitlement CarPlay. App day ContentState truc tiep nen khong can App Group.
@available(iOS 16.1, *)
enum LiveActivityDieuKhien {
    private static var hoatDong: Activity<ChuyenActivityAttributes>?

    private static func noiDung(_ t: BoChuyen.TrangThai, _ don: DonTiepTheo) -> ChuyenActivityAttributes.ContentState {
        .init(soHienThi: don.soHienThi, diaChi: don.diaChi, dongTien: don.dongTien,
              soConLai: don.soConLai, daGiao: don.daGiao, tongDiem: don.tongDiem,
              diemId: don.diemId, lat: don.lat, lng: don.lng, xongHet: don.coChuyen && don.soConLai == 0)
    }

    static func batDau(_ t: BoChuyen.TrangThai, _ don: DonTiepTheo) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        if hoatDong != nil { capNhat(t, don); return }
        let attr = ChuyenActivityAttributes(quanTen: don.quanTen, demo: don.demo)
        do {
            hoatDong = try Activity.request(
                attributes: attr,
                content: .init(state: noiDung(t, don), staleDate: nil),
                pushType: nil
            )
        } catch {
            // khong ghi log noi dung; chi bo qua (Live Activity la phu tro)
        }
    }

    static func capNhat(_ t: BoChuyen.TrangThai, _ don: DonTiepTheo) {
        guard let a = hoatDong else { return }
        Task { await a.update(.init(state: noiDung(t, don), staleDate: nil)) }
    }

    static func ket() {
        guard let a = hoatDong else { return }
        hoatDong = nil
        Task { await a.end(nil, dismissalPolicy: .immediate) }
    }
}
