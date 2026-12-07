# Soát A — vòng 1 (độc lập) — app iOS "AN Lái xe trên xe" 1.0.0
06/12/2026 · soat-loi-a · CHỈ ĐỌC (máy Windows không build Swift; đọc mã + đối chiếu bản Android + hợp đồng API). Trưởng dự án chép lại vì soát A không ghi file.

## Kết luận nhanh
- 15 lỗi + N1–N5 bản Android: iOS TRÁNH THẬT (có bằng chứng dòng ở mục cuối).
- KHÔNG lỗi Cao. 2 lỗi TRUNG BÌNH. 3 việc Thấp.

## LỖI TRUNG BÌNH
### TB-1 — Thiếu hẳn bộ tự làm mới 10 giây
- Android: `KhoChuyen.kt:13` LAM_MOI_MS=10_000; Runnable lặp mỗi 10 s theo onStart/onStop.
- iOS: không có Timer/scheduledTimer/DispatchSource/asyncAfter nào cho vòng làm mới. `lamMoi()` chỉ chạy lúc khởi tạo, sau mỗi lần ghi, khi app vào active, và nút "Tải lại" tay.
- Hỏng: lái xe mở chuyến và để yên màn → không tự cập nhật đơn mới/đơn bị thu hồi, GET định kỳ xác nhận chuyến hết cũng không chạy. Hợp đồng API ghi rõ "Xem chuyến (tự làm mới 10 s)". Cơ chế chống dồn (dangDoc, moc=soGhi) vẫn còn nhưng không có timer kích hoạt. → Phần bị bỏ khi port sang SwiftUI.

### TB-2 — Việc "Đã giao"/"Chạy" từ widget/Live Activity/Siri mất khi khởi động nguội (NGHI NGỜ, cần thử CarPlay)
- Nút widget/Live Activity + Siri chỉ đẩy việc vào hàng App Group (`ViecChoLam`), không tự gọi máy chủ (đúng — tránh chia token). Hàng này CHỈ rút trong `DieuKhien.khiActive()` (`ANLaiXeApp.swift:61-65`).
- `khiActive()` chỉ gọi từ `.onChange(of: pha){ if moi == .active }`. SwiftUI onChange KHÔNG chạy cho giá trị ban đầu. `khoiDong()` ở onAppear không rút hàng.
- Hỏng: app bị tắt hẳn (hay gặp trên CarPlay) → bấm "Đã giao" trên Live Activity (openAppWhenRun) → app khởi động nguội → onChange không bắn → không rút hàng → đơn không được đánh "Đã giao" tới lần nền→active kế tiếp. Máy chủ vẫn đúng trạng thái (không mất tiền/dữ liệu) nên không Cao, nhưng luồng cụt gây hiểu lầm.
- **Sửa:** rút hàng App Group ngay trong khởi động (onAppear/task), không chỉ onChange(active).

## VIỆC THẤP
- T-1: iOS không có API tắt học bàn phím kiểu Android; đã dùng asciiCapable + autocorrectionDisabled + never autocapitalize, đủ cho luồng dán/quét. Token đã dán còn trong pasteboard (cố hữu).
- T-2: `moURL(taoLai:false)` — iOS không giao lại onOpenURL từ App Switcher; chặn mở-lại dựa dấu SHA-256, đủ.
- T-3: `MayChuThat.tokenMoi` thuộc tính chết, vô hại.

## ĐÃ KIỂM SẠCH — 15 lỗi + N4/N5 tránh thật (tóm tắt, bằng chứng dòng trong tin soát A)
A1/A2/B1/B2 (chỉ GET 410/404/null xóa phiên); A3 (ketQuaThem); A4/B4 (dangDoc+soGhi, 2 hàng); A5/B14 (allowlist host + gộp tên miền, chống hoa/@/cổng/chấm cuối/punycode fail-closed); A6 (SHA-256); A7 (loiQr); A8 (BoTin tinId); B3 (coTheConDon mất mạng); B7 (nguon===moi); B9 (thiếu tiền→"xem phiếu"); B10 (thiếu id→nil); N4 (hong/hetChuyen/co); N5 (Keychain hàng nền, fail-safe).

## Bảo mật + API: sạch
MayChu chặn redirect, chỉ HTTPS, ephemeral không cookie, UA không PII, không log token, X-May-Cr chỉ /api/chuyen*. Keychain ThisDeviceOnly không iCloud/không access group chia sẻ. Widget/App Group/Live Activity không chứa token/SĐT/tên đầy đủ, chỉ địa chỉ+số đơn+tiền. API path/header/body/mã lỗi khớp hợp đồng.

## Nghi ngờ cần thử thiết bị
TB-2 (onChange scenePhase khi khởi động nguội từ nút widget); TB-1 (chốt thiếu timer là sót — theo hợp đồng + Android là thiếu).
