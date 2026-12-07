import XCTest

/// (soat A6) Link den tu ngoai chi mo mot lan.
final class LocLinkTests: XCTestCase {
    let link = LinkLaiXe(goc: "https://hinterzarten.anrestaurants.de", quan: "an",
                         token: "AbCdEfGhIjKlMnOpQrStUv.0123456789abcdefghijABCDEFGHIJ_-0123456789a",
                         sdtPhieu: nil, dcPhieu: nil)

    func testMoLanDauDuoc() {
        XCTAssertTrue(LocLink.nenMo(taoLai: false, link: link, daDung: []))
    }

    func testTaoLaiKhongMo() {
        XCTAssertFalse(LocLink.nenMo(taoLai: true, link: link, daDung: []))
    }

    func testDaMoTruocThiBo() {
        let ds = LocLink.them([], link)
        XCTAssertFalse(LocLink.nenMo(taoLai: false, link: link, daDung: ds))
    }

    func testGiuToiDa50() {
        var ds: [String] = []
        for i in 0..<70 {
            let l = LinkLaiXe(goc: link.goc, quan: "an",
                              token: "AbCdEfGhIjKlMnOpQrSt\(String(format: "%02d", i)).0123456789abcdefghijABCDEFGHIJ_-0123456789a",
                              sdtPhieu: nil, dcPhieu: nil)
            ds = LocLink.them(ds, l)
        }
        XCTAssertEqual(ds.count, 50)
    }
}
