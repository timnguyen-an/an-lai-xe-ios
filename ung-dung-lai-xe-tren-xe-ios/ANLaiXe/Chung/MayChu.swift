import Foundation

/// Nguon du lieu chuyen: may chu that (Gast, header X-Chuyen) hoac du lieu gia (che do demo).
/// Moi ham DONG BO (chay tren luong nen do BoChuyen cap) de giu doi xung voi ban Android va de unit test.
protocol NguonDuLieu: AnyObject {
    /// Mo chuyen Gast tu link lai xe dau tien. Tra loi co "token" (chi mot lan) + "chuyen".
    func moChuyen(_ link: LinkLaiXe) -> KetQua
    func xem() -> KetQua
    func themLink(_ link: LinkLaiXe) -> KetQua
    func batDau() -> KetQua
    func daGiao(_ diemId: Int64) -> KetQua
    func hoanTac(_ diemId: Int64) -> KetQua
}

/// Chan MOI chuyen huong (token khong bao gio di sang host khac).
private final class KhongChuyenHuong: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)      // khong theo redirect
    }
}

/// Goi API Courier cua quan nhu PWA AN Courier che do GAST (xem HOP-DONG-API-LAI-XE.md cua ban Android):
/// - Khong cookie, khong Origin, khong X-CSRF (Gast khong dung phien).
/// - Ghi: Content-Type application/json, than JSON <= 64 KB.
/// - Khong theo chuyen huong. Chi HTTPS. Khong ghi nhat ky token / du lieu khach.
final class MayChuThat: NguonDuLieu {
    private let goc: String
    private let dauMay: () -> String
    private var token: String?
    private(set) var tokenMoi: String?

    private let phien: URLSession

    init(goc: String, dauMay: @escaping () -> String, token: String?) {
        self.goc = goc
        self.dauMay = dauMay
        self.token = token
        let c = URLSessionConfiguration.ephemeral          // khong luu cookie / cache ra dia
        c.httpCookieStorage = nil
        c.httpShouldSetCookies = false
        c.httpCookieAcceptPolicy = .never
        c.urlCache = nil
        c.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        c.timeoutIntervalForRequest = 20
        c.timeoutIntervalForResource = 35
        c.tlsMinimumSupportedProtocolVersion = .TLSv12
        self.phien = URLSession(configuration: c, delegate: KhongChuyenHuong(), delegateQueue: nil)
    }

    private func goi(_ duong: String, than: [String: Any]?, them: [String: String] = [:]) -> KetQua {
        guard let url = URL(string: goc + duong), url.scheme == "https" else {
            return KetQua(ma: 0, js: Js(["loi": "khong_https"]))
        }
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        req.httpShouldHandleCookies = false
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.setValue("no-store", forHTTPHeaderField: "Cache-Control")
        req.setValue(CauHinh.userAgent, forHTTPHeaderField: "User-Agent")
        if duong.hasPrefix("/api/chuyen") { req.setValue(dauMay(), forHTTPHeaderField: "X-May-Cr") }
        if let t = token { req.setValue(t, forHTTPHeaderField: "X-Chuyen") }
        for (k, v) in them { req.setValue(v, forHTTPHeaderField: k) }
        if let than = than {
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = jsonData(than)
        } else {
            req.httpMethod = "GET"
        }

        // Dong bo hoa (BoChuyen da goi tren luong nen).
        var out = KetQua(ma: 0, js: Js(nil))
        let sem = DispatchSemaphore(value: 0)
        let task = phien.dataTask(with: req) { data, resp, _ in
            if let http = resp as? HTTPURLResponse {
                out = KetQua(ma: http.statusCode, js: Js.parse(data))
            } else {
                out = KetQua(ma: 0, js: Js(nil))     // mat mang / loi -> ma 0
            }
            sem.signal()
        }
        task.resume()
        sem.wait()
        return out
    }

    private func phieuThan(_ l: LinkLaiXe) -> [String: Any] {
        var m: [String: Any] = [:]
        if let s = l.sdtPhieu { m["sdt_phieu"] = s }
        if let a = l.dcPhieu { m["dc_phieu"] = a }
        return m
    }

    func moChuyen(_ link: LinkLaiXe) -> KetQua {
        let kq = goi("/api/chuyen/gast", than: phieuThan(link), them: ["X-Lai-Xe": link.token])
        if kq.ok, let t = kq.js["token"].str, DocLink.tokenDung(t) { token = t; tokenMoi = t }
        return kq
    }

    func xem() -> KetQua { goi("/api/chuyen", than: nil) }
    func themLink(_ link: LinkLaiXe) -> KetQua {
        var b = phieuThan(link); b["link"] = link.token
        return goi("/api/chuyen/them", than: b)
    }
    func batDau() -> KetQua { goi("/api/chuyen/bat-dau", than: ["vi_tri": false]) }
    func daGiao(_ diemId: Int64) -> KetQua { goi("/api/chuyen/diem/\(diemId)/da-giao", than: [:]) }
    func hoanTac(_ diemId: Int64) -> KetQua { goi("/api/chuyen/diem/\(diemId)/hoan-tac", than: [:]) }
}
