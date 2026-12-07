import Foundation

/// CHE DO DEMO: du lieu gia trong may, KHONG goi mang. Tra JSON cung khuon may chu (api/chuyen.py _xem) de
/// phan doc JSON + man hinh + widget chay y nhu that. Ten / dia chi / SDT deu bia (Musterstrasse…).
final class DuLieuGia: NguonDuLieu {
    private final class D {
        let id: Int64; let so: String; let ten: String; let duong: String; let plz: String; let tp: String
        let toa: (Double, Double)?; let tong: Int64; let daTra: Bool; let cach: String; let km: Double; let phut: Int
        var tt: String; var giao: Date?; let donTt: String; let gc: String?
        init(_ id: Int64, _ so: String, _ ten: String, _ duong: String, _ plz: String, _ tp: String,
             _ toa: (Double, Double)?, _ tong: Int64, _ daTra: Bool, _ cach: String, _ km: Double, _ phut: Int,
             tt: String = "cho", giao: Date? = nil, donTt: String = "bangiao", gc: String? = nil) {
            self.id = id; self.so = so; self.ten = ten; self.duong = duong; self.plz = plz; self.tp = tp
            self.toa = toa; self.tong = tong; self.daTra = daTra; self.cach = cach; self.km = km; self.phut = phut
            self.tt = tt; self.giao = giao; self.donTt = donTt; self.gc = gc
        }
    }

    private var trangThai = "gom"
    private let ds: [D] = [
        D(9001, "A7K2Q", "Max Mustermann", "Musterstraße 1", "79856", "Hinterzarten", (47.9020, 8.1060), 3450, false, "bar", 1.7, 4,
          gc: "Klingel links · chuông bên trái"),
        D(9002, "B3M8X", "Erika Beispiel", "Beispielweg 12", "79856", "Hinterzarten", nil, 2890, true, "online", 3.0, 6),
        D(9003, "C9P4R", "Demo Kunde", "Probegasse 5", "79874", "Breitnau", (47.9330, 8.0790), 5120, false, "karte", 5.2, 9),
        D(9004, "D1T6Z", "Test Storno", "Teststraße 9", "79856", "Hinterzarten", nil, 1500, false, "bar", 6.1, 11, donTt: "huy"),
    ]

    private let lock = NSLock()
    private static let iso = ISO8601DateFormatter()

    private func chuyenJson() -> [String: Any] {
        let now = Date()
        let dangId: Int64? = trangThai == "chay" ? ds.first { $0.tt == "cho" && $0.donTt != "huy" }?.id : nil
        var diem: [[String: Any]] = []
        for (i, d) in ds.enumerated() {
            let hoan: Date? = d.giao.map { $0.addingTimeInterval(300) }.flatMap { $0 > now ? $0 : nil }
            var o: [String: Any] = [
                "id": d.id, "bac": i + 1, "nguon": "don", "so_hien_thi": d.so,
                "trang_thai": d.id == dangId ? "dang" : d.tt,
                "km_toi": d.km, "phut_toi": d.phut, "co_toa": d.toa != nil,
                "giao_luc": d.giao.map { Self.iso.string(from: $0) } ?? NSNull(),
                "khong_gap_luc": NSNull(),
                "hoan_tac_den": hoan.map { Self.iso.string(from: $0) } ?? NSNull(),
                "quyen": true, "don_trang_thai": d.donTt,
            ]
            let conDuLieu = d.donTt != "huy" && (d.giao == nil || hoan != nil)
            if conDuLieu {
                o["don"] = [
                    "id": "00000000-0000-0000-0000-00000000\(d.id)", "so_hien_thi": d.so, "trang_thai": d.donTt,
                    "kh_ten": d.ten, "kh_sdt": "+49 7652 000000",
                    "dia_chi": ["duong": d.duong, "plz": d.plz, "thanh_pho": d.tp],
                    "ghi_chu": NSNull(), "ghi_chu_lai_xe": d.gc ?? NSNull(),
                    "mon": [["ten": "Pho Bo", "sl": 2], ["ten": "Maki Lachs", "sl": 1]],
                    "tong_cent": d.tong, "phai_thu_cent": d.daTra ? 0 : d.tong,
                    "cach_tra": d.cach, "da_tra": d.daTra, "tra_online_cu": false,
                ] as [String: Any]
                o["dia_chi_chu"] = "\(d.duong), \(d.plz) \(d.tp)"
                if d.tt == "cho", let t = d.toa { o["toa"] = [t.0, t.1] }
            } else {
                o["dia_chi_chu"] = NSNull()
            }
            diem.append(o)
        }
        return [
            "id": 4242, "loai": "gast", "trang_thai": trangThai, "nhan": "Demo-Tour",
            "het": Self.iso.string(from: now.addingTimeInterval(12 * 3600)),
            "quan": ["ten": "AN Hinterzarten (DEMO)", "dien_thoai": "+49 7652 000000", "dia_chi": "Demo"],
            "tong": ["km": 12.4, "phut": 28], "diem": diem,
        ]
    }

    private func ok(_ them: [String: Any] = [:]) -> KetQua {
        var j: [String: Any] = ["ok": true, "chuyen": chuyenJson()]
        for (k, v) in them { j[k] = v }
        return KetQua(ma: 200, js: Js(j))
    }
    private func loi(_ ma: Int, _ l: String) -> KetQua { KetQua(ma: ma, js: Js(["loi": l])) }

    func moChuyen(_ link: LinkLaiXe) -> KetQua { lock.lock(); defer { lock.unlock() }; return ok(["token": "demo"]) }
    func xem() -> KetQua { lock.lock(); defer { lock.unlock() }; return ok(["loai": "gast"]) }
    func themLink(_ link: LinkLaiXe) -> KetQua { lock.lock(); defer { lock.unlock() }; return ok() }
    func batDau() -> KetQua { lock.lock(); defer { lock.unlock() }; trangThai = "chay"; return ok() }

    func daGiao(_ diemId: Int64) -> KetQua {
        lock.lock(); defer { lock.unlock() }
        guard let d = ds.first(where: { $0.id == diemId }) else { return loi(404, "khong_thay") }
        if d.donTt == "huy" { return loi(409, "da_xu_ly") }
        if d.tt != "da_giao" { d.tt = "da_giao"; d.giao = Date(); if trangThai == "gom" { trangThai = "chay" } }
        return ok()
    }

    func hoanTac(_ diemId: Int64) -> KetQua {
        lock.lock(); defer { lock.unlock() }
        guard let d = ds.first(where: { $0.id == diemId }) else { return loi(404, "khong_thay") }
        if d.tt != "da_giao" { return loi(409, "da_xu_ly") }
        if let g = d.giao, g.addingTimeInterval(300) < Date() { return loi(409, "qua_han_hoan_tac") }
        d.tt = "cho"; d.giao = nil
        return ok()
    }
}
