import Foundation

/// Toa do cua nha khach (tuple khong Equatable duoc -> dung struct de Diem/Chuyen synthesize Equatable).
struct Toa: Equatable { let lat: Double; let lng: Double }
/// Mot mon trong don.
struct Mon: Equatable { let sl: Int; let ten: String }

/// Mot diem (mot don) trong chuyen — theo api/chuyen.py _xem(che_do="lai_xe") + lai_xe.don_cho_lai_xe.
struct Diem: Equatable, Identifiable {
    let id: Int64
    let bac: Int
    let nguon: String            // "don" | "tay"
    let soHienThi: String
    let trangThai: String        // "cho" | "dang" | "da_giao" | "khong_gap"
    let donTrangThai: String?    // hen | nau | bangiao | xong | huy ...
    let quyen: Bool
    let kmToi: Double?
    let phutToi: Int?
    let diaChiChu: String?
    let toa: Toa?
    let hoanTacDen: String?
    let giaoLuc: String?
    let khTen: String?
    let khSdt: String?
    let duong: String?
    let plz: String?
    let thanhPho: String?
    let ghiChu: String?
    let ghiChuLaiXe: String?
    let tongCent: Int64?
    let phaiThuCent: Int64?
    let cachTra: String?
    let daTra: Bool
    let traOnlineCu: Bool
    let henLuc: String?
    let mon: [Mon]

    var huy: Bool { donTrangThai == "huy" }
    var xongOQuay: Bool { donTrangThai == "xong" }
    /// Con phai giao: chua giao / khong gap, khong huy, quan chua thu hoi.
    var conPhaiGiao: Bool { (trangThai == "cho" || trangThai == "dang") && !huy && !xongOQuay && quyen }
    var duocBamDaGiao: Bool { conPhaiGiao }
    var duocHoanTac: Bool { (trangThai == "da_giao" && hoanTacDen != nil) || trangThai == "khong_gap" }

    /// Dia chi mot dong de hien + de dan duong.
    var diaChi: String? {
        if let d = diaChiChu, !d.trimmingCharacters(in: .whitespaces).isEmpty { return d }
        let dong2 = [plz, thanhPho].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: " ")
        let phan = [duong?.isEmpty == false ? duong : nil, dong2.isEmpty ? nil : dong2].compactMap { $0 }.joined(separator: ", ")
        return phan.isEmpty ? nil : phan
    }

    /// URL mo Apple Maps dan duong (uu tien toa do cua nha; khong co thi dia chi).
    func urlAppleMaps() -> URL? {
        if let t = toa {
            return URL(string: String(format: "http://maps.apple.com/?daddr=%.6f,%.6f&dirflg=d", t.lat, t.lng))
        }
        guard let dc = diaChi, let e = dc.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "http://maps.apple.com/?daddr=\(e)&dirflg=d")
    }

    /// URL mo Google Maps (scheme comgooglemaps neu cai, nguoc lai web). Toa do truoc.
    func urlGoogleMaps(web: Bool) -> URL? {
        if let t = toa {
            let s = web
                ? String(format: "https://www.google.com/maps/dir/?api=1&destination=%.6f,%.6f&travelmode=driving", t.lat, t.lng)
                : String(format: "comgooglemaps://?daddr=%.6f,%.6f&directionsmode=driving", t.lat, t.lng)
            return URL(string: s)
        }
        guard let dc = diaChi, let e = dc.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        let s = web
            ? "https://www.google.com/maps/dir/?api=1&destination=\(e)&travelmode=driving"
            : "comgooglemaps://?daddr=\(e)&directionsmode=driving"
        return URL(string: s)
    }

    func urlGoi() -> URL? {
        guard let raw = khSdt else { return nil }
        let sdt = raw.filter { $0.isNumber || $0 == "+" }
        return sdt.isEmpty ? nil : URL(string: "tel:\(sdt)")
    }
}

struct Chuyen: Equatable {
    let id: Int64
    let loai: String             // "gast" | "tk"
    let trangThai: String        // "gom" | "chay" | ...
    let nhan: String?
    let het: String?
    let quanTen: String?
    let quanSdt: String?
    let quanDiaChi: String?
    let tongKm: Double?
    let tongPhut: Int?
    let diem: [Diem]

