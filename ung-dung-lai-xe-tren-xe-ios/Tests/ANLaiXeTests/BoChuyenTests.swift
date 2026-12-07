import XCTest

// Cac lop Chung (BoChuyen, DocLink, …) duoc bien dich thang vao thang test (xem project.yml) nen khong can import.

// ---- Kho phien gia ----
final class KhoGia: KhoPhien {
    var phien: PhienLuu?
    var demo = false
    var ghiPhienOk = true
    private(set) var soXoaPhien = 0
    func docPhien() -> PhienLuu? { phien }
    @discardableResult func ghiPhien(_ p: PhienLuu?) -> Bool {
        if !ghiPhienOk { return false }
        if p == nil { soXoaPhien += 1 }
        phien = p; return true
    }
    func dauMay() -> String { "maymaymaymaymaymay12" }   // >=16 ky tu hop le
    func docDemo() -> Bool { demo }
    func ghiDemo(_ v: Bool) { demo = v }
}

// ---- Nguon du lieu gia (co the kich ban) ----
final class NguonGia: NguonDuLieu {
    var moChuyenF: () -> KetQua
    var xemF: () -> KetQua
    var themF: () -> KetQua
    var batDauF: () -> KetQua
    var daGiaoF: (Int64) -> KetQua
    var hoanTacF: (Int64) -> KetQua

    init(xem: @escaping () -> KetQua) {
        self.xemF = xem
        self.moChuyenF = { KetQua(ma: 200, js: Js(["ok": true])) }
        self.themF = xem
        self.batDauF = xem
        self.daGiaoF = { _ in xem() }
        self.hoanTacF = { _ in xem() }
    }
    func moChuyen(_ link: LinkLaiXe) -> KetQua { moChuyenF() }
    func xem() -> KetQua { xemF() }
    func themLink(_ link: LinkLaiXe) -> KetQua { themF() }
    func batDau() -> KetQua { batDauF() }
    func daGiao(_ diemId: Int64) -> KetQua { daGiaoF(diemId) }
    func hoanTac(_ diemId: Int64) -> KetQua { hoanTacF(diemId) }
}

final class BoChuyenTests: XCTestCase {
    let gocHin = "https://hinterzarten.anrestaurants.de"
    let tokenHopLe = "AbCdEfGhIjKlMnOpQrStUv.0123456789abcdefghijABCDEFGHIJ_-0123456789a"

    private func chuyenJs(_ diem: [[String: Any]], tt: String = "gom") -> [String: Any] {
        ["id": 1, "loai": "gast", "trang_thai": tt,
         "quan": ["ten": "AN", "dien_thoai": "+49", "dia_chi": "X"],
         "tong": ["km": 3.0, "phut": 7], "diem": diem]
    }
    private func diem(_ id: Int64, tt: String = "cho") -> [String: Any] {
        ["id": id, "bac": 1, "nguon": "don", "so_hien_thi": "A1", "trang_thai": tt, "quyen": true,
         "don_trang_thai": "bangiao", "toa": [47.9, 8.1],
         "don": ["kh_ten": "Max", "kh_sdt": "+497652", "dia_chi": ["duong": "Str 1", "plz": "79856", "thanh_pho": "H"],
                 "tong_cent": 1000, "phai_thu_cent": 1000, "da_tra": false, "cach_tra": "bar",
                 "mon": [["ten": "Pho", "sl": 1]]] as [String: Any]]
    }
    private func ok(_ diem: [[String: Any]], tt: String = "gom", them: [String: Any] = [:]) -> KetQua {
        var j: [String: Any] = ["ok": true, "chuyen": chuyenJs(diem, tt: tt)]
        for (k, v) in them { j[k] = v }
        return KetQua(ma: 200, js: Js(j))
    }
    private func loi(_ ma: Int, _ l: String) -> KetQua { KetQua(ma: ma, js: Js(["loi": l])) }
    private func hetChuyen() -> KetQua { KetQua(ma: 200, js: Js(["ok": true, "chuyen": NSNull()])) }

