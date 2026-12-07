import Foundation

/// Hang viec cho app lam (do nut widget tren CarPlay day vao — widget khong tu goi may chu de khoi
/// phai chia se token sang extension). App chinh rut hang nay ra lam khi mo len / active.
enum ViecChoLam {
    private static let khoa = "an.lai-xe.viec-cho"

    /// Them "da_giao:<id>".
    static func themDaGiao(_ diemId: Int64) {
        var ds = KhoChung.ud.stringArray(forKey: khoa) ?? []
        let v = "da_giao:\(diemId)"
        if !ds.contains(v) { ds.append(v); KhoChung.ud.set(ds, forKey: khoa) }
    }

    /// Rut het hang (va xoa). Tra ds id can "da giao".
    static func rutDaGiao() -> [Int64] {
        let ds = KhoChung.ud.stringArray(forKey: khoa) ?? []
        KhoChung.ud.removeObject(forKey: khoa)
        return ds.compactMap { $0.hasPrefix("da_giao:") ? Int64($0.dropFirst("da_giao:".count)) : nil }
    }

    // --- hang "chay" (mo ban do cho diem) do Siri / widget day vao; app mo Maps khi active.
    private static let khoaChay = "an.lai-xe.viec-chay"
    static func themChay(_ diemId: Int64) { KhoChung.ud.set(diemId == 0 ? -1 : diemId, forKey: khoaChay) }
    static func rutChay() -> Int64? {
        guard KhoChung.ud.object(forKey: khoaChay) != nil else { return nil }
        let v = Int64(KhoChung.ud.integer(forKey: khoaChay))
        KhoChung.ud.removeObject(forKey: khoaChay)
        return v
    }
}
