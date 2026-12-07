import XCTest

/// Ban sinh doi DocLinkTest.kt — loc host bang DANH SACH CHO PHEP, token, SDT/dia chi tren QR.
final class DocLinkTests: XCTestCase {
    let ma = "AbCdEfGhIjKlMnOpQrStUv"                         // 22 ky tu
    let k = "0123456789abcdefghijABCDEFGHIJ_-0123456789a"     // 43 ky tu
    var tk: String { "\(ma).\(k)" }

    let bang = DocLink.docBang(
        "an:hinterzarten.anrestaurants.de|bonhub.hinterzarten.anrestaurants.de|an-restaurant-hinterzarten.de|www.an-restaurant-hinterzarten.de;" +
        "anf:furtwangen.anrestaurants.de|bonhub.furtwangen.anrestaurants.de")
    func cho(_ h: String) -> String? { bang[h] }

    func testLinkPhieuDon() {
        let l = DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html#t=\(tk)", cho)
        XCTAssertNotNil(l)
        XCTAssertEqual(l?.goc, "https://hinterzarten.anrestaurants.de")
        XCTAssertEqual(l?.token, tk)
        XCTAssertNil(l?.sdtPhieu); XCTAssertNil(l?.dcPhieu)
    }

    func testLinkCourierCoSdtVaDiaChi() {
        let l = DocLink.doc("https://furtwangen.anrestaurants.de/courier/?tu=lx#t=\(tk)&g=%2B4976521234,5678&a=Musterstra%C3%9Fe+1%2C+79856+Hinterzarten", cho)
        XCTAssertEqual(l?.sdtPhieu, "+4976521234,5678")
        XCTAssertEqual(l?.dcPhieu, "Musterstraße 1, 79856 Hinterzarten")
    }

    func testSdtCoDauCongKhongMaHoa() {
        let l = DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html#t=\(tk)&g=+4976521234", cho)
        XCTAssertEqual(l?.sdtPhieu, "+4976521234")
    }

    func testDiaChiSaiKhuonBiBoNhungLinkVanChay() {
        let l = DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html#t=\(tk)&a=%3Cscript%3E", cho)
        XCTAssertNil(l?.dcPhieu)
        XCTAssertEqual(l?.token, tk)
    }

    func testChiaSeCoKemChu() {
        let l = DocLink.doc("Chuyến tối nay: https://an-restaurant-hinterzarten.de/lai-xe.html#t=\(tk) xin cảm ơn", cho)
        XCTAssertEqual(l?.goc, "https://an-restaurant-hinterzarten.de")
    }

    func testTuChoiHostLa() {
        XCTAssertNil(DocLink.doc("https://evil.example.com/lai-xe.html#t=\(tk)", cho))
        XCTAssertNil(DocLink.doc("https://anrestaurants.de.evil.com/lai-xe.html#t=\(tk)", cho))
        XCTAssertNil(DocLink.doc("https://xanrestaurants.de/lai-xe.html#t=\(tk)", cho))
    }

    func testTuChoiMoiHostMayThu() {   // (soat A5) danh sach dung ten, khong so tien to
        for h in ["thu", "thuf", "hub-thu", "hub-thu-f", "may-chu", "may-chu-f", "may-chu2", "test", "courier",
                  "www", "admin", "hinterzarten-thu", "xhinterzarten", "thu.hinterzarten", "furtwangen.thu"] {
            XCTAssertNil(DocLink.doc("https://\(h).anrestaurants.de/lai-xe.html#t=\(tk)", cho), "host \(h) khong duoc lot")
        }
        XCTAssertNil(DocLink.doc("https://thu.an-restaurant-hinterzarten.de/lai-xe.html#t=\(tk)", cho))
    }

    func testCungQuanNhieuTenMien() {  // (soat B14)
        XCTAssertEqual(DocLink.doc("https://an-restaurant-hinterzarten.de/lai-xe.html#t=\(tk)", cho)?.quan, "an")
        XCTAssertEqual(DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html#t=\(tk)", cho)?.quan, "an")
        XCTAssertEqual(DocLink.doc("https://bonhub.hinterzarten.anrestaurants.de/courier/#t=\(tk)", cho)?.quan, "an")
        XCTAssertEqual(DocLink.doc("https://furtwangen.anrestaurants.de/courier/#t=\(tk)", cho)?.quan, "anf")
        XCTAssertEqual(DocLink.quanCuaGoc("https://an-restaurant-hinterzarten.de", cho), "an")
    }

    func testBangMacDinh() {
        let b = DocLink.bangMacDinh
        XCTAssertEqual(b["hinterzarten.anrestaurants.de"], "an")
        XCTAssertEqual(b["an-restaurant-hinterzarten.de"], "an")
        XCTAssertEqual(b["furtwangen.anrestaurants.de"], "anf")
        XCTAssertTrue(b.keys.allSatisfy { !$0.hasPrefix("thu") && !$0.hasPrefix("may-chu") && !$0.hasPrefix("courier.") && !$0.hasPrefix("test.") && !$0.contains("hub-thu") })
    }

    func testTuChoiHttpUserinfoCong() {
        XCTAssertNil(DocLink.doc("http://hinterzarten.anrestaurants.de/lai-xe.html#t=\(tk)", cho))
        XCTAssertNil(DocLink.doc("https://a@hinterzarten.anrestaurants.de/lai-xe.html#t=\(tk)", cho))
        XCTAssertNil(DocLink.doc("https://hinterzarten.anrestaurants.de:8443/lai-xe.html#t=\(tk)", cho))
    }

    func testTuChoiDuongKhacVaTokenSai() {
        XCTAssertNil(DocLink.doc("https://hinterzarten.anrestaurants.de/admin/#t=\(tk)", cho))
        XCTAssertNil(DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html#t=\(ma).ngan", cho))
        XCTAssertNil(DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html", cho))
        XCTAssertNil(DocLink.doc("https://hinterzarten.anrestaurants.de/lai-xe.html#eyJiYXNlNjQiOjF9", cho)) // QR don tay: chua ho tro
        XCTAssertNil(DocLink.doc(nil, cho))
    }

    func testTokenDung() {
        XCTAssertTrue(DocLink.tokenDung(tk))
        XCTAssertFalse(DocLink.tokenDung("\(tk)\n"))
        XCTAssertFalse(DocLink.tokenDung("abc.def"))
    }
}
