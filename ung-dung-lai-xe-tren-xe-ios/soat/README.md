# Soát bản iOS "AN Lái xe trên xe"

Nơi để **Soát lỗi A** và **Soát lỗi B** viết báo cáo soát độc lập bản iOS (giống quy trình bản Android ở
`../../ung-dung-lai-xe-tren-xe/soat/`).

Trọng tâm soát (vì máy Windows CHƯA build/thử được — chỉ đọc mã):
1. `BoChuyen.swift` — 15 luật soát A+B có giữ đúng không (chỉ GET xoá phiên; ghi không xoá; cờ `dangDoc`;
   hai hàng nền; `soGhi` chống đè; `coTheConDon` khi mất mạng; B7 kiểm `nguon !== moi`).
2. `MayChu.swift` — không redirect, chỉ HTTPS, không cookie, không log token.
3. `LinkLaiXe.swift` — danh sách CHO PHẾP đúng như Android, chặn host máy thử, gộp 2 tên miền một quán.
4. `KhoAnToan.swift` — Keychain ThisDeviceOnly, không ghi token ra log/clipboard/URL.
5. Widget / Live Activity / Siri — nút không tự gọi máy chủ (đẩy việc cho app), token không sang extension.
6. So khuôn JSON với hợp đồng `../../ung-dung-lai-xe-tren-xe/HOP-DONG-API-LAI-XE.md`.

Sau khi build được trên Mac: chạy unit test, rồi thử CarPlay Simulator cho widget/Live Activity/Siri.
