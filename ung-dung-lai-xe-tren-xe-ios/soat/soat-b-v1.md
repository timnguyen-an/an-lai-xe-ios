# Soát B — vòng 1 (độc lập) — bản iOS "AN Lái xe trên xe" 1.0.0
06/12/2026 · soat-loi-b · CHỈ ĐỌC (máy Windows không build Swift; soát bằng đọc mã + đối chiếu bản Android + báo cáo soát v3 + HOP-DONG-API-LAI-XE.md). Trưởng dự án chép lại vì soát B không ghi file.

## KẾT LUẬN: 15/15 lỗi Android ĐÃ TRÁNH ĐÚNG. Bảo mật + API khớp hợp đồng. KHÔNG lỗi Cao. 1 lỗi TRUNG BÌNH (thiếu làm mới định kỳ) + vài điểm Thấp/nghi ngờ.

## Hai câu hỏi trọng tâm
1. **Nút bấm làm mất chuyến khi token hết hạn giữa chừng? KHÔNG.** Mọi việc ghi qua `ghi()`→`apGhi()` (`BoChuyen.swift:135-162`), apGhi không bao giờ `xoaPhien`. xoaPhien chỉ 4 chỗ: GET 410 het_han/404 khong_thay chế độ .that (`:125-128`); GET "chuyen":null (`:120-121`); đổi quán có đồng ý (`:200`); thoat().
2. **GET đè kết quả ghi? KHÔNG.** `moc = soGhi` (`:103`), soGhi++ mỗi lần ghi; cờ `dangDoc` chặn GET chồng; hai hàng nền tách (nenDoc/nenGhi); biến chung chỉ đụng trong khối main. Mất mạng (ma 0) không phải 410/404 → giữ phiên, `coTheConDon()` coi chuyen==nil là "có thể còn đơn".

## 15 lỗi + N4: tất cả ĐÓNG (xem bảng chi tiết trong tin nhắn soát B).
- #11/B5 (màn xe 6 đơn): KHÔNG áp dụng — iOS dùng Widget/Live Activity "đơn tiếp theo" + Siri + danh sách đầy đủ ở màn iPhone, không phân trang Car App Library.

## Bảo mật: ĐẠT
- MayChu: URLSession ephemeral, hủy mọi redirect, chỉ HTTPS, không cookie/Origin/CSRF, không log token. Header đúng đường Gast.
- KhoAnToan: Keychain AfterFirstUnlockThisDeviceOnly, không iCloud, không access group → widget KHÔNG đọc được token.
- Token KHÔNG rò ra widget/Live Activity/App Group/clipboard/log. App Group chỉ chứa địa chỉ/số đơn/tiền/toạ độ + "da_giao:<id>".
- Widget interactive (iOS 17) chỉ ghi App Group + mở app; app chính mới gọi máy chủ. Siri App Intent chạy trong tiến trình app, đúng host đã lưu.

## Lỗi / điểm cần sửa (không có Cao)
- **M-1 — TRUNG BÌNH: thiếu LÀM MỚI ĐỊNH KỲ 10 s.** Bản iOS không có Timer nào (chỉ asyncAfter ẩn toast). `lamMoi()` chỉ chạy khi: khởi tạo, app .active, sau mỗi lần ghi, bấm "Tải lại". Hệ quả: đang giao mà quán thu hồi/thêm đơn thì màn + Live Activity KHÔNG tự cập nhật tới khi lái xe bấm nút → có thể chạy tới đơn đã thu hồi. Android bỏ trong ≤10 s. **Sửa:** thêm Timer 10 s khi foreground gọi `bo.lamMoi()` (đã có dangDoc/soGhi chống chồng/đè sẵn).
- **L-1 — THẤP/nghi ngờ: đua `token` lúc mở chuyến** (`BoChuyen.swift:206-229`). Sau `nguon=moi` nhưng trước khi POST /gast trả token, nếu bấm "Tải lại" hoặc app .active → GET với token==nil → máy chủ trả 404 → xoaPhien → mất phiên vừa mở. Xác suất thấp, tự khắc phục bằng quét lại. **Sửa:** chặn GET khi đang moChuyen cho tới khi có token.
- **L-2 — THẤP (thông tin):** `MayChuThat.tokenMoi` mã chết, vô hại (máy chủ không xoay token).
- **L-3 — THẤP:** `LocLink.nenMo(taoLai:false)` — iOS không giao lại URL cũ từ Recents, còn dấu băm SHA-256 chặn. Không phải lỗi.
- **L-4 — THẤP:** `QuetVC.stopRunning()` trên luồng chính, có thể khựng nhẹ, không sai logic.
- iOS KHÔNG có API chặn chụp màn + tắt học chữ bàn phím như Android (giới hạn nền tảng, đã ghi README).

## Đã kiểm, KHÔNG thấy lỗi
Khớp API + mã lỗi; ép mở optional đều có guard; async/await không tranh chấp ngoài L-1; không vòng giữ bộ nhớ (weak self); UI cập nhật trên main; Js parse an toàn; cấu hình build (project.yml/XcodeGen, Info.plist, entitlements App Group) đủ.

## Đề nghị
Sửa M-1 (làm mới 10 s) trước khi lên xe thật; L-1 chặn GET khi đang mở chuyến. Còn lại tùy chọn. Phải build trên Mac đám mây để chạy test + thử CarPlay Simulator/iPhone.
