# Soát A — vòng 2 (độc lập) — kiểm 3 chỗ sửa app iOS
06/12/2026 · soat-loi-a · CHỈ ĐỌC (Windows không build Swift). Trưởng dự án chép lại.

| Chỗ sửa | Kết luận | Ghi chú |
|---|---|---|
| TB-1/M-1 Timer 10 s | ĐẠT | Đóng hẳn, không rò, không chồng GET |
| TB-2 rút hàng lúc khởi động | ĐẠT | Không làm "Đã giao" trùng |
| L-1 cờ `dangMoChuyen` | ĐẠT phần chính, CÒN 1 lỗi mới (kẹt cờ khi bật DEMO giữa lúc mở chuyến) | Thấp–Trung bình, nghi ngờ |

## TB-1 (Timer 10 s) — ĐẠT
- `ANLaiXeApp.swift:86-92`: `batHenGio()` guard `if henGio != nil { return }` → không 2 timer. `tatHenGio()` invalidate + nil.
- Bật ở khoiDong (73) + khiActive (80); tắt ở khiNen (84) → vào nền tắt, không gọi mạng khi không ai nhìn.
- `[weak self]` (88) → không vòng giữ bộ nhớ. Timer gọi `lamMoi()` có guard `dangDoc` → không dồn khi mạng chậm.

## TB-2 (rút hàng App Group khi khởi động) — ĐẠT
- `khoiDong()` gọi `napViecCho()` (70) trước `bo.khoiTao()`; phiên khôi phục xong → `khiTrangThai` → `xuLyViecCho` (153). Vá đúng lỗ onChange không bắn cho active ban đầu.
- Không trùng: `xuLyViecCho` (104-106) lấy ids rồi XÓA hàng TRƯỚC khi gọi `bo.daGiao`; `ViecChoLam.rutDaGiao` removeObject ngay. Chạy trên main → không đua.
- Nghi ngờ nhỏ (có sẵn trong thiết kế, không do chỗ sửa): nếu không khôi phục được phiên, việc chờ nằm trong bộ nhớ; mở CHUYẾN KHÁC thì id cũ bị daGiao/moBanDo trên chuyến mới — máy chủ trả 404 vô hại nhưng luồng lạ. Thấp, cần thử.

## L-1 (`dangMoChuyen`) — ĐẠT phần chính + 1 LỖI MỚI
Đúng: đặt true ở moChuyen (213), chặn GET trong lamMoi (104), reset false khi POST trả về (221), nhánh lỗi POST (221 chạy trước guard), và trong xoaPhien (239) → không kẹt khi POST lỗi/Thoát.

**LỖI MỚI (hồi quy):** `batDemo()` (250-256) đổi `nguon = DuLieuGia()` nhưng KHÔNG reset `dangMoChuyen`.
- Tình huống: đang POST mở chuyến thật (`dangMoChuyen=true`) → bấm "Bật DEMO" → `batDemo` gọi `lamMoi()` vướng guard (104) nên demo không nạp; khi POST thật trả về, `if nguon !== moi { return }` (220) thoát sớm, KHÔNG chạy 221 reset → cờ kẹt `true` → mọi `lamMoi()` (kể cả timer) return sớm → demo không bao giờ làm mới. Chỉ thoát khi mở lại chuyến thật mới.
- Mức: Thấp–Trung bình, nghi ngờ (cửa sổ hẹp, chỉ ở DEMO/thử, không mất tiền/dữ liệu).
- **Hướng sửa:** thêm `dangMoChuyen = false` trong `batDemo()`, hoặc reset cờ trước guard `nguon !== moi` ở 220.

## Tổng
TB-1/TB-2 đóng hẳn. L-1 vá đúng mục tiêu nhưng lọt 1 đường kẹt cờ qua batDemo. L-1 mới + 2 nghi ngờ cần thử iPhone/CarPlay để chốt.
