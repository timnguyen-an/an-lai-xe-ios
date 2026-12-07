import SwiftUI
import WidgetKit
import UIKit
import Combine

/// @main — app lai xe tren xe (iPhone + CarPlay qua Widget / Live Activity / Siri).
@main
struct ANLaiXeApp: App {
    @StateObject private var dieuKhien = DieuKhien()
    @Environment(\.scenePhase) private var pha

    var body: some Scene {
        WindowGroup {
            ManChinh()
                .environmentObject(dieuKhien)
                .onAppear { dieuKhien.khoiDong() }
                .onOpenURL { dieuKhien.moURL($0) }
                .onChange(of: pha) { moi in
                    // (TB-1) onChange KHONG ban cho gia tri active ban dau -> khoiDong() lo viec active luc mo nguoi.
                    switch moi {
                    case .active: dieuKhien.khiActive()
                    case .background, .inactive: dieuKhien.khiNen()
                    @unknown default: break
                    }
                }
        }
    }
}

/// Lop dieu phoi: giu BoChuyen, noi hai hang nen (doc / ghi) + luong chinh, cap nhat anh chup + Live Activity,
/// xu ly URL mo tu ngoai (A6: chi mot lan), rut hang viec widget day vao.
/// Moi ham cong khai duoc goi tu SwiftUI (luong chinh); BoChuyen.chinh = DispatchQueue.main nen moi `dat` o main.
final class DieuKhien: ObservableObject {
    let bo: BoChuyen

    private let kho = KhoAnToan()
    private let hangDoc = DispatchQueue(label: "an.laixe.doc")   // mot luong doc (GET)
    private let hangGhi = DispatchQueue(label: "an.laixe.ghi")   // mot luong ghi (viec + Keychain)
    private var daKhoiDong = false
    private var hienChuyen = false
    private var huy = Set<AnyCancellable>()

    /// (TB-1) Bo lam moi dinh ky 10 giay khi app o foreground (khop hop dong "Xem chuyen (tu lam moi 10 s)").
    private var henGio: Timer?
    static let chuKyLamMoi: TimeInterval = 10

    /// (TB-2) Viec tu widget / Live Activity / Siri day vao, cho den khi co nguon (chuyen da khoi phuc) moi lam.
    private var choDaGiao: [Int64] = []
    private var choChay: Int64?

    @Published var toast: String?