    private func linkHin() -> LinkLaiXe { LinkLaiXe(goc: gocHin, quan: "an", token: tokenHopLe, sdtPhieu: nil, dcPhieu: nil) }

    /// BoChuyen chay dong bo (moi closure chay ngay) voi phien da luu.
    private func moVoiPhien(_ nguon: NguonGia) -> (BoChuyen, KhoGia) {
        let kho = KhoGia(); kho.phien = PhienLuu(goc: gocHin, token: tokenHopLe)
        let bo = BoChuyen(kho: kho, nenDoc: { $0() }, nenGhi: { $0() }, chinh: { $0() },
                          taoNguon: { _, _, _ in nguon })
        bo.khoiTao()
        return (bo, kho)
    }

    // 1 (A1/B2) — Quet QR cu het han khi dang chay chuyen -> KHONG xoa chuyen
    func testQuetQrHetHanKhongXoaChuyen() {
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        let (bo, kho) = moVoiPhien(n)
        n.themF = { self.loi(410, "link_het_han") }     // /them tra 410 link_het_han cho QR cu
        bo.nhanLink(linkHin())
        XCTAssertEqual(bo.tt.cheDo, .that)
        XCTAssertNotNil(bo.tt.chuyen)
        XCTAssertNotNil(kho.phien)
    }

    // 2 — GET 410 loi KHAC het_han -> khong xoa
    func testGet410LoiKhacKhongXoa() {
        let n = NguonGia(xem: { self.loi(410, "link_het_han") })
        let (bo, kho) = moVoiPhien(n)
        XCTAssertEqual(bo.tt.cheDo, .that)
        XCTAssertNotNil(kho.phien)
    }

    // 3 — GET 410 het_han -> XOA (GET la nguon that)
    func testGet410HetHanXoa() {
        let n = NguonGia(xem: { self.loi(410, "het_han") })
        let (bo, kho) = moVoiPhien(n)
        XCTAssertEqual(bo.tt.cheDo, .trong)
        XCTAssertNil(kho.phien)
    }

    // 4 — GET "chuyen": null ro rang -> XOA
    func testGetChuyenNullXoa() {
        let n = NguonGia(xem: { self.hetChuyen() })
        let (bo, kho) = moVoiPhien(n)
        XCTAssertEqual(bo.tt.cheDo, .trong)
        XCTAssertNil(kho.phien)
    }

    // 5 (N4/B10) — GET 200 thieu khoa "chuyen" -> GIU phien, bao chu la
    func testTraLoiThieuKhoaChuyenKhongXoaPhien() {
        let n = NguonGia(xem: { KetQua(ma: 200, js: Js(["ok": true])) })
        let (bo, kho) = moVoiPhien(n)
        XCTAssertEqual(bo.tt.cheDo, .that)
        XCTAssertNotNil(kho.phien)
        XCTAssertTrue(bo.tt.thongBao?.contains("Unerwartete") == true)
    }

    // 6 (A2/B1) — Da giao don vua thu hoi (404 khong_thay) -> KHONG xoa chuyen
    func testDaGiaoDonVuaThuHoi404KhongXoaChuyen() {
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        let (bo, kho) = moVoiPhien(n)
        n.daGiaoF = { _ in self.loi(404, "khong_thay") }
        bo.daGiao(5)
        XCTAssertEqual(bo.tt.cheDo, .that)
        XCTAssertNotNil(bo.tt.chuyen)
        XCTAssertNotNil(kho.phien)
    }

    // 7 (A3) — them don khong duoc -> bao dung ly do, khong "Da them"
    func testThemBaoDungLyDo() {
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        let (bo, _) = moVoiPhien(n)
        n.themF = { self.ok([self.diem(5)], them: ["them": [], "bo_qua": [["so_hien_thi": "B2", "ly": "qua_nhieu_diem"]]]) }
        bo.nhanLink(linkHin())
        XCTAssertTrue(bo.tt.thongBao?.contains("#B2") == true)
        XCTAssertTrue(bo.tt.thongBao?.contains("Tour voll") == true)
        XCTAssertFalse(bo.tt.thongBao?.contains("Đã thêm") == true)
    }