    var conPhaiGiao: [Diem] { diem.filter { $0.conPhaiGiao } }
    var daXong: [Diem] { diem.filter { !$0.conPhaiGiao } }
    /// Diem dang giao: may chu danh dau "dang" khi chuyen chay; luc gom lay diem dau con phai giao.
    var dangGiao: Diem? {
        diem.first { $0.trangThai == "dang" } ?? (trangThai == "gom" ? conPhaiGiao.first : nil)
    }

    static func == (a: Chuyen, b: Chuyen) -> Bool {
        a.id == b.id && a.trangThai == b.trangThai && a.diem == b.diem
    }
}

/// Ket qua mot lan goi may chu.
struct KetQua {
    let ma: Int
    let js: Js
    var ok: Bool { (200...299).contains(ma) }
    var loi: String? { js["loi"].str }
}

enum DocJson {
    static func diem(_ o: Js) -> Diem {
        let d = o["don"]
        let dc = d["dia_chi"]
        var toa: Toa? = nil
        let a = o["toa"]
        if a.count == 2, let v = a[0].double, let k = a[1].double,
           v >= -90, v <= 90, k >= -180, k <= 180 {
            toa = Toa(lat: v, lng: k)
        }
        var mon: [Mon] = []
        for m in d["mon"].arr { mon.append(Mon(sl: m["sl"].intOr(1), ten: m["ten"].strOr(""))) }
        return Diem(
            id: o["id"].longOr(0),
            bac: o["bac"].intOr(0),
            nguon: o["nguon"].strOr("don"),
            soHienThi: o["so_hien_thi"].strOr(""),
            trangThai: o["trang_thai"].strOr("cho"),
            donTrangThai: o["don_trang_thai"].str,
            quyen: o["quyen"].boolOr(true),
            kmToi: o["km_toi"].double,
            phutToi: o["phut_toi"].int,
            diaChiChu: o["dia_chi_chu"].str,
            toa: toa,
            hoanTacDen: o["hoan_tac_den"].str,
            giaoLuc: o["giao_luc"].str,
            khTen: d["kh_ten"].str,
            khSdt: d["kh_sdt"].str,
            duong: dc["duong"].str,
            plz: dc["plz"].str,
            thanhPho: dc["thanh_pho"].str,
            ghiChu: d["ghi_chu"].str,
            ghiChuLaiXe: d["ghi_chu_lai_xe"].str,
            tongCent: d["tong_cent"].long,
            phaiThuCent: d["phai_thu_cent"].long,
            cachTra: d["cach_tra"].str,
            daTra: d["da_tra"].boolOr(false),
            traOnlineCu: d["tra_online_cu"].boolOr(false),
            henLuc: d["hen_luc"].str,
            mon: mon
        )
    }

    /// Doi tuong "chuyen". nil khi khong co chuyen HOAC du lieu hong (soat B10: thieu / sai "id").
    static func chuyen(_ o: Js) -> Chuyen? {
        if !o.isObject { return nil }
        guard let id = o["id"].long else { return nil }     // (B10) thieu id -> khong lam vang
        let q = o["quan"]
        let tong = o["tong"]
        let diem = o["diem"].arr.compactMap { $0.isObject ? DocJson.diem($0) : nil }
        return Chuyen(
            id: id,
            loai: o["loai"].strOr("gast"),
            trangThai: o["trang_thai"].strOr("gom"),
            nhan: o["nhan"].str,
            het: o["het"].str,
            quanTen: q["ten"].str,
            quanSdt: q["dien_thoai"].str,
            quanDiaChi: q["dia_chi"].str,
            tongKm: tong["km"].double,
            tongPhut: tong["phut"].int,
            diem: diem
        )
    }

    /// (soat N4 + B10) Doc khoi "chuyen" phan 3 truong hop.
    enum KhoiChuyen: Equatable {
        case hetChuyen                 // may chu NOI RO khong con chuyen (khoa co, gia tri null)
        case co(Chuyen)                // co chuyen doc duoc
        case hong                      // tra loi la (thieu khoa, khong phai doi tuong, thieu id)
    }

