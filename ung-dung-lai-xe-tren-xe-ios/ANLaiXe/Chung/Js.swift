import Foundation

/// Trinh doc JSON nhe, giong org.json cua ban Android (optString / optLong / optBool...).
/// Boc `Any?` tu JSONSerialization. Khong nem loi: thieu khoa / sai kieu -> nil, de phan doc an toan
/// (soat B10: thieu "id" khong duoc lam vang app; N4: thieu khoa "chuyen" != "het chuyen").
struct Js {
    let raw: Any?

    init(_ raw: Any?) { self.raw = raw }

    /// Doc tu chuoi JSON. raw = nil neu khong phan tich duoc (tra loi la / khong phai JSON).
    static func parse(_ data: Data?) -> Js {
        guard let data = data, !data.isEmpty,
              let obj = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        else { return Js(nil) }
        return Js(obj)
    }

    static func parse(_ s: String) -> Js { parse(s.data(using: .utf8)) }

    var isObject: Bool { raw is [String: Any] }
    var isNullOrMissing: Bool { raw == nil || raw is NSNull }

    /// Co khoa [k] (du gia tri la null)?
    func has(_ k: String) -> Bool { (raw as? [String: Any])?.index(forKey: k) != nil }

    /// Khoa [k] co mat VA gia tri la null (phan biet voi thieu khoa).
    func isExplicitNull(_ k: String) -> Bool {
        guard let d = raw as? [String: Any] else { return false }
        return d.index(forKey: k) != nil && d[k] is NSNull
    }

    subscript(_ k: String) -> Js { Js((raw as? [String: Any])?[k]) }
    subscript(_ i: Int) -> Js {
        guard let a = raw as? [Any], i >= 0, i < a.count else { return Js(nil) }
        return Js(a[i])
    }

    var arr: [Js] { (raw as? [Any])?.map { Js($0) } ?? [] }
    var count: Int { (raw as? [Any])?.count ?? 0 }

    /// Chuoi khong rong, nguoc lai nil (giong optStringOrNull).
    var str: String? {
        if let s = raw as? String { return s.isEmpty ? nil : s }
        return nil
    }
    func strOr(_ d: String) -> String { str ?? d }

    var long: Int64? {
        if let n = raw as? NSNumber, !(raw is NSNull) { return n.int64Value }
        return nil
    }
    func longOr(_ d: Int64) -> Int64 { long ?? d }

    var int: Int? { long.map { Int($0) } }
    func intOr(_ d: Int) -> Int { int ?? d }

    var double: Double? {
        if let n = raw as? NSNumber, !(raw is NSNull) { return n.doubleValue }
        return nil
    }

    var bool: Bool? {
        if let n = raw as? NSNumber, !(raw is NSNull) { return n.boolValue }
        return nil
    }
    func boolOr(_ d: Bool) -> Bool { bool ?? d }
}

/// Dung JSON de gui len may chu (than POST). Chi cac kieu JSON hop le.
func jsonData(_ dict: [String: Any]) -> Data {
    (try? JSONSerialization.data(withJSONObject: dict, options: [])) ?? Data("{}".utf8)
}