    // 8 (B3) — mat mang (chuyen chua tai) -> Thoat phai hoi lai
    func testMatMangThoatPhaiHoi() {
        let n = NguonGia(xem: { KetQua(ma: 0, js: Js(nil)) })   // mat mang
        let (bo, _) = moVoiPhien(n)
        XCTAssertNil(bo.tt.chuyen)
        XCTAssertNotNil(bo.cauHoiThoat())      // chua tai duoc -> coi nhu con don
    }

    // 9 — Mo chuyen moi thanh cong -> ghi phien + token
    func testMoChuyenGhiPhien() {
        let kho = KhoGia()        // chua co phien
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        n.moChuyenF = { self.ok([self.diem(5)], them: ["token": self.tokenHopLe]) }
        let bo = BoChuyen(kho: kho, nenDoc: { $0() }, nenGhi: { $0() }, chinh: { $0() },
                          taoNguon: { _, _, _ in n })
        bo.khoiTao()
        bo.nhanLink(linkHin())
        XCTAssertEqual(bo.tt.cheDo, .that)
        XCTAssertEqual(kho.phien?.token, tokenHopLe)
        XCTAssertNotNil(bo.tt.chuyen)
    }

    // 10 — Mo chuyen QR het han -> bao QR, khong ghi phien
    func testMoChuyenQrHetHan() {
        let kho = KhoGia()
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        n.moChuyenF = { self.loi(410, "het_han") }
        let bo = BoChuyen(kho: kho, nenDoc: { $0() }, nenGhi: { $0() }, chinh: { $0() },
                          taoNguon: { _, _, _ in n })
        bo.khoiTao()
        bo.nhanLink(linkHin())
        XCTAssertEqual(bo.tt.cheDo, .trong)
        XCTAssertNil(kho.phien)
        XCTAssertTrue(bo.tt.thongBao?.contains("QR") == true)
    }

    // 11 (A4/B4) — lamMoi bo qua khi lan truoc chua xong
    func testLamMoiBoQuaKhiDangDoc() {
        let kho = KhoGia(); kho.phien = PhienLuu(goc: gocHin, token: tokenHopLe)
        var hangDoc: [() -> Void] = []
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        let bo = BoChuyen(kho: kho,
                          nenDoc: { hangDoc.append($0) },    // KHONG chay ngay -> giu GET treo
                          nenGhi: { $0() }, chinh: { $0() },
                          taoNguon: { _, _, _ in n })
        bo.khoiTao()                 // -> lamMoi() -> dangDoc=true, mot GET treo trong hangDoc
        XCTAssertEqual(hangDoc.count, 1)
        bo.lamMoi()                  // dang doc -> bo qua
        bo.lamMoi()
        XCTAssertEqual(hangDoc.count, 1, "khong duoc xep them GET khi lan truoc chua xong")
        hangDoc.removeFirst()()      // GET xong
        bo.lamMoi()                  // gio moi doc lai duoc
        XCTAssertEqual(hangDoc.count, 1)
    }

    // 12 (L-1) — Dang MO chuyen (chua co token) -> lamMoi KHONG duoc GET (tranh 404 xoa phien vua mo)
    func testMoChuyenChanLamMoiKhiChuaCoToken() {
        let kho = KhoGia()          // chua co phien
        var hangDoc: [() -> Void] = []
        var hangGhi: [() -> Void] = []
        let n = NguonGia(xem: { self.loi(404, "khong_thay") })   // neu GET chay -> 404 -> se xoa phien (phai KHONG xay ra)
        n.moChuyenF = { self.ok([self.diem(5)], them: ["token": self.tokenHopLe]) }
        let bo = BoChuyen(kho: kho,
                          nenDoc: { hangDoc.append($0) },
                          nenGhi: { hangGhi.append($0) },
                          chinh: { $0() },
                          taoNguon: { _, _, _ in n })
        // khoiTao chay tren hangGhi (deferred) -> chay cho xong phan khoi dong
        bo.khoiTao()
        while !hangGhi.isEmpty { hangGhi.removeFirst()() }   // khoi dong: khong co phien -> TRONG
        XCTAssertEqual(bo.tt.cheDo, .trong)

        bo.nhanLink(linkHin())       // -> moChuyen: dangMoChuyen = true, POST /gast dang cho trong hangGhi
        XCTAssertTrue(bo.dangMoChuyen)
        XCTAssertEqual(bo.tt.cheDo, .that)

        bo.lamMoi()                  // dang mo chuyen -> KHONG duoc xep GET
        bo.lamMoi()
        XCTAssertTrue(hangDoc.isEmpty, "khong duoc GET khi chua co token")
        XCTAssertEqual(bo.tt.cheDo, .that, "phien vua mo KHONG bi xoa")

        while !hangGhi.isEmpty { hangGhi.removeFirst()() }   // POST /gast tra token
        XCTAssertFalse(bo.dangMoChuyen)
        XCTAssertEqual(kho.phien?.token, tokenHopLe)
        XCTAssertNotNil(bo.tt.chuyen)
    }

