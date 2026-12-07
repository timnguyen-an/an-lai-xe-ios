import Foundation
import Security

/// Phien chuyen da cat: goc quan + token chuyen Gast.
struct PhienLuu: Equatable { let goc: String; let token: String }

/// Noi cat phien (iOS: KhoAnToan/Keychain; unit test: kho gia). Moi ham co the chay tren LUONG NEN.
protocol KhoPhien: AnyObject {
    func docPhien() -> PhienLuu?
    /// Tra false neu khong cat duoc.
    @discardableResult func ghiPhien(_ p: PhienLuu?) -> Bool
    func dauMay() -> String
    func docDemo() -> Bool
    func ghiDemo(_ v: Bool)
}

/// Giu phien chuyen trong may bang iOS Keychain:
/// - kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly: KHONG sao luu iCloud, KHONG chuyen sang may khac
///   (tuong duong allowBackup=false + khong_sao_luu.xml cua ban Android).
/// - Token X-Chuyen + dau may X-May-Cr nam trong Keychain (da ma hoa san o tang he dieu hanh).
/// - KHONG BAO GIO ghi gia tri token ra nhat ky / clipboard / URL.
final class KhoAnToan: KhoPhien {
    private let dichVu = "an-lai-xe-tren-xe"
    private let kPhien = "phien"
    private let kMay = "may"
    private let kDemo = "an.lai-xe.demo"
    private var mayTam: String?
    private let ud = UserDefaults.standard
    private let khoa = NSLock()
    private let mayRe = try! NSRegularExpression(pattern: "^[A-Za-z0-9_-]{16,64}$")

    // ---- Keychain nen tang
    private func luu(_ k: String, _ v: Data) -> Bool {
        let truy: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: dichVu, kSecAttrAccount as String: k]
        SecItemDelete(truy as CFDictionary)
        var them = truy
        them[kSecValueData as String] = v
        them[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(them as CFDictionary, nil) == errSecSuccess
    }

    private func doc(_ k: String) -> Data? {
        let truy: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: dichVu, kSecAttrAccount as String: k,
                                   kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var ra: CFTypeRef?
        return SecItemCopyMatching(truy as CFDictionary, &ra) == errSecSuccess ? (ra as? Data) : nil
    }

    private func xoa(_ k: String) {
        let truy: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                   kSecAttrService as String: dichVu, kSecAttrAccount as String: k]
        SecItemDelete(truy as CFDictionary)
    }

    private func khopMay(_ s: String) -> Bool {
        mayRe.firstMatch(in: s, range: NSRange(s.startIndex..., in: s)) != nil
    }

    // ---- KhoPhien
    func docPhien() -> PhienLuu? {
        khoa.lock(); defer { khoa.unlock() }
        guard let d = doc(kPhien),
              let obj = try? JSONSerialization.jsonObject(with: d) as? [String: Any],
              let goc = obj["goc"] as? String, let tk = obj["tk"] as? String,
              goc.hasPrefix("https://"), DocLink.tokenDung(tk) else { return nil }
        return PhienLuu(goc: goc, token: tk)
    }

    @discardableResult func ghiPhien(_ p: PhienLuu?) -> Bool {
        khoa.lock(); defer { khoa.unlock() }
        guard let p = p else { xoa(kPhien); return true }
        guard let d = try? JSONSerialization.data(withJSONObject: ["goc": p.goc, "tk": p.token]) else { return false }
        return luu(kPhien, d)
    }

    /// Dau may (nhu anc-may cua PWA): ma ngau nhien 32 ky tu, giu mai. Keychain hong -> ma tam trong bo nho.
    func dauMay() -> String {
        khoa.lock(); defer { khoa.unlock() }
        if let d = doc(kMay), let s = String(data: d, encoding: .utf8), khopMay(s) { return s }
        if let m = mayTam { return m }
        var b = [UInt8](repeating: 0, count: 24)
        _ = SecRandomCopyBytes(kSecRandomDefault, b.count, &b)
        let m = Data(b).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        if let d = m.data(using: .utf8) { _ = luu(kMay, d) }
        mayTam = m
        return m
    }

    func docDemo() -> Bool { ud.bool(forKey: kDemo) }
    func ghiDemo(_ v: Bool) { ud.set(v, forKey: kDemo) }
}
