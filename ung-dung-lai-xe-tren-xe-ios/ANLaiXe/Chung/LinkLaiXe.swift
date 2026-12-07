import Foundation

/// Link lai xe (QR phieu / link chuyen quan gui) — cung khuon nhu ban Android (DocLink) va PWA AN Courier:
///   https://<host quan>/lai-xe.html#t=<ma>.<k>[&g=<SDT>][&a=<dia chi in tren phieu>]
///   https://<host quan>/courier/?tu=lx#t=<ma>.<k>...
/// Token <ma>.<k>: ma 22–64 ky tu [A-Za-z0-9_-], k dung 43 ky tu.
/// `quan` = ma quan ("an" Hinterzarten, "anf" Furtwangen): nhieu ten mien CUNG mot quan chay cung chuyen.
struct LinkLaiXe: Equatable {
    let goc: String          // "https://<host>"
    let quan: String         // ma quan
    let token: String        // <ma>.<k>
    let sdtPhieu: String?
    let dcPhieu: String?
}

enum DocLink {
    // Giong cac Regex cua ban Android.
    private static let TOKEN = try! NSRegularExpression(pattern: "^[A-Za-z0-9_-]{22,64}\\.[A-Za-z0-9_-]{43}$")
    private static let PHAN  = try! NSRegularExpression(pattern: "^t=([A-Za-z0-9_-]{22,64}\\.[A-Za-z0-9_-]{43})((?:&[a-z]=[^&]*)*)$")
    private static let SDT_QR = try! NSRegularExpression(pattern: "^\\+[1-9]\\d{6,14}(,\\d{4,12})?$")
    private static let DC_QR  = try! NSRegularExpression(pattern: "^(?=.*\\d)(?=.*[^\\W\\d_])[^<>\"`{}\\\\\\u0000-\\u001f\\u007f]{8,200}$")
    private static let DC_PLZ = try! NSRegularExpression(pattern: "(^|[\\s,])\\d{5}(\\s|,|$)")
    private static let HTTPS  = try! NSRegularExpression(pattern: "https://\\S+")
    private static let MAY_RE = try! NSRegularExpression(pattern: "^[A-Za-z0-9_-]{16,64}$")

    private static func khop(_ re: NSRegularExpression, _ s: String) -> Bool {
        re.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }

    static func tokenDung(_ s: String?) -> Bool {
        guard let s = s, s.count <= 120 else { return false }
        return khop(TOKEN, s)
    }

    /// Bang host -> ma quan, khuon "an:host1|host2;anf:host3". CHI host dung ten moi duoc nhan.
    static func docBang(_ s: String) -> [String: String] {
        var ra: [String: String] = [:]
        for nhom in s.split(separator: ";", omittingEmptySubsequences: false) {
            let parts = nhom.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
            guard parts.count == 2 else { continue }
            let ma = parts[0].trimmingCharacters(in: .whitespaces).lowercased()
            if ma.isEmpty { continue }
            for h in parts[1].split(separator: "|", omittingEmptySubsequences: false) {
                let host = h.trimmingCharacters(in: .whitespaces).lowercased()
                if !host.isEmpty { ra[host] = ma }
            }
        }
        return ra
    }

    static let bangMacDinh: [String: String] = docBang(CauHinh.quanHost)

    static func quanCuaHostMacDinh(_ host: String) -> String? { bangMacDinh[host.lowercased()] }

    /// Ma quan cua mot goc "https://host" (nil neu khong trong bang).
    static func quanCuaGoc(_ goc: String?, _ quanCua: (String) -> String? = quanCuaHostMacDinh) -> String? {
        guard let goc = goc else { return nil }
        let host = goc.hasPrefix("https://") ? String(goc.dropFirst("https://".count)) : goc
        return quanCua(host)
    }

    /// Doc mot chuoi lai xe dan / quet / chia se. nil neu sai khuon hoac host khong trong bang.
    static func doc(_ chuoi: String?, _ quanCua: (String) -> String? = quanCuaHostMacDinh) -> LinkLaiXe? {
        guard let chuoi = chuoi else { return nil }
        let trimmed = chuoi.trimmingCharacters(in: .whitespacesAndNewlines)
        // chia se tu app khac co the kem chu: lay doan https://... dau tien
        guard let r = HTTPS.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
              let rr = Range(r.range, in: trimmed) else { return nil }
        let s = String(trimmed[rr])
        if s.count > 1200 { return nil }
        let sauGiao = String(s.dropFirst("https://".count))
        let catIdx = sauGiao.firstIndex(where: { $0 == "/" || $0 == "?" || $0 == "#" })
        let hostPort = catIdx == nil ? sauGiao : String(sauGiao[sauGiao.startIndex..<catIdx!])
        if hostPort.contains("@") || hostPort.contains(":") { return nil }   // khong nhan user@host / cong
        let host = hostPort.lowercased()
        guard let quan = quanCua(host) else { return nil }
        let conLai = catIdx == nil ? "" : String(sauGiao[catIdx!...])
        guard let thang = conLai.firstIndex(of: "#") else { return nil }
        let truocThang = String(conLai[conLai.startIndex..<thang])
        let duong = String(truocThang.split(separator: "?", maxSplits: 1, omittingEmptySubsequences: false).first ?? "")
        if duong != "/lai-xe.html" && !duong.hasPrefix("/courier/") { return nil }
        let sauThang = String(conLai[conLai.index(after: thang)...])
        guard let m = PHAN.firstMatch(in: sauThang, range: NSRange(sauThang.startIndex..., in: sauThang)),
              m.numberOfRanges >= 3,
              let tkR = Range(m.range(at: 1), in: sauThang) else { return nil }
        let token = String(sauThang[tkR])
        var sdt: String? = nil
        var dc: String? = nil
        if let phanR = Range(m.range(at: 2), in: sauThang) {
            let phan = String(sauThang[phanR])
            for p in phan.split(separator: "&", omittingEmptySubsequences: false) {
                if p.isEmpty || p.count > 700 { continue }
                let k = p.first!
                let giaTri = String(p.dropFirst(2))
                // key != 'a': giu dau '+' nguyen van (so dien thoai), khong coi la dau cach
                let chuanBi = (k == "a") ? giaTri : giaTri.replacingOccurrences(of: "+", with: "%2B")
                guard let v = chuanBi.removingPercentEncoding else { continue }
                if k == "g", v.count <= 60, khop(SDT_QR, v) { sdt = v }
                if k == "a" {
                    let g = v.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    if khop(DC_QR, g), DC_PLZ.firstMatch(in: g, range: NSRange(g.startIndex..., in: g)) != nil { dc = g }
                }
            }
        }
        return LinkLaiXe(goc: "https://\(host)", quan: quan, token: token, sdtPhieu: sdt, dcPhieu: dc)
    }

    static func dauMayHopLe(_ s: String) -> Bool { khop(MAY_RE, s) }
}
