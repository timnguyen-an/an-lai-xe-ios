# AN Lái xe trên xe — iPhone (CarPlay, nội bộ, KHÔNG lên App Store)

Bản **sinh đôi iOS** của app Android `ung-dung-lai-xe-tren-xe`. Swift + SwiftUI + WidgetKit + ActivityKit + App Intents.
Lên CarPlay qua **Widget + Live Activity** (không cần quyền CarPlay của Apple) và **Siri** — theo `docs/137` mục 2–3.

> **CHƯA THỬ.** Máy làm việc là Windows, **không build/chạy/thử Swift được ở đây**. Em chỉ viết mã nguồn + cấu hình.
> Mọi thứ chỉ chắc khi build thật trên **Mac đám mây (GitHub Actions)** và chạy trên iPhone + CarPlay Simulator.

Hợp đồng API Gast: giống hệt bản Android — xem `../ung-dung-lai-xe-tren-xe/HOP-DONG-API-LAI-XE.md`.
Không gọi máy thật khi chưa có chuyến thật; có **chế độ DEMO** để thử giao diện không cần mạng.

## Cấu trúc tệp

```
project.yml                         cấu hình Xcode (XcodeGen sinh .xcodeproj — không giữ pbxproj trong Git)
.github/workflows/build.yml         build trên Mac đám mây, ra .ipa KHÔNG ký để AltStore ký sau
ANLaiXe/Chung/                      lớp dùng chung (app + widget + test):
  Js.swift                          đọc JSON an toàn (giống org.json; thiếu khoá -> nil)
  CauHinh.swift                     phiên bản, App Group, BẢNG HOST CHO PHÉP (QUAN_HOST)
  LinkLaiXe.swift                   đọc link/QR (#t=&g=&a=), chỉ nhận đúng host trong bảng, nhóm theo quán
  MoHinh.swift                      Diem / Chuyen / KetQua / DocJson / Chu (chữ Đức + Việt, mã lỗi)
  MayChu.swift                      gọi API Gast (URLSession: KHÔNG redirect, chỉ HTTPS, KHÔNG cookie, KHÔNG log)
  DuLieuGia.swift                   chế độ DEMO cùng khuôn JSON máy chủ
  KhoAnToan.swift                   cất token trong Keychain (ThisDeviceOnly: không iCloud, không sang máy khác)
  BoChuyen.swift                    LÕI xử lý chuyến (thuần, unit test được) — giữ nguyên 15 luật soát A+B
  LocLink.swift                     link ngoài chỉ mở MỘT lần (soat A6)
  DonTiepTheo.swift / KhoChung      ảnh chụp "đơn tiếp theo" chia cho widget (App Group)
  ChuyenActivity.swift              thuộc tính Live Activity (dùng chung app + widget)
  TacVu.swift                       đọc/ghi ngoài màn (Siri / app rút việc) — ghi KHÔNG xoá phiên khi lỗi
  ViecChoLam.swift                  hàng việc nút widget đẩy cho app làm
ANLaiXe/App/                        app iPhone (SwiftUI): ANLaiXeApp, ManChinh, ChiTietDiem, QuetQR,
                                    LiveActivityDieuKhien, AppIntentsSiri
ANLaiXe/Widget/                     LaiXeWidget (widget màn hình + Live Activity + nút CarPlay), DaGiaoWidgetIntent
Tests/ANLaiXeTests/                 XCTest: DocLink, DocJson, BoChuyen (15 luật), DuLieuGia, LocLink
soat/                               chỗ để soát A + B viết báo cáo soát bản iOS
```

## Lỗi của bản Android đã CHỦ ĐỘNG tránh ngay từ đầu (soat A + B)