    static func khoiChuyen(_ tl: Js) -> KhoiChuyen {
        if !tl.has("chuyen") { return .hong }
        if tl.isExplicitNull("chuyen") { return .hetChuyen }
        let o = tl["chuyen"]
        guard o.isObject, let c = chuyen(o) else { return .hong }
        return .co(c)
    }
}

/// Chu hien thi (Duc + Viet nhu PWA / ban Android).
enum Chu {
    static func eur(_ cent: Int64?) -> String {
        let c = Double(cent ?? 0) / 100.0
        let f = NumberFormatter()
        f.locale = Locale(identifier: "de_DE")
        f.numberStyle = .decimal
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        let s = f.string(from: NSNumber(value: c)) ?? String(format: "%.2f", c)
        return "\(s) €"
    }

    static func km(_ x: Double?) -> String? {
        guard let x = x else { return nil }
        let r = (x * 10).rounded() / 10
        return String(r).replacingOccurrences(of: ".", with: ",") + " km"
    }
    static func phut(_ x: Int?) -> String? { x.map { "\($0) Min." } }

    /// Dong tien: phai thu bao nhieu / da tra.
    static func tien(_ d: Diem) -> String {
        if d.nguon != "don" || d.tongCent == nil { return "Tiền xem trên phiếu · Betrag siehe Bon" }
        if d.traOnlineCu { return "ĐÃ TRẢ – KHÔNG thu tiền · Bereits bezahlt – nicht kassieren" }
        // (soat B9) thieu phai_thu_cent -> KHONG doan "da tra": hien xem phieu (an toan cho tien mat)
        if !d.daTra && d.phaiThuCent == nil { return "Tiền xem trên phiếu · Betrag siehe Bon" }
        if d.daTra || d.phaiThuCent == 0 { return "Đã trả – không thu · Bezahlt (\(eur(d.tongCent)))" }
        let c = cachTra(d.cachTra).map { " · \($0)" } ?? ""
        return "Thu · Kassieren: \(eur(d.phaiThuCent))\(c)"
    }

    static func cachTra(_ c: String?) -> String? {
        switch c?.lowercased() {
        case nil, "": return nil
        case "bar": return "Tiền mặt · Bar"
        case "karte": return "Thẻ · Karte"
        case "online": return "Online"
        case "online_cu": return "Online (bisherige Website)"
        default: return c
        }
    }

    /// Dong trang thai ngan cho danh sach.
    static func trangThai(_ d: Diem) -> String {
        if d.huy { return "ĐÃ HỦY – KHÔNG GIAO · storniert" }
        if d.xongOQuay { return "Xong ở quầy · abgeschlossen" }
        if d.trangThai == "da_giao" { return "Đã giao · zugestellt" }
        if d.trangThai == "khong_gap" { return "Không gặp · nicht angetroffen" }
        if !d.quyen { return "Quán thu hồi · zurückgezogen" }
        let kp = [km(d.kmToi), phut(d.phutToi)].compactMap { $0 }.joined(separator: " · ")
        if d.trangThai == "dang" { return "Đang giao · unterwegs" + (kp.isEmpty ? "" : " · \(kp)") }
        return kp.isEmpty ? "Chờ · offen" : kp
    }

    /// Ly do may chu bo qua don khi quet.
    static func boQua(_ ly: String?) -> String {
        switch ly {
        case "khong_phai_don_giao": return "không phải đơn giao · keine Lieferung"
        case "da_xu_ly": return "đã xong / hủy · erledigt / storniert"
        case "chua_nhan_don": return "quán chưa nhận đơn · noch nicht angenommen"
        case "da_giao": return "đã giao · bereits zugestellt"
        case "qua_nhieu_diem": return "chuyến đã đủ điểm · Tour voll"
        case "lieferando_giao": return "tài xế Lieferando giao · Lieferando-Fahrer"
        case "cua_nguoi_khac": return "đang ở lái xe khác · bei anderem Fahrer"
        case "da_chuyen_cho": return "đã chuyển cho lái xe khác · an Kollegen übergeben"
        case "da_thu_hoi": return "quán đã thu hồi khỏi bạn · zurückgezogen"
        case "da_bi_tu_choi": return "yêu cầu đã bị từ chối · abgelehnt"
        case "thieu_lien_he": return "thiếu địa chỉ / SĐT — nhập trong AN Courier · Adresse / Telefon fehlt"
        case nil, "": return "không rõ · unbekannt"
        default: return ly!
        }
    }

