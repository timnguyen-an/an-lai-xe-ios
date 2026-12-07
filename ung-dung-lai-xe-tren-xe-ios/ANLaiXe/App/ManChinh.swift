import SwiftUI
import UIKit

/// Man dien thoai: dan / quet link lai xe, danh sach don chuyen, nut Chay / Da giao (hoi lai) / Hoan tac /
/// Bat dau / Thoat / DEMO. Chu Duc + Viet. Man xe (CarPlay) dung Widget + Live Activity rieng.
struct ManChinh: View {
    @EnvironmentObject var dk: DieuKhien
    @State private var oLink = ""
    @State private var hienQuet = false
    @State private var chonDiem: Diem?

    private var t: BoChuyen.TrangThai { dk.bo.tt }

    var body: some View {
        NavigationStack {
            Group {
                switch t.cheDo {
                case .trong: manTrong
                default: manChuyen
                }
            }
            .navigationTitle("AN Lái xe")
            .navigationBarTitleDisplayMode(.inline)
        }
        .overlay(alignment: .bottom) { toastView }
        .sheet(isPresented: $hienQuet) {
            QuetQR { chuoi in hienQuet = false; dk.nhanLinkTrongApp(chuoi) }
        }
        .sheet(item: $chonDiem) { d in ChiTietDiem(diem: d).environmentObject(dk) }
        .alert("Đổi chuyến? · Neue Tour?", isPresented: .constant(dk.choHoiDoiQuan != nil)) {
            Button("Vẫn mở · Trotzdem", role: .destructive) { dk.dongYDoiQuan() }
            Button("Hủy · Abbrechen", role: .cancel) { dk.huyDoiQuan() }
        } message: {
            Text(dk.choHoiDoiQuan?.1 ?? "")
        }
        .alert("Thoát chuyến? · Abmelden?", isPresented: .constant(xacNhanThoat != nil)) {
            Button("Vẫn thoát · Trotzdem", role: .destructive) { xacNhanThoat = nil; dk.bo.thoat() }
            Button("Hủy · Abbrechen", role: .cancel) { xacNhanThoat = nil }
        } message: {
            Text(xacNhanThoat ?? "")
        }
    }

