# Kho build app iOS "AN Lái xe trên xe"

Kho **riêng, gọn** chỉ chứa app iPhone lái xe + workflow build trên Mac đám mây.
KHÔNG chứa mã/sao lưu/máy chủ của công ty. Dựng để build iOS bằng GitHub Actions
(máy Windows không build iOS được).

## Cấu trúc
```
.github/workflows/build.yml          build trên Mac đám mây GitHub (macOS-14), ra .ipa KHÔNG ký
ung-dung-lai-xe-tren-xe-ios/         mã nguồn app (Swift + SwiftUI + Widget + Tests)
```

## Cách build (anh làm, từng bước)
1. Tạo **kho GitHub RIÊNG TƯ (Private)** trên tài khoản của anh, ví dụ tên `an-lai-xe-ios`.
   (Private để mã không công khai. Actions macOS tốn phút gấp 10, nhưng build này rất ngắn.)
2. Đẩy kho này lên (chạy ở thư mục `C:\an-ios-build`):
   ```
   git remote add origin https://github.com/<tai-khoan-anh>/an-lai-xe-ios.git
   git branch -M main
   git push -u origin main
   ```
   (GitHub sẽ hỏi đăng nhập — anh tự đăng nhập, em không giữ mật khẩu.)
3. Trên GitHub → tab **Actions** → chạy workflow **"Build (macOS, khong ky)"** (nút *Run workflow*).
   Nó chạy unit test rồi build ra **`ANLaiXe-unsigned.ipa`** ở mục *Artifacts*.
4. Tải `ANLaiXe-unsigned.ipa` về PC.
5. Cài **AltStore + AltServer** trên PC, đăng nhập **Apple ID miễn phí** của anh, kéo file `.ipa` vào → ký + cài sang iPhone.
6. iPhone: *Cài đặt → Chung → VPN & Quản lý thiết bị* → tin tưởng chứng chỉ Apple ID của anh.
7. Mở app → bật DEMO xem thử, hoặc quét QR phiếu thật. Cắm vào xe thử CarPlay (widget / Live Activity / Siri).

## Lưu ý
- Apple ID miễn phí: app chạy **7 ngày** rồi phải ký/cài lại; tối đa 3 app/Apple ID. Muốn khỏi ký lại + lên TestFlight thì cần **Apple Developer 99 USD/năm** (anh tự đăng ký, tự trả).
- Khi mã iOS trong `C:\du-an-web\ung-dung-lai-xe-tren-xe-ios\` đổi, đồng bộ lại sang kho này rồi push.
- Chi tiết + giới hạn: xem `ung-dung-lai-xe-tren-xe-ios/README.md`.
