# Soát B — vòng 2 (độc lập) — kiểm 3 chỗ sửa app iOS
06/12/2026 · soat-loi-b · CHỈ ĐỌC (Windows không build Swift). Trưởng dự án chép lại.

| Chỗ sửa | Kết luận | Ghi chú |
|---|---|---|
| TB-1/M-1 Timer 10 s foreground | ĐẠT | Tắt đúng khi vào nền, không giữ bộ nhớ |
| TB-2 rút hàng App Group khi khởi động nguội | ĐẠT | Rút trước khi gọi daGiao, không trùng |
| L-1 cờ `dangMoChuyen` chặn GET | ĐẠT (chế độ thật) + 1 lỗi THẤP mới (chế độ demo) |

## TB-1 — ĐẠT
`ANLaiXeApp.swift:86-92`. Timer 10 s repeats, RunLoop.main .common. Tắt ở khiNen (.inactive + .background), bật lại ở khiActive. `[weak self]` không rò. `if henGio != nil { return }` → không 2 timer. lamMoi có guard dangMoChuyen/dangDoc → không chồng GET.

## TB-2 — ĐẠT
`ANLaiXeApp.swift:67-73,94-112`. khoiDong gọi napViecCho ngay (không chờ onChange active). xuLyViecCho: `let ids = choDaGiao; choDaGiao = []` TRƯỚC vòng gọi daGiao → không trùng; rutDaGiao removeObject ngay khỏi App Group. choChay chờ thêm chuyen != nil. Chỉ đụng luồng chính → không đua. Edge: không có phiên thì việc chờ nằm lại bộ nhớ, tự mất khi thoát (hợp lý).

## L-1 — ĐẠT chế độ thật + 1 LỖI THẤP MỚI (demo)
`BoChuyen.swift:43,104,213,221,239`. Đường chính đạt: token=nil thì lamMoi return sớm → không GET thiếu X-Chuyen → không 404 xóa phiên. Reset đủ ở: POST thành công (221), POST lỗi/mạng rớt (ok=false vẫn chạy block chinh, nguon===moi → 221), Thoát/đổi quán (239). Không nhánh thật nào kẹt.

**LỖI THẤP MỚI (cả A và B vòng 2 cùng thấy):** `batDemo()` (250-256) đặt `nguon = DuLieuGia()` nhưng KHÔNG reset `dangMoChuyen`. Nếu bấm DEMO lúc POST mở chuyến đang bay → khi POST về, `if nguon !== moi { return }` (220) thoát sớm bỏ qua reset (221) → cờ kẹt true → mọi lamMoi (kể cả timer) return → màn DEMO rỗng. Tự khỏi khi thoat()→xoaPhien (239). Mức THẤP (chỉ demo, cửa sổ hẹp, không mất tiền/dữ liệu).
**Hướng sửa:** thêm `dangMoChuyen = false` trong `batDemo()`, hoặc reset cờ cả khi `nguon !== moi` ở 220.

## Tổng
3 chỗ đóng hẳn cho luồng thật. Còn 1 lỗi THẤP (demo + cờ kẹt) nên sửa trước khi lên xe thật.
