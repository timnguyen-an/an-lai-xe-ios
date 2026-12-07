import XCTest

/// Che do DEMO: du lieu gia cung khuon JSON may chu, phan doc + trang thai chay y nhu that.
final class DuLieuGiaTests: XCTestCase {
    func testXemCoChuyen() {
        let g = DuLieuGia()
        let kq = g.xem()
        XCTAssertTrue(kq.ok)
        guard case .co(let c) = DocJson.khoiChuyen(kq.js) else { return XCTFail("phai co chuyen") }
        XCTAssertEqual(c.loai, "gast")
        XCTAssertEqual(c.diem.count, 4)
        XCTAssertTrue(c.diem.contains { $0.huy })          // co don Storno
        XCTAssertFalse(c.conPhaiGiao.isEmpty)
    }

    func testBatDauRoiDaGiaoRoiHoanTac() {
        let g = DuLieuGia()
        _ = g.batDau()
        // sau batDau trang thai chay -> co diem "dang"
        if case .co(let c) = DocJson.khoiChuyen(g.xem().js) {
            XCTAssertEqual(c.trangThai, "chay")
            XCTAssertNotNil(c.dangGiao)
        } else { XCTFail() }

        XCTAssertTrue(g.daGiao(9001).ok)
        if case .co(let c) = DocJson.khoiChuyen(g.xem().js) {
            XCTAssertEqual(c.diem.first { $0.id == 9001 }?.trangThai, "da_giao")
        } else { XCTFail() }

        XCTAssertTrue(g.hoanTac(9001).ok)       // trong 5 phut -> duoc
        XCTAssertFalse(g.daGiao(9004).ok)       // don huy -> 409 da_xu_ly
        XCTAssertEqual(g.daGiao(9004).ma, 409)
        XCTAssertEqual(g.daGiao(12345).ma, 404) // khong co -> 404 khong_thay
    }
}
