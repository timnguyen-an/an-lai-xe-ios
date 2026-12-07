import Foundation
import Combine

/// Loi xu ly chuyen (thuan Swift, khong UIKit -> unit test duoc). ObservableObject cho SwiftUI, va co theoDoi()
/// cho man xe / widget. Ban sinh doi cua BoChuyen.kt — GIU NGUYEN cac luat soat A + B (15 loi + N1–N5):
///
/// - Chi xoa phien khi GET /api/chuyen tra 410 het_han / 404 khong_thay hoac "chuyen": null (A1, A2, A6, B1, B2).
///   Viec ghi (them don, da giao, hoan tac, bat dau) loi -> chi bao chu + tai lai, KHONG xoa chuyen.
/// - Tu lam moi co co "dang doc": lan truoc chua xong thi bo qua (A4, B4). Viec ghi chay hang rieng (nenGhi),
///   khong xep sau GET; GET bat dau truoc mot lan ghi xong thi bo ket qua cu (khong de du lieu cu de len).
/// - Chuyen chua tai duoc (mat mang) KHONG coi la "khong con don" (B3).
/// - Thoat luc dang mo chuyen -> khong ghi lai phien (B7).
final class BoChuyen: ObservableObject {
    enum CheDo { case trong, that, demo }

    struct TrangThai: Equatable {
        var cheDo: CheDo = .trong
        var chuyen: Chuyen? = nil
        var thongBao: String? = nil      // tin ngan gan nhat
        var tinId: Int64 = 0             // moi tin mot so (soat A8: tin cu khong hien lai)
        var capNhatLuc: TimeInterval = 0
        var dangTai: Bool = false
    }

    private let kho: KhoPhien
    private let nenDoc: (@escaping () -> Void) -> Void
    private let nenGhi: (@escaping () -> Void) -> Void
    private let chinh: (@escaping () -> Void) -> Void
    private let taoNguon: (_ goc: String, _ dauMay: @escaping () -> String, _ token: String?) -> NguonDuLieu
    private let quanCua: (String) -> String?

    private var nghe: [(TrangThai) -> Void] = []
    private var nguon: NguonDuLieu?
    private var goc: String?
    private var sanSang = false
    private var daKhoiTao = false
    private var tinSo: Int64 = 0

    /// GET dang cho (A4/B4).
    private(set) var dangDoc = false
    /// (soat B/L-1) Nguon dang MO chuyen (POST /gast chua tra token): chan GET lamMoi tren CHINH nguon do —
    /// neu khong, GET gui thieu X-Chuyen -> may chu 404 khong_thay -> xoaPhien -> mat chuyen vua mo.
    /// Giu THAM CHIEU nguon (khong phai bool) de: (a) doi sang DEMO / quan khac luc POST dang bay khong bi
    /// chan nham (nguon da khac); (b) co kẹt khong the xay ra — moi lan mo chuyen tu don danh dau cua chinh no (soat v2).
    private var nguonDangMo: NguonDuLieu?
    /// Co dang mo chuyen khong (cho quan sat / test).
    var dangMoChuyen: Bool { nguonDangMo != nil }
    /// So lan ghi da xong — GET bat dau truoc khi mot lan ghi xong thi bo ket qua.
    private var soGhi = 0

    @Published private(set) var tt = TrangThai()

    init(kho: KhoPhien,
         nenDoc: @escaping (@escaping () -> Void) -> Void,
         nenGhi: @escaping (@escaping () -> Void) -> Void,
         chinh: @escaping (@escaping () -> Void) -> Void,
         taoNguon: @escaping (_ goc: String, _ dauMay: @escaping () -> String, _ token: String?) -> NguonDuLieu =
            { g, m, t in MayChuThat(goc: g, dauMay: m, token: t) },
         quanCua: @escaping (String) -> String? = DocLink.quanCuaHostMacDinh) {
        self.kho = kho
        self.nenDoc = nenDoc
        self.nenGhi = nenGhi
        self.chinh = chinh
        self.taoNguon = taoNguon
        self.quanCua = quanCua
    }

    // ------------------------------------------------------------ nghe
    func theoDoi(_ f: @escaping (TrangThai) -> Void) { nghe.append(f); f(tt) }

    private func dat(_ moi: TrangThai) {
        tt = moi
        for f in nghe { f(moi) }
    }

    private func tin(_ s: String?, _ them: (TrangThai) -> TrangThai = { $0 }) {
        var m = them(tt)
        m.thongBao = s
        m.tinId = (s?.isEmpty ?? true) ? tt.tinId : { tinSo += 1; return tinSo }()
        m.dangTai = false
        dat(m)
    }

