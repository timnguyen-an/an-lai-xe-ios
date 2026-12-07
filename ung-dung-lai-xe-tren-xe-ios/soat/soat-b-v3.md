# Soát B — vòng 3 — kiểm chỗ sửa L-1 kẹt cờ DEMO (`nguonDangMo`) app iOS
06/12/2026 · soat-loi-b · CHỈ ĐỌC (Windows không build Swift). Trưởng dự án chép lại.
File: `ANLaiXe/Chung/BoChuyen.swift`.

| Mục kiểm | Kết luận | Ghi chú |
|---|---|---|
| 1. Kẹt cờ DEMO đóng hẳn | ĐẠT | `batDemo` đặt `nguonDangMo = nil` (258); chốt chặn thứ 2 ở 226 |
| 2. L-1 gốc vẫn chặn đúng | ĐẠT | 108 `nguonDangMo === n` chặn GET trên chính nguồn đang mở |
| 3. Không đẻ lỗi mới | ĐẠT | mọi nhánh dọn; === hợp lệ; không rò; không đua |
| Lỗi mới / hồi quy | KHÔNG thấy | — |

## 1. Kẹt cờ DEMO — ĐẠT
batDemo (256-262): nguon=DuLieuGia(), nguonDangMo=nil (258), rồi lamMoi(). lamMoi (108): nil === DuLieuGia → false → không return → demo nạp được. POST thật về (222): 226 === moi (nil) bỏ qua; 227 nguon !== moi → return, không đè DEMO. Khớp test `testDoiDemoLucDangMoChuyenKhongKetCo`.

## 2. L-1 gốc — ĐẠT
moChuyen (217) nguonDangMo=moi. POST bay: lamMoi (107-108) nguonDangMo === n (moi) true → return trước GET → không GET thiếu X-Chuyen → không 404 → không xoaPhien. Test cũ `testMoChuyenChanLamMoiKhiChuaCoToken` vẫn đúng.

## 3. Không đẻ lỗi mới — ĐẠT
Dọn nguonDangMo mọi nhánh: POST ok (226 === moi); token rỗng/sai (226 dọn trước nhánh xóa); POST lỗi/mạng rớt (226 dọn, vào guard tok nil); Thoát/xoaPhien (245 nil); đổi quán (xoaPhien nil → moChuyen mới đặt moi2, POST CŨ về 226 moi2 === moi-cũ false → KHÔNG dọn nhầm cờ nguồn mới — đúng lý do dùng tham chiếu thay bool); batDemo (258 nil).
=== hợp lệ (NguonDuLieu : AnyObject, các lớp final). Không rò (chỉ giữ tạm, luôn gán nil/nguồn mới). Không đua (mọi đọc/gán trên luồng chính).

## Tổng
Chỗ sửa L-1 (bool → tham chiếu nguonDangMo) ĐẠT cả 3 mục. Lỗi THẤP vòng 2 đã vá đúng, không lỗi mới. Vẫn là soát tĩnh trên Windows — nên chạy `swift test` trên macOS để chốt lần cuối trước khi lên xe thật.
