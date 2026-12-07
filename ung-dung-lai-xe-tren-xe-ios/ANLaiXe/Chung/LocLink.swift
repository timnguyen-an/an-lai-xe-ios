import Foundation
import CryptoKit

/// (soat A6) Link den tu ngoai (Universal Link / scheme / QR quet) chi duoc mo MOT lan:
/// mo lai app / he dieu hanh giao lai cung URL -> bo; link da mo truoc day (dau bam SHA-256 cua token) -> bo.
/// Lai xe muon mo lai thi dung nut Quet / Dan trong app.
enum LocLink {
    static let giuToiDa = 50
    private static let kDaDung = "an.lai-xe.da-dung"

    static func dau(_ token: String) -> String {
        SHA256.hash(data: Data(token.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// Link co duoc mo khong (chua tung mo). [taoLai] = app duoc he thong khoi phuc trang thai (khong phai mo moi).
    static func nenMo(taoLai: Bool, link: LinkLaiXe, daDung: [String]) -> Bool {
        if taoLai { return false }
        return !daDung.contains(dau(link.token))
    }

    static func them(_ daDung: [String], _ link: LinkLaiXe) -> [String] {
        let d = dau(link.token)
        return Array((daDung.filter { $0 != d } + [d]).suffix(giuToiDa))
    }

    // ---- Luu danh sach dau da dung (UserDefaults; chi dau bam, khong luu token).
    static func daDungLuu(_ ud: UserDefaults = .standard) -> [String] {
        ud.stringArray(forKey: kDaDung) ?? []
    }
    static func ghiDaDung(_ ds: [String], _ ud: UserDefaults = .standard) {
        ud.set(ds, forKey: kDaDung)
    }
}