    // --- chua co chuyen
    private var manTrong: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("Chưa có chuyến\nKeine Tour")
                    .multilineTextAlignment(.center).font(.headline).padding(.top, 24)
                Text("Quét QR trên phiếu, hoặc dán link lái xe.\nQR am Bon scannen oder Link einfügen.")
                    .multilineTextAlignment(.center).foregroundStyle(.secondary).font(.subheadline)
                oNhapLink(nut: "Mở · Öffnen")
                Button { hienQuet = true } label: {
                    Label("Quét QR · QR scannen", systemImage: "qrcode.viewfinder")
                        .frame(maxWidth: .infinity)
                }.buttonStyle(.borderedProminent).controlSize(.large)
                Button("Chế độ DEMO · Demo") { dk.bo.batDemo() }
                    .font(.footnote).padding(.top, 8)
            }.padding()
        }
    }

    // --- dang co chuyen
    private var manChuyen: some View {
        VStack(spacing: 0) {
            if let ch = t.chuyen {
                HStack {
                    VStack(alignment: .leading) {
                        Text(ch.quanTen ?? "Chuyến · Tour").font(.headline)
                        Text("Đã giao \(ch.daXong.count)/\(ch.diem.count) · \(ch.conPhaiGiao.count) còn lại")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if t.dangTai { ProgressView() }
                }.padding(.horizontal).padding(.vertical, 8)
            } else if t.dangTai {
                ProgressView("Đang tải… · Lädt…").padding()
            }

            List {
                if let ch = t.chuyen {
                    Section {
                        ForEach(ch.conPhaiGiao + ch.daXong) { d in
                            Button { chonDiem = d } label: { dongDiem(d) }
                        }
                    }
                }
                Section {
                    oNhapLink(nut: "Thêm đơn · Hinzufügen")
                    Button { hienQuet = true } label: { Label("Quét QR thêm đơn", systemImage: "qrcode.viewfinder") }
                }
            }.listStyle(.insetGrouped)

            HStack {
                if let ch = t.chuyen, ch.trangThai == "gom", !ch.conPhaiGiao.isEmpty {
                    Button("Bắt đầu · Start") { dk.bo.batDau() }.buttonStyle(.borderedProminent)
                } else {
                    Button("Tải lại · Neu") { dk.bo.lamMoi() }
                }
                Spacer()
                Button("Thoát · Abmelden", role: .destructive) { thoat() }
            }.padding()
        }
    }

    private func dongDiem(_ d: Diem) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(d.bac). \(d.diaChi ?? "#\(d.soHienThi)")").font(.body).foregroundStyle(.primary)
            Text("#\(d.soHienThi) · \(Chu.trangThai(d))").font(.caption).foregroundStyle(.secondary)
            if d.conPhaiGiao, d.nguon == "don", d.tongCent != nil {
                Text(Chu.tien(d)).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func oNhapLink(nut: String) -> some View {
        HStack {
            TextField("https://…#t=…", text: $oLink)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled(true)
                .keyboardType(.asciiCapable)            // han che ban phim hoc token (khong co API tat han nhu Android)
                .submitLabel(.go)
                .onSubmit(moLink)
            Button(nut, action: moLink).disabled(oLink.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    private func moLink() {
        let s = oLink.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !s.isEmpty else { return }
        oLink = ""
        dk.nhanLinkTrongApp(s)
    }

    private func thoat() {
        if let hoi = dk.bo.cauHoiThoat() {
            dk.toast = nil
            // dung alert don gian
            xacNhanThoat = hoi
        } else {
            dk.bo.thoat()
        }
    }
    @State private var xacNhanThoat: String?

    @ViewBuilder private var toastView: some View {
        if let s = dk.toast {
            Text(s).font(.footnote).padding(10)
                .background(.ultraThickMaterial, in: RoundedRectangle(cornerRadius: 10))
                .padding(.bottom, 24)
                .transition(.opacity)
                .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 3) { if dk.toast == s { dk.toast = nil } } }
        }
    }
}

/// Chi tiet mot don: dia chi, khach, tien, ghi chu, nut Chay (Apple/Google Maps) / Da giao (hoi lai) / Hoan tac / Goi.
struct ChiTietDiem: View {
    let diem: Diem
    @EnvironmentObject var dk: DieuKhien
    @Environment(\.dismiss) var dong
    @State private var hoiGiao = false

    private var d: Diem { dk.bo.timDiem(diem.id) ?? diem }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(d.diaChi ?? "Không có địa chỉ · Keine Adresse").font(.headline)
                    Text("#\(d.soHienThi) · \(Chu.trangThai(d))").foregroundStyle(.secondary)
                }
                if let ten = d.khTen ?? d.khSdt {
                    Section("Khách · Kunde") { Text(ten) }
                }
                Section("Tiền · Betrag") { Text(Chu.tien(d)) }
                if let gc = d.ghiChuLaiXe ?? d.ghiChu {
                    Section("Ghi chú · Hinweis") { Text(gc) }
                }
                if !d.mon.isEmpty {
                    Section("Món · Speisen") {
                        ForEach(Array(d.mon.enumerated()), id: \.offset) { _, m in Text("\(m.sl)× \(m.ten)") }
                    }
                }
                if d.conPhaiGiao {
                    Section {
                        if let u = d.urlAppleMaps() { Link(destination: u) { Label("Chạy (Apple Maps) · Navi", systemImage: "map") } }
                        if let u = d.urlGoogleMaps(web: false) {
                            Button { apURL(u, web: d.urlGoogleMaps(web: true)) } label: { Label("Chạy (Google Maps)", systemImage: "arrow.triangle.turn.up.right.diamond") }
                        }
                        if let u = d.urlGoi() { Link(destination: u) { Label("Gọi khách · Anrufen", systemImage: "phone") } }
                        Button { hoiGiao = true } label: { Label("Đã giao · Zugestellt", systemImage: "checkmark.circle") }
                            .tint(.green)
                    }
                } else if d.duocHoanTac {
                    Section { Button("Hoàn tác · Rückgängig") { dk.bo.hoanTac(d.id); dong() } }
                }
            }
            .navigationTitle("#\(d.soHienThi)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Đóng · Zu") { dong() } } }
            .alert("Đã giao #\(d.soHienThi)? · Zugestellt?", isPresented: $hoiGiao) {
                Button("Đúng, đã giao · Ja") { dk.bo.daGiao(d.id) { ok in if ok { dong() } } }
                Button("Hủy · Abbrechen", role: .cancel) {}
            } message: { Text(Chu.tien(d)) }
        }
    }

    /// Thu mo Google Maps app; khong cai thi mo web.
    private func apURL(_ app: URL, web: URL?) {
        UIApplication.shared.open(app, options: [:]) { ok in
            if !ok, let w = web { UIApplication.shared.open(w) }
        }
    }
}
