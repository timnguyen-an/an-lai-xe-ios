import Foundation

/// Anh chup gon "don tiep theo" + tien do chuyen, dung chung giua app, widget man hinh chinh va Live Activity.
/// KHONG chua token / SDT / ten khach day du khong can thiet — chi du de hien o man xe (dia chi + so don + tien).
struct DonTiepTheo: Codable, Equatable {
    var coChuyen: Bool
    var diemId: Int64?
    var soHienThi: String
    var diaChi: String
    var dongTien: String          // da dich san (Chu.tien)
    var ghiChu: String?
    var soConLai: Int             // con phai giao
    var tongDiem: Int
    var daGiao: Int
    var quanTen: String
    var demo: Bool
    var capNhat: TimeInterval
    // toa do de nut "Chay" tren widget mo ban do
    var lat: Double?
    var lng: Double?

    static let trong = DonTiepTheo(coChuyen: false, diemId: nil, soHienThi: "", diaChi: "", dongTien: "",
                                   ghiChu: nil, soConLai: 0, tongDiem: 0, daGiao: 0, quanTen: "", demo: false,
                                   capNhat: 0, lat: nil, lng: nil)

    /// URL Apple Maps dan duong (dung cho nut "Chạy" tren widget — mo thang, khong can app).
    var urlChay: URL? {
        if let la = lat, let ln = lng {
            return URL(string: String(format: "http://maps.apple.com/?daddr=%.6f,%.6f&dirflg=d", la, ln))
        }
        guard !diaChi.isEmpty, let e = diaChi.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) else { return nil }
        return URL(string: "http://maps.apple.com/?daddr=\(e)&dirflg=d")
    }

    /// Dung tu mot TrangThai BoChuyen.
    static func tu(_ t: BoChuyen.TrangThai) -> DonTiepTheo {
        guard let ch = t.chuyen else {
            return DonTiepTheo(coChuyen: t.cheDo != .trong, diemId: nil, soHienThi: "", diaChi: "", dongTien: "",
                               ghiChu: nil, soConLai: 0, tongDiem: 0, daGiao: 0, quanTen: "",
                               demo: t.cheDo == .demo, capNhat: Date().timeIntervalSince1970, lat: nil, lng: nil)
        }
        let d = ch.dangGiao ?? ch.conPhaiGiao.first
        let tong = ch.diem.count
        let xong = ch.daXong.count
        return DonTiepTheo(
            coChuyen: true,
            diemId: d?.id,
            soHienThi: d?.soHienThi ?? "",
            diaChi: d?.diaChi ?? (ch.conPhaiGiao.isEmpty ? "Giao xong hết · Alles zugestellt" : "—"),
            dongTien: d.map { Chu.tien($0) } ?? "",
            ghiChu: d.flatMap { $0.ghiChuLaiXe ?? $0.ghiChu },
            soConLai: ch.conPhaiGiao.count,
            tongDiem: tong,
            daGiao: xong,
            quanTen: ch.quanTen ?? "",
            demo: t.cheDo == .demo,
            capNhat: Date().timeIntervalSince1970,
            lat: d?.toa?.lat,
            lng: d?.toa?.lng
        )
    }
}

/// Doc / ghi anh chup qua App Group (app ghi, widget doc). Khong co App Group -> ve UserDefaults.standard
/// (chi app tu doc duoc; widget se thay trong — xem README "Gioi han Apple ID mien phi").
enum KhoChung {
    private static let khoaDon = "an.lai-xe.don-tiep-theo"

    static var ud: UserDefaults {
        UserDefaults(suiteName: CauHinh.appGroup) ?? .standard
    }

    static func ghi(_ d: DonTiepTheo) {
        if let data = try? JSONEncoder().encode(d) { ud.set(data, forKey: khoaDon) }
    }

    static func doc() -> DonTiepTheo {
        guard let data = ud.data(forKey: khoaDon),
              let d = try? JSONDecoder().decode(DonTiepTheo.self, from: data) else { return .trong }
        return d
    }
}