    init() {
        let hangDoc = self.hangDoc
        let hangGhi = self.hangGhi
        bo = BoChuyen(
            kho: kho,
            nenDoc: { work in hangDoc.async(execute: work) },
            nenGhi: { work in hangGhi.async(execute: work) },
            chinh: { work in DispatchQueue.main.async(execute: work) }
        )
        bo.theoDoi { [weak self] t in self?.khiTrangThai(t) }
        // BoChuyen la ObservableObject rieng -> chuyen tiep thay doi de SwiftUI (dang nghe DieuKhien) tu ve lai.
        bo.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }.store(in: &huy)
    }

    func khoiDong() {
        guard !daKhoiDong else { return }
        daKhoiDong = true
        napViecCho()            // (TB-2) rut hang NGAY luc mo nguoi (onChange khong ban cho active ban dau)
        bo.khoiTao()            // khoiTao -> khoi phuc phien -> khiTrangThai se xu ly viec cho khi co nguon
        batHenGio()             // (TB-1) app mo tức la foreground
    }

    /// Mo lai app / active lai: rut viec widget / Siri day vao, lam moi, bat lai lam moi dinh ky.
    func khiActive() {
        napViecCho()
        xuLyViecCho(bo.tt)
        batHenGio()
        bo.lamMoi()
    }

    /// Vao nen: dung lam moi dinh ky (khong goi mang khi khong ai nhin).
    func khiNen() { tatHenGio() }

    private func batHenGio() {
        if henGio != nil { return }
        let t = Timer(timeInterval: Self.chuKyLamMoi, repeats: true) { [weak self] _ in self?.bo.lamMoi() }
        RunLoop.main.add(t, forMode: .common)      // chay ca khi cuon danh sach
        henGio = t
    }
    private func tatHenGio() { henGio?.invalidate(); henGio = nil }

    /// Rut hang App Group vao bo nho (chua lam ngay neu chuyen chua khoi phuc).
    private func napViecCho() {
        choDaGiao.append(contentsOf: ViecChoLam.rutDaGiao())
        if let id = ViecChoLam.rutChay() { choChay = id }
    }

    /// (TB-2) Lam cac viec dang cho khi da co nguon (chuyen da khoi phuc / mo). Phai xoa khoi hang TRUOC khi goi
    /// (vi daGiao se day trang thai moi -> khiTrangThai goi lai xuLyViecCho; khong duoc lam trung).
    private func xuLyViecCho(_ t: BoChuyen.TrangThai) {
        guard t.cheDo != .trong else { return }      // chua co nguon -> doi
        if !choDaGiao.isEmpty {
            let ids = choDaGiao; choDaGiao = []
            for id in ids { bo.daGiao(id) }
        }
        if let id = choChay, t.chuyen != nil {        // "Chay" can diem -> cho toi khi tai duoc chuyen
            choChay = nil
            moBanDo(id)
        }
    }

    /// Mo Apple Maps dan duong cho diem [id] (id -1 = don dang giao dau tien).
    func moBanDo(_ id: Int64) {
        let d = id == -1 ? bo.tt.chuyen?.dangGiao : bo.timDiem(id)
        if let u = d?.urlAppleMaps() { UIApplication.shared.open(u) }
    }

    func moURL(_ url: URL) {
        guard let link = DocLink.doc(url.absoluteString) else {
            toast = "Link không đúng · Link ungültig"; return
        }
        var daDung = LocLink.daDungLuu()
        guard LocLink.nenMo(taoLai: false, link: link, daDung: daDung) else { return }   // (A6) khong mo lai link cu
        daDung = LocLink.them(daDung, link)
        LocLink.ghiDaDung(daDung)
        bo.nhanLink(link)
    }

    /// UI goi khi quet / dan link trong app (khong qua loc "mot lan" — lai xe chu dong).
    func nhanLinkTrongApp(_ chuoi: String) {
        guard let link = DocLink.doc(chuoi) else { toast = "Link không đúng · Link ungültig"; return }
        if let hoi = bo.nhanLink(link) { // can hoi doi quan
            choHoiDoiQuan = (link, hoi)
        }
    }

    @Published var choHoiDoiQuan: (LinkLaiXe, String)?

    func dongYDoiQuan() {
        if let (link, _) = choHoiDoiQuan { choHoiDoiQuan = nil; bo.nhanLink(link, dongYDoiQuan: true) }
    }
    func huyDoiQuan() { choHoiDoiQuan = nil }

    // --- phan ung trang thai: toast + anh chup + Live Activity
    private func khiTrangThai(_ t: BoChuyen.TrangThai) {
        if BoTin.chung.nenHien("dt", t), let s = t.thongBao { toast = s }
        let don = DonTiepTheo.tu(t)
        KhoChung.ghi(don)
        WidgetCenter.shared.reloadAllTimelines()
        capNhatLiveActivity(t, don)
        xuLyViecCho(t)          // (TB-2) chuyen vua khoi phuc / mo -> lam viec cho (vd "Da giao" tu Live Activity luc khoi dong nguoi)
    }

    private func capNhatLiveActivity(_ t: BoChuyen.TrangThai, _ don: DonTiepTheo) {
        if #available(iOS 16.1, *) {
            if t.cheDo == .trong {
                if hienChuyen { LiveActivityDieuKhien.ket(); hienChuyen = false }
            } else if t.chuyen != nil {
                if hienChuyen { LiveActivityDieuKhien.capNhat(t, don) }
                else { LiveActivityDieuKhien.batDau(t, don); hienChuyen = true }
            }
        }
    }
}