    // ------------------------------------------------------------ khoi tao (Keychain tren luong nen — soat N5)
    func khoiTao() {
        if daKhoiTao { return }
        daKhoiTao = true
        nenGhi { [self] in
            let demo = kho.docDemo()
            let p = demo ? nil : kho.docPhien()
            chinh { [self] in
                sanSang = true
                if nguon != nil || tt.cheDo != .trong { return }   // nguoi dung da lam gi do truoc
                if demo {
                    nguon = DuLieuGia(); dat(TrangThai(cheDo: .demo)); lamMoi()
                } else if let p = p {
                    goc = p.goc; nguon = taoNguon(p.goc, kho.dauMay, p.token); dat(TrangThai(cheDo: .that)); lamMoi()
                } else {
                    dat(tt)
                }
            }
        }
    }

    // ------------------------------------------------------------ doc
    func lamMoi() {
        guard let n = nguon else { return }
        if nguonDangMo === n { return }     // (L-1) CHINH nguon hien tai dang mo (chua token) -> khong GET (tranh 404 xoa phien)
        if dangDoc { return }               // (A4/B4) lan truoc chua xong -> bo qua lan nay
        dangDoc = true
        let moc = soGhi
        nenDoc { [self] in
            let kq = n.xem()
            chinh { [self] in
                dangDoc = false
                if n !== nguon { return }
                if soGhi != moc { lamMoi(); return }     // co lan ghi xong trong luc cho: ket qua cu, doc lai
                apXem(kq)
            }
        }
    }

    private func apXem(_ kq: KetQua) {
        if kq.ok {
            switch DocJson.khoiChuyen(kq.js) {
            case .co(let c):
                var m = tt; m.chuyen = c; m.capNhatLuc = Date().timeIntervalSince1970; m.dangTai = false; dat(m)
            case .hetChuyen:
                if tt.cheDo == .that { xoaPhien("Chuyến đã kết thúc · Tour beendet") } else { tin(nil) }
            case .hong:
                tin("Máy chủ trả lời lạ — thử lại · Unerwartete Antwort")       // (N4/B10) giu phien
            }
        } else if tt.cheDo == .that &&
                    ((kq.ma == 410 && kq.loi == "het_han") || (kq.ma == 404 && kq.loi == "khong_thay")) {
            // CHI GET /api/chuyen: token chuyen Gast het han / sai -> chuyen da xong o may chu
            xoaPhien(Chu.loi(kq.ma, kq.loi))
        } else {
            tin(Chu.loi(kq.ma, kq.loi))
        }
    }

    // ------------------------------------------------------------ ghi
    private func ghi(_ viec: @escaping (NguonDuLieu) -> KetQua,
                     _ tinOk: @escaping (KetQua) -> String,
                     _ xong: @escaping (Bool) -> Void = { _ in }) {
        guard let n = nguon else { xong(false); return }
        nenGhi { [self] in
            let kq = viec(n)
            chinh { [self] in
                soGhi += 1
                if n !== nguon { xong(false); return }
                apGhi(kq, tinOk)
                xong(kq.ok)
            }
        }
    }

    /// Viec ghi: KHONG BAO GIO xoa phien (A1/A2/B1/B2). Loi -> chu Viet + Duc roi tai lai.
    private func apGhi(_ kq: KetQua, _ tinOk: (KetQua) -> String) {
        if kq.ok {
            if case .co(let c) = DocJson.khoiChuyen(kq.js) {
                tin(tinOk(kq)) { var m = $0; m.chuyen = c; m.capNhatLuc = Date().timeIntervalSince1970; return m }
            } else {
                tin(tinOk(kq)); lamMoi()
            }
        } else {
            tin(kq.js["chuyen_xong"].boolOr(false) ? "Chuyến đã xong · Tour abgeschlossen" : Chu.loi(kq.ma, kq.loi))
            lamMoi()
        }
    }

    func batDau() { ghi({ $0.batDau() }, { _ in "Chúc chạy an toàn · Gute Fahrt" }) }
    func daGiao(_ id: Int64, _ xong: @escaping (Bool) -> Void = { _ in }) { ghi({ $0.daGiao(id) }, { _ in "Đã giao · Zugestellt ✓" }, xong) }
    func hoanTac(_ id: Int64) { ghi({ $0.hoanTac(id) }, { _ in "Đã hoàn tác · Rückgängig" }) }

    /// Chuyen co the con don chua giao: chua tai duoc (mat mang) cung tinh la "co the con" (B3).
    private func coTheConDon() -> Bool {
        tt.cheDo == .that && (tt.chuyen == nil || !tt.chuyen!.conPhaiGiao.isEmpty)
    }

    private func cauConDon(_ viec: String) -> String {
        guard let ch = tt.chuyen else {
            return "Chưa tải được chuyến (mất mạng?) — có thể còn đơn chưa giao. \(viec)?\n" +
                "Tour nicht geladen – evtl. noch offene Bestellungen."
        }
        let n = ch.conPhaiGiao.count
        return "Còn \(n) đơn chưa giao. \(viec)?\nQuán vẫn thấy đơn trong chuyến của bạn.\nNoch \(n) offen."
    }

    /// (B3) Cau hoi truoc khi Thoat; nil = thoat luon.
    func cauHoiThoat() -> String? { coTheConDon() ? cauConDon("Vẫn thoát · Trotzdem abmelden") : nil }