    /// (soat A3) Ket qua them don / mo chuyen theo "them" + "bo_qua".
    static func ketQuaThem(_ j: Js, moChuyen: Bool = false) -> String {
        var moi = 0, daCo = 0
        for x in j["them"].arr where x.isObject {
            if x["da_co"].boolOr(false) { daCo += 1 } else { moi += 1 }
        }
        var phan: [String] = []
        if moChuyen { phan.append("Đã mở chuyến · Tour gestartet") }
        else if moi > 0 { phan.append("Đã thêm \(moi) đơn · \(moi) hinzugefügt") }
        else if daCo > 0 { phan.append("Đơn đã có trong chuyến · Schon in der Tour") }
        for x in j["bo_qua"].arr where x.isObject {
            phan.append("#\(x["so_hien_thi"].strOr("?")): \(boQua(x["ly"].str))")
        }
        if phan.isEmpty { phan.append("Không thêm được đơn · Nicht hinzugefügt") }
        return phan.joined(separator: " · ")
    }

    /// (soat A7) Loi khi MO chuyen tu QR.
    static func loiQr(_ ma: Int, _ loi: String?) -> String {
        switch loi {
        case "het_han", "link_het_han": return "QR đã hết hạn · QR-Code abgelaufen"
        case "khong_thay", "link_sai": return "QR không đúng · QR-Code ungültig"
        default: return self.loi(ma, loi)
        }
    }

    /// Ma loi may chu -> chu.
    static func loi(_ ma: Int, _ loi: String?) -> String {
        switch loi {
        case "link_sai": return "QR không đúng · QR-Code ungültig"
        case "link_het_han": return "QR đã hết hạn · QR-Code abgelaufen"
        case "het_han": return "Chuyến đã kết thúc · Tour beendet"
        case "khong_thay": return "Không thấy · Nicht gefunden"
        case "qua_nhieu_lan": return "Thử lại sau ít phút · Bitte später erneut"
        case "da_xu_ly": return "Quán đã xử lý đơn này · Bereits erledigt"
        case "qua_han_hoan_tac": return "Quá 5 phút – gọi quán · Restaurant anrufen"
        case "het_quyen", "da_thu_hoi": return "Quán đã thu hồi đơn này · Vom Restaurant zurückgezogen"
        case "link_trong": return "Link không còn đơn nào · Keine Bestellungen"
        case "khong_them_duoc": return "Không thêm được đơn · Nicht hinzugefügt"
        case "gast_tat": return "Quán đã tắt chế độ không đăng nhập · Bitte anmelden"
        case "courier_tat": return "Quán đang tắt Courier · Courier ist ausgeschaltet"
        case "thu_lai": return "Thử lại · Bitte erneut"
        case "khong_co_chuyen": return "Chưa có chuyến · Keine Tour"
        case "chuyen_trong": return "Chưa có đơn nào · Noch keine Bestellung"
        case "don_cua_lai_xe_khac": return "Đơn của lái xe khác · gehört einem anderen Fahrer"
        case "don_da_huy": return "Đơn đã bị hủy – không giao · Bestellung storniert – nicht ausliefern"
        case "da_chuyen_cho": return "Đơn đã chuyển cho lái xe khác · An Kollegen übergeben"
        case "thieu_lien_he": return "Đơn thiếu địa chỉ / SĐT — nhập trong AN Courier hoặc báo quầy · Adresse / Telefon fehlt"
        case "da_xu_ly_chuyen_xong": return "Chuyến đã xong · Tour abgeschlossen"
        case "chi_nhan_json", "nguon_khong_hop_le", "csrf": return "App cần cập nhật · App-Update nötig (\(loi!))"
        default: return ma == 0 ? "Không có mạng · Keine Verbindung" : "Lỗi \(ma) · Fehler"
        }
    }
}