| # | Lỗi Android | Bản iOS làm gì |
|---|---|---|
| 1 (A1/B2) | Quét QR cũ hết hạn → 410 → xoá luôn chuyến đang chạy | `BoChuyen.apGhi` **không bao giờ** xoá phiên; chỉ `apXem` (GET) xoá, và chỉ khi `410 het_han`/`404 khong_thay` |
| 2 (A2/B1) | Đã giao/Hoàn tác/Bắt đầu đơn vừa thu hồi → 404 → xoá chuyến | mọi nút đi qua `ghi()`→`apGhi`: lỗi chỉ báo chữ + `lamMoi()` |
| 3 (A3) | "Đã thêm đơn" cả khi máy chủ không thêm | `Chu.ketQuaThem` đọc `them`/`bo_qua`, báo đúng lý do từng đơn |
| 4 (A4/B4) | Làm mới 10 s dồn hàng, nút kẹt | cờ `dangDoc` bỏ qua GET chồng; ghi đi **hàng riêng** (`nenGhi`) không xếp sau GET; `soGhi` chống kết quả cũ đè mới |
| 5 (A5) | Tiền tố cấm lọt host thử | **DANH SÁCH CHO PHÉP** `QUAN_HOST`; thu./thuf./hub-thu./may-chu*/test./courier. đều bị loại |
| 6 (A6) | Intent cũ mở lại chuyến khi khởi động lại | `LocLink.nenMo` (dấu SHA-256 token + cờ khôi phục) chỉ mở một lần |
| 7 (A7) | Mở QR hết hạn báo nhầm "Chuyến đã kết thúc" | `Chu.loiQr` → "QR đã hết hạn / không đúng" |
| 8 (A8) | Toast cũ hiện lại khi xoay màn | `BoTin` theo kênh + `tinId` tăng dần |
| 9 (A9/B12) | Bàn phím học token | ô nhập `autocorrectionDisabled` + `.asciiCapable` (iOS không có API tắt học chữ như Android — xem "Giới hạn" dưới) |
| 10 (B3) | Mất mạng → Thoát/đổi quán xoá chuyến không hỏi | `coTheConDon()` coi `chuyen==nil` khi THẬT là "có thể còn đơn" → hỏi lại |
| 11 (N4/B10) | 200 thiếu khoá `chuyen` / thiếu `id` → xoá phiên / văng | `DocJson.khoiChuyen` phân 3 (Co/HetChuyen/Hong); thiếu `id` → `chuyen=nil`, không văng |
| 12 (B9) | Thiếu `phai_thu_cent` → báo "đã trả" | `Chu.tien` thiếu & chưa trả → "Tiền xem trên phiếu" (an toàn tiền mặt) |
| 13 (B14) | Cùng quán khác tên miền → coi "quán khác" | so **mã quán** (an/anf), không so tên miền |
| — (B7) | Thoát lúc đang mở chuyến → phiên "ma" | `moChuyen` kiểm `nguon !== moi` trước khi ghi phiên |

Mạng: `URLSession` **không theo redirect** (delegate huỷ redirect), **chỉ HTTPS**, **không cookie** (ephemeral), không ghi log token.
Token/dấu máy cất trong **Keychain ThisDeviceOnly** (không sao lưu iCloud, không sang máy khác — thay cho allowBackup=false).

## Chỗ BẮT BUỘC Mac / CHƯA THỬ được trên Windows

- **Toàn bộ build + chạy** chỉ làm được trên macOS + Xcode. Em không chạy được unit test ở đây.
- **Nút trên widget / Live Activity có mở được bản đồ trên màn xe không** — phải thử CarPlay Simulator (docs/137 đã ghi CHƯA CHẮC). Dự phòng là Siri.
- **Live Activity tự lên CarPlay Dashboard** — phải thử trên xe / Simulator.
- **Quét QR**: cần camera thật (Simulator không có camera) — thử trên iPhone thật.
- **Giới hạn Apple ID miễn phí** (CHƯA CHẮC, phải thử khi ký bằng AltStore):
  - App chỉ chạy **7 ngày** rồi phải ký/cài lại; tối đa **3 app** một Apple ID.
  - **App Group / Keychain dùng chung** giữa app và widget có thể **không bật được** với Apple ID miễn phí. AltStore/SideStore có thể tự đăng ký App Group khi ký — cần thử. Nếu không có App Group: **Live Activity vẫn chạy** (app đẩy thẳng qua ActivityKit), chỉ **widget màn hình chính** không đọc được dữ liệu mới.
  - Một số capability (Push cho Live Activity từ xa) không có — app chỉ cập nhật Live Activity khi đang chạy.