    /// Dan / quet / mo link lai xe: chua co chuyen -> mo chuyen Gast; dang co chuyen cung quan -> them don.
    /// Link quan KHAC khi chuyen co the con don -> tra cau hoi (UI hoi lai roi goi lai voi dongYDoiQuan = true).
    @discardableResult
    func nhanLink(_ link: LinkLaiXe, dongYDoiQuan: Bool = false) -> String? {
        if !sanSang { tin("Đang khởi động — thử lại · Bitte erneut"); return nil }
        if nguon is DuLieuGia { tin("Đang ở chế độ DEMO — tắt demo trước · Demo beenden"); return nil }
        if nguon != nil {
            // (B14) cung quan = cung ma quan, du khac ten mien
            let cungQuan = DocLink.quanCuaGoc(goc, quanCua) == link.quan
            if cungQuan {
                var m = tt; m.dangTai = true; dat(m)
                ghi({ $0.themLink(link) }, { Chu.ketQuaThem($0.js) })
                return nil
            }
            if coTheConDon() && !dongYDoiQuan { return cauConDon("Bỏ chuyến này, mở chuyến quán khác · Neue Tour") }
            xoaPhien("")
        }
        moChuyen(link)
        return nil
    }

    private func moChuyen(_ link: LinkLaiXe) {
        let moi = taoNguon(link.goc, kho.dauMay, nil)
        nguon = moi; goc = link.goc
        nguonDangMo = moi                                     // (L-1) chan GET tren CHINH nguon nay cho toi khi co token
        dat(TrangThai(cheDo: .that, dangTai: true, tinId: tt.tinId))
        nenGhi { [self] in
            let kq = moi.moChuyen(link)
            let tok: String? = kq.ok ? (kq.js["token"].str.flatMap { DocLink.tokenDung($0) ? $0 : nil }) : nil
            chinh { [self] in
                soGhi += 1
                // (soat v2) LUON bo danh dau neu con tro ve nguon nay — ke ca khi nguon da doi (DEMO / quan khac)
                // trong luc POST bay: tranh co kẹt `true` lam lamMoi/timer treo.
                if nguonDangMo === moi { nguonDangMo = nil }
                if nguon !== moi { return }                  // (B7) da Thoat / doi chuyen trong luc cho: KHONG ghi phien
                guard let tok = tok else {
                    nguon = nil; goc = nil
                    dat(TrangThai(cheDo: .trong, tinId: tt.tinId))
                    tin(kq.js["chuyen_xong"].boolOr(false) ? "Chuyến đã xong · Tour abgeschlossen" : Chu.loiQr(kq.ma, kq.loi))
                    return
                }
                let p = PhienLuu(goc: link.goc, token: tok)
                nenGhi { [self] in
                    if !kho.ghiPhien(p) { chinh { [self] in tin("Không lưu được chuyến trong máy · Speichern fehlgeschlagen") } }
                }
                apGhi(kq) { Chu.ketQuaThem($0.js, moChuyen: true) }
            }
        }
    }

    private func xoaPhien(_ tinXoa: String) {
        nenGhi { [self] in _ = kho.ghiPhien(nil) }        // cung hang voi lan ghi phien -> dung thu tu (B7)
        nguon = nil; goc = nil; nguonDangMo = nil
        dat(TrangThai(cheDo: .trong, tinId: tt.tinId))
        tin(tinXoa.isEmpty ? nil : tinXoa)
    }

    /// Bo chuyen trong may (khong xoa gi tren may chu; chuyen Gast tu het han).
    func thoat() {
        nenGhi { [self] in kho.ghiDemo(false) }
        xoaPhien("Đã thoát chuyến trong máy · Abgemeldet")
    }

    func batDemo() {
        nenGhi { [self] in kho.ghiDemo(true); _ = kho.ghiPhien(nil) }
        nguon = DuLieuGia(); goc = nil; nguonDangMo = nil      // (soat v2) bo danh dau mo chuyen that neu dang bay
        dat(TrangThai(cheDo: .demo, tinId: tt.tinId))
        tin("DEMO — dữ liệu giả, không gọi máy chủ")
        lamMoi()
    }

    func timDiem(_ id: Int64) -> Diem? { tt.chuyen?.diem.first { $0.id == id } }
}

/// (soat A8) Moi kenh (dien thoai / xe) chi hien mot tin mot lan, ke ca khi man tao lai.
final class BoTin {
    static let chung = BoTin()
    private var daHien: [String: Int64] = [:]
    private let khoa = NSLock()

    func nenHien(_ kenh: String, _ t: BoChuyen.TrangThai) -> Bool {
        khoa.lock(); defer { khoa.unlock() }
        guard let s = t.thongBao, !s.isEmpty, t.tinId != 0 else { return false }
        if (daHien[kenh] ?? 0) >= t.tinId { return false }
        daHien[kenh] = t.tinId
        return true
    }

    func xoaHet() { khoa.lock(); defer { khoa.unlock() }; daHien.removeAll() }
}
