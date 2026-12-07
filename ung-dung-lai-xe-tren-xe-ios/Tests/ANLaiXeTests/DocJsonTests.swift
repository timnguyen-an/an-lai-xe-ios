import XCTest

/// Doc JSON -> Chuyen / Diem, va 3 truong hop KhoiChuyen (soat N4 + B10).
final class DocJsonTests: XCTestCase {

    private func chuyenJs(_ diem: [[String: Any]], trangThai: String = "gom") -> [String: Any] {
        ["id": 1, "loai": "gast", "trang_thai": trangThai,
         "quan": ["ten": "AN", "dien_thoai": "+49", "dia_chi": "X"],
         "tong": ["km": 3.0, "phut": 7], "diem": diem]
    }
    private func donDiem(id: Int64, tt: String = "cho", quyen: Bool = true, donTt: String = "bangiao",
                         phaiThu: Any = 1000, daTra: Bool = false, toa: [Double]? = [47.9, 8.1]) -> [String: Any] {
        var o: [String: Any] = ["id": id, "bac": 1, "nguon": "don", "so_hien_thi": "A1",
                                "trang_thai": tt, "quyen": quyen, "don_trang_thai": donTt]
        if let t = toa { o["toa"] = t }
        o["don"] = ["kh_ten": "Max", "kh_sdt": "+4976520", "dia_chi": ["duong": "Str 1", "plz": "79856", "thanh_pho": "H"],
                    "tong_cent": 1000, "phai_thu_cent": phaiThu, "da_tra": daTra, "cach_tra": "bar",
                    "mon": [["ten": "Pho", "sl": 2]]] as [String: Any]
        return o
    }

    func testDocChuyenCoDiem() {
        let c = DocJson.chuyen(Js(chuyenJs([donDiem(id: 5)])))
        XCTAssertEqual(c?.id, 1)
        XCTAssertEqual(c?.diem.count, 1)
        XCTAssertEqual(c?.diem.first?.id, 5)
        XCTAssertEqual(c?.diem.first?.duong, "Str 1")
        XCTAssertEqual(c?.diem.first?.toa?.lat, 47.9)
        XCTAssertTrue(c?.diem.first?.conPhaiGiao == true)
    }

    func testThieuIdKhongVang() {       // (soat B10)
        var o = donDiem(id: 0)
        o.removeValue(forKey: "id")
        // chuyen thieu id -> nil, khong crash
        let c = DocJson.chuyen(Js(["loai": "gast", "diem": [o]]))
        XCTAssertNil(c)
    }

    func testKhoiChuyenHong_ThieuKhoa() {     // (N4) 200 khong co khoa "chuyen" -> Hong (giu phien)
        XCTAssertEqual(DocJson.khoiChuyen(Js(["ok": true])), .hong)
    }

    func testKhoiChuyenHetChuyen_NullRoRang() {   // "chuyen": null -> HetChuyen
        XCTAssertEqual(DocJson.khoiChuyen(Js(["ok": true, "chuyen": NSNull()])), .hetChuyen)
    }

    func testKhoiChuyenCo() {
        let tl = Js(["ok": true, "chuyen": chuyenJs([donDiem(id: 9)])])
        if case .co(let c) = DocJson.khoiChuyen(tl) { XCTAssertEqual(c.diem.first?.id, 9) }
        else { XCTFail("phai la .co") }
    }

    func testTienThieuPhaiThuThiXemPhieu() {   // (soat B9) phai_thu_cent null & chua tra -> "xem tren phieu"
        let d = DocJson.diem(Js(donDiem(id: 1, phaiThu: NSNull(), daTra: false)))
        XCTAssertTrue(Chu.tien(d).contains("Betrag siehe Bon"))
    }

    func testTrangThaiThuHoi() {
        let d = DocJson.diem(Js(donDiem(id: 1, quyen: false)))
        XCTAssertFalse(d.conPhaiGiao)
        XCTAssertTrue(Chu.trangThai(d).contains("zurückgezogen"))
    }

    func testKetQuaThem() {   // (soat A3)
        let j = Js(["them": [["da_co": false]], "bo_qua": [["so_hien_thi": "B2", "ly": "qua_nhieu_diem"]]])
        let s = Chu.ketQuaThem(j)
        XCTAssertTrue(s.contains("Đã thêm 1 đơn"))
        XCTAssertTrue(s.contains("#B2"))
        XCTAssertTrue(s.contains("Tour voll"))
        // khong them gi
        XCTAssertTrue(Chu.ketQuaThem(Js(["them": [], "bo_qua": []])).contains("Nicht hinzugefügt"))
    }
}
