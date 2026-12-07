import Foundation

/// Cau hinh co dinh cua app (thay cho BuildConfig cua ban Android).
enum CauHinh {
    static let phienBan = "1.0.0"
    static let userAgent = "AN-LaiXe-TrenXe-iOS/\(phienBan)"

    /// App Group de app chinh + widget + Live Activity dung chung du lieu "don tiep theo".
    /// LUU Y (CHUA THU): App Group can bat capability; voi Apple ID mien phi, AltStore/SideStore phai
    /// dang ky nhom nay khi ky. Neu khong co App Group, Live Activity van chay (app day truc tiep qua ActivityKit),
    /// chi widget man hinh chinh khong doc duoc du lieu moi. Xem README muc "Gioi han Apple ID mien phi".
    static let appGroup = "group.com.timnguyen.laixexe"

    /// (soat A5 / B14) CHI gui token toi dung cac host nay, nhom theo quan.
    /// Cung quan = cung tien trinh may chu = cung chuyen (an-restaurant-hinterzarten.de / hinterzarten.anrestaurants.de).
    /// Host may thu (thu., thuf., hub-thu., hub-thu-f., may-chu*, test., courier.) KHONG co trong bang -> bi tu choi.
    /// Furtwangen co ten mien chinh rieng thi them vao nhom anf.
    static let quanHost =
        "an:hinterzarten.anrestaurants.de|bonhub.hinterzarten.anrestaurants.de|an-restaurant-hinterzarten.de|www.an-restaurant-hinterzarten.de;" +
        "anf:furtwangen.anrestaurants.de|bonhub.furtwangen.anrestaurants.de"
}
