import Foundation
import ActivityKit

/// Thuoc tinh Live Activity cua chuyen (ActivityKit) — dung chung giua app va widget extension.
/// Live Activity tu hien tren CarPlay Dashboard (khong can entitlement CarPlay — docs/137 muc 2).
struct ChuyenActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var soHienThi: String
        var diaChi: String
        var dongTien: String
        var soConLai: Int
        var daGiao: Int
        var tongDiem: Int
        var diemId: Int64?
        var lat: Double?
        var lng: Double?
        var xongHet: Bool
    }

    var quanTen: String
    var demo: Bool
}
