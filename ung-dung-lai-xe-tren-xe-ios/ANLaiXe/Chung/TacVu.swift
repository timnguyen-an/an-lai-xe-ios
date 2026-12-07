import Foundation

/// Tac vu ngoai man hinh (Siri App Intent / xu ly viec cho tu widget) — doc phien da luu, goi may chu,
/// cap nhat anh chup DonTiepTheo. CHAY TRONG TIEN TRINH APP (doc duoc Keychain).
///
/// LUAT AN TOAN (giong apGhi cua BoChuyen): tac vu ghi (da giao) KHONG BAO GIO xoa phien khi loi —
/// chi tra thong bao. Viec xoa phien / doi chuyen chi do app chinh (BoChuyen) lam khi GET xac nhan.
enum TacVu {
    struct Ket { let ok: Bool; let tin: String; let don: DonTiepTheo }

    private static func nguon(_ kho: KhoPhien) -> (NguonDuLieu, Bool)? {
        if kho.docDemo() { return (DuLieuGia(), true) }
        guard let p = kho.docPhien() else { return nil }
        return (MayChuThat(goc: p.goc, dauMay: kho.dauMay, token: p.token), false)
    }

    /// Doc chuyen, cap nhat anh chup. Dung cho Siri "don tiep theo" + lam moi widget.
    @discardableResult
    static func donTiepTheo(_ kho: KhoPhien = KhoAnToan()) -> Ket {
        guard let (n, demo) = nguon(kho) else {
            KhoChung.ghi(.trong)
            return Ket(ok: false, tin: "Chưa có chuyến · Keine Tour", don: .trong)
        }
        let kq = n.xem()
        if kq.ok, case .co(let ch) = DocJson.khoiChuyen(kq.js) {
            var t = BoChuyen.TrangThai(); t.cheDo = demo ? .demo : .that; t.chuyen = ch
            let don = DonTiepTheo.tu(t)
            KhoChung.ghi(don)
            let tin = don.soConLai > 0
                ? "Đơn tiếp: \(don.diaChi) · \(don.dongTien)"
                : "Giao xong hết · Alles zugestellt"
            return Ket(ok: true, tin: tin, don: don)
        }
        // Loi doc: GET 410 het_han / 404 khong_thay = chuyen da het (chi khi that).
        let don = KhoChung.doc()
        return Ket(ok: false, tin: Chu.loi(kq.ma, kq.loi), don: don)
    }

    /// Da giao mot diem. Khong xoa phien du loi (soat A2/B1). Sau do doc lai de cap nhat anh chup.
    @discardableResult
    static func daGiao(_ diemId: Int64, _ kho: KhoPhien = KhoAnToan()) -> Ket {
        guard let (n, _) = nguon(kho) else {
            return Ket(ok: false, tin: "Chưa có chuyến · Keine Tour", don: .trong)
        }
        let kq = n.daGiao(diemId)
        let sau = donTiepTheo(kho)        // doc lai -> cap nhat anh chup
        if kq.ok { return Ket(ok: true, tin: "Đã giao · Zugestellt ✓", don: sau.don) }
        let tin = kq.js["chuyen_xong"].boolOr(false) ? "Chuyến đã xong · Tour abgeschlossen" : Chu.loi(kq.ma, kq.loi)
        return Ket(ok: false, tin: tin, don: sau.don)
    }
}
