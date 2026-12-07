import XCTest

/// (TB-2) Hang viec nut widget / Live Activity / Siri day vao cho app lam. App rut hang nay luc khoi dong nguoi
/// VA luc active (khong chi onChange active), nen co che hang phai chac: khong trung, rut het mot lan.
final class ViecChoLamTests: XCTestCase {
    override func setUp() {
        super.setUp()
        _ = ViecChoLam.rutDaGiao()      // don sach truoc moi test (UserDefaults dung chung)
        _ = ViecChoLam.rutChay()
    }

    func testDaGiaoThemRutKhongTrung() {
        ViecChoLam.themDaGiao(5)
        ViecChoLam.themDaGiao(5)       // trung -> bo
        ViecChoLam.themDaGiao(6)
        XCTAssertEqual(ViecChoLam.rutDaGiao().sorted(), [5, 6])
        XCTAssertTrue(ViecChoLam.rutDaGiao().isEmpty, "rut roi thi hang phai rong")
    }

    func testChayThemRut() {
        XCTAssertNil(ViecChoLam.rutChay())
        ViecChoLam.themChay(9)
        XCTAssertEqual(ViecChoLam.rutChay(), 9)
        XCTAssertNil(ViecChoLam.rutChay(), "rut roi thi khong con")
    }
}
