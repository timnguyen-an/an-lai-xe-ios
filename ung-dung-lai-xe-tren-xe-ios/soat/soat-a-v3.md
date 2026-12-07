# Soát A — vòng 3 — kiểm chỗ sửa cuối (`nguonDangMo`) app iOS
06/12/2026 · soat-loi-a · CHỈ ĐỌC (Windows không build Swift). Trưởng dự án chép lại.
File: `ANLaiXe/Chung/BoChuyen.swift`.

| Mục kiểm | Kết luận |
|---|---|
| 1. Kẹt cờ DEMO (bấm DEMO lúc POST đang bay) | ĐẠT — đóng hẳn |
| 2. L-1 gốc (đua token → GET thiếu X-Chuyen → 404 mất phiên) | ĐẠT — vẫn chặn đúng |
| 3. Không đẻ lỗi mới (===, dọn mọi nhánh, không rò, không đua) | ĐẠT |
**TỔNG: ĐẠT. Chốt chỗ sửa cuối. Không còn lỗi.**

## 1) Kẹt cờ DEMO — ĐẠT (dòng 256-262, 217, 222-227)
- `batDemo()` (258): `nguon = DuLieuGia(); goc = nil; nguonDangMo = nil` → cờ dọn ngay.
- (261) `lamMoi()`: n = DuLieuGia, nguonDangMo = nil → `nguonDangMo === n` (108) false → không chặn → demo nạp được.
- POST thật về (222): (226) `if nguonDangMo === moi` lúc này nil → bỏ qua; (227) `nguon !== moi` (DuLieuGia ≠ moi) → return, không ghi phiên, không đè demo.
- Hai lớp đóng: batDemo tự reset + reset ở 226 nằm TRƯỚC guard 227.

## 2) L-1 gốc — ĐẠT (dòng 214-217, 106-108, 222-226)
- moChuyen: nguon = moi (216), nguonDangMo = moi (217).
- POST bay: mọi lamMoi: n = moi → `nguonDangMo === n` (108) true → không GET → không thiếu X-Chuyen → không 404 → không xoaPhien.
- Đóng cửa sổ tại 226 khi POST về (=== moi → nil), sau đó token/GET chạy. Không hở.

## 3) Không đẻ lỗi mới — ĐẠT
- `===` hợp lệ: NguonDuLieu `: AnyObject` (MayChu.swift:5); MayChuThat/DuLieuGia final class; mỗi instance định danh riêng.
- Dọn nguonDangMo mọi nhánh: POST ok/lỗi/không token đều qua 226; đổi quán/Thoát → xoaPhien (245); DEMO → batDemo (258).
- Giữ nguồn mới đúng: nếu POST A còn bay mà đã mở chuyến B (nguonDangMo=srcB), POST A về (226) `=== srcA` false → không xóa cờ của B; (227) return. Marker B giữ nguyên — đúng mục tiêu đổi bool→tham chiếu.
- Không rò: closure 222 luôn chạy, không đường thoát bỏ qua 226; cờ sót với instance mới không khớp nên không chặn nhầm.
- Không tranh chấp: đọc/ghi nguonDangMo/nguon/dangDoc/soGhi đều trên hàng chinh (main); việc mạng ở nenDoc/nenGhi dùng biến cục bộ, áp kết quả lại trong chinh.

## Nghi ngờ / cần thử
Không mục mới. Vẫn nên thử iPhone/CarPlay một lượt mở-chuyến + bấm DEMO giữa chừng để xác nhận trên máy thật; theo mã thì đã kín.