    // 12b (soat v2) — bam DEMO lúc POST mo chuyen that dang bay: co dangMoChuyen KHONG ket -> man DEMO lam moi duoc
    func testDoiDemoLucDangMoChuyenKhongKetCo() {
        let kho = KhoGia()           // chua co phien
        var hangDoc: [() -> Void] = []
        var hangGhi: [() -> Void] = []
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        n.moChuyenF = { self.ok([self.diem(5)], them: ["token": self.tokenHopLe]) }
        let bo = BoChuyen(kho: kho,
                          nenDoc: { hangDoc.append($0) },
                          nenGhi: { hangGhi.append($0) },
                          chinh: { $0() },
                          taoNguon: { _, _, _ in n })        // nguon THAT = NguonGia; DEMO tu tao DuLieuGia ben trong
        bo.khoiTao(); while !hangGhi.isEmpty { hangGhi.removeFirst()() }   // khoi dong -> TRONG

        bo.nhanLink(linkHin())        // -> moChuyen: nguonDangMo = nguon that, POST dang cho trong hangGhi
        XCTAssertTrue(bo.dangMoChuyen)
        XCTAssertTrue(hangDoc.isEmpty)

        bo.batDemo()                  // doi sang DEMO ngay khi POST con bay
        XCTAssertFalse(bo.dangMoChuyen, "doi nguon -> co mo chuyen KHONG duoc ket")
        XCTAssertEqual(bo.tt.cheDo, .demo)
        XCTAssertEqual(hangDoc.count, 1, "lamMoi cua DEMO phai chay (khong bi chan)")

        // GET cua DEMO chay -> nap du lieu demo
        hangDoc.removeFirst()()
        XCTAssertNotNil(bo.tt.chuyen, "man DEMO tai duoc du lieu")
        XCTAssertEqual(bo.tt.cheDo, .demo)

        // POST that tra ve tren nguon CU -> khong resurrect co, khong dung toi DEMO
        while !hangGhi.isEmpty { hangGhi.removeFirst()() }
        XCTAssertFalse(bo.dangMoChuyen)
        XCTAssertEqual(bo.tt.cheDo, .demo)
    }

    // 13 (TB-1 lõi) — timer goi lamMoi lien tuc khi mang cham: khong don hang GET (dangDoc chan)
    func testLamMoiLienTucKhongDonHang() {
        let kho = KhoGia(); kho.phien = PhienLuu(goc: gocHin, token: tokenHopLe)
        var hangDoc: [() -> Void] = []
        let n = NguonGia(xem: { self.ok([self.diem(5)]) })
        let bo = BoChuyen(kho: kho, nenDoc: { hangDoc.append($0) }, nenGhi: { $0() }, chinh: { $0() },
                          taoNguon: { _, _, _ in n })
        bo.khoiTao()                 // -> lamMoi -> 1 GET treo
        for _ in 0..<5 { bo.lamMoi() }   // timer tick 5 lan khi GET cu chua xong
        XCTAssertEqual(hangDoc.count, 1, "nhieu tick -> van chi 1 GET cho")
    }
}