- Chưa có icon app (dùng mặc định). Đội đồ hoạ làm icon sau.

## Cách build trên Mac đám mây + cài bằng AltStore

1. Đưa thư mục này lên một kho Git của anh (tài khoản GitHub của anh).
2. Vào **Actions** trên GitHub → chạy workflow **"Build (macOS, không ký)"** (bấm *Run workflow*).
   - Nó chạy unit test, rồi build ra **`ANLaiXe-unsigned.ipa`** (chưa ký) và để ở mục *Artifacts*.
3. Tải `ANLaiXe-unsigned.ipa` về PC.
4. Mở **AltStore/SideStore** trên PC (đã cài AltServer), đăng nhập **Apple ID miễn phí** của anh, kéo file `.ipa` vào để **ký và cài** sang iPhone.
5. Trên iPhone: *Cài đặt → Cài đặt chung → VPN & Quản lý thiết bị* → tin tưởng chứng chỉ Apple ID của anh.
6. Mở app, bật **DEMO** để xem thử, hoặc quét QR phiếu thật để mở chuyến.
7. Cắm iPhone vào xe (CarPlay) để thử widget / Live Activity / Siri.

## Việc anh phải tự làm (em không làm thay)

- **Tài khoản GitHub** của anh (miễn phí) để chạy Actions build trên Mac đám mây.
- **Apple ID miễn phí** (không cần trả 99 USD/năm nếu chỉ dùng nội bộ qua AltStore, nhưng app hết hạn 7 ngày phải ký lại).
  Muốn khỏi phải ký lại 7 ngày/lần + lên TestFlight thì cần **Apple Developer 99 USD/năm** (anh tự đăng ký, tự trả).
- **AltStore + AltServer** trên PC (hoặc SideStore) để ký và cài.
- Ngồi trong xe cắm iPhone thử CarPlay lần đầu.

## Sửa theo soát A + B vòng 1 (06/12/2026)

| Lỗi | Sửa ở đâu | Test |
|---|---|---|
| TB-1/M-1 — thiếu tự làm mới 10 s | `ANLaiXeApp.swift` `batHenGio/tatHenGio` (Timer 10 s khi foreground, tắt khi vào nền) — dùng lại cờ `dangDoc`+`soGhi` chống chồng/đè | `BoChuyenTests.testLamMoiLienTucKhongDonHang` |
| TB-2 — việc widget/Live Activity/Siri mất khi khởi động nguội | `ANLaiXeApp.swift` rút hàng ngay trong `khoiDong()` (`napViecCho`), và `xuLyViecCho` chạy khi `khiTrangThai` có nguồn (không chỉ onChange active) | `ViecChoLamTests` (cơ chế hàng) |
| L-1 — đua token lúc mở chuyến | `BoChuyen.swift` cờ `dangMoChuyen` chặn GET `lamMoi()` tới khi POST /gast trả token | `BoChuyenTests.testMoChuyenChanLamMoiKhiChuaCoToken` |

### Vòng 2 (06/12/2026)
- Kẹt cờ mở chuyến: đổi `dangMoChuyen` (bool) thành `nguonDangMo` (tham chiếu nguồn) trong `BoChuyen.swift` — chặn GET đúng CHÍNH nguồn đang mở; đổi sang DEMO / quán khác lúc POST còn bay không bị chặn nhầm, và cờ không thể kẹt. Test `BoChuyenTests.testDoiDemoLucDangMoChuyenKhongKetCo`.

CHƯA THỬ: timer 10 s, rút hàng lúc khởi động nguội, và nút Live Activity khi app tắt hẳn — phải thử trên iPhone / CarPlay Simulator (Windows không build Swift).

Báo cáo soát để trong `soat/`.
