# Phase 8 · Phố Nhà Mình RC1

**30/12/2026 · Windows x64, thử nội bộ.** Chưa duyệt 1.0. Bản thử sử dụng Godot 4.7.2 stable, D3D12 Forward+, AMD Radeon(TM) Graphics.

## Thay đổi

- Windows giới hạn 60 FPS, mặc định tắt VSync. Bật trong [Cài đặt](../screenshots/ui_d8/640x360.png) khi thấy xé hình. Tùy chọn lưu trong settings.cfg, không đổi định dạng save. Các nền tảng khác giữ mặc định cũ.
- [Bảng việc làm](../screenshots/ui_d8/after-welcome.png) ưu tiên hướng dẫn khi chưa đọc bảng chào. A mở [vị trí bảng chào](../screenshots/ui_d8/after-notice.png), B quay lại đúng dòng. Không trừ năng lượng, nhận việc hay thay mốc cá nhân trong lúc xem. Người chơi vẫn có thể chọn việc hoặc đến gặp hàng xóm.
- [Ví](../screenshots/ui_d8/after-hud.png) hiện lúc vào game và khi số dư thay đổi hoặc giao dịch trừ tiền thất bại do thiếu tiền. [Ví tự ẩn](../screenshots/ui_d8/after-quiet.png) sau 5 giây. Cửa hàng và túi có số dư riêng.

## Kiểm thử

Đo từng lượt 300 khung ở 640×360 với cấu hình dự án. Bài HUD trong nhà giảm p95 từ 155–156 ms ở D7 xuống dưới 18 ms. Không ép tốc độ bằng dòng lệnh.

| Cảnh | FPS | p95 từng lần (ms) | Lệnh vẽ tối đa |
|---|---|---|---:|
| Trong nhà | 60,00–60,02 | 17,79 / 17,84 / 17,82 | 46 |
| Menu tĩnh | 60,00–60,01 | 17,84 / 17,74 / 17,81 | 19 |
| Menu có cánh hoa | 60,00–60,01 | 18,02 / 17,81 / 17,93 | 19 |

Mỗi bài dùng hồ sơ tạm. HUD, menu, cài đặt hai lần mở, bản đồ, sinh hoạt, khách ghé thăm, sự cố, kinh tế, chống kẹt tiến trình, mở đầu, lưu và hành trình bốn chương đều có dòng tổng kết 0 lỗi. Chạy xuyên chương bằng main_story_smoke trên dự án. EXE kiểm tra riêng sáu cỡ cửa sổ từ 640×360 đến 2560×1440, tạo hồ sơ, mở lại và [đọc bản lưu cuối D7](../screenshots/ui_d8/epilogue.png) với đủ 37 phản hồi và 185.000 đ. Không ghi đè bản gốc.

EXE với --print-fps, mỗi mẫu một giây, đứng yên sau khi tải. Trong 15 giây cuối, Chơi mới và Tiếp tục đầu truyện cùng đạt 60 FPS, hồ sơ cuối D7 đạt 59–60 FPS. Lúc chuyển cảnh vẫn có mẫu xuống 2 FPS ở Chơi mới, 30 FPS khi Tiếp tục đầu truyện và 14 FPS khi mở hồ sơ cuối. Cần đo riêng thời gian tải và shader trước 1.0. Driver có cảnh báo chuyển RGB8 thành RGBA8. Lượt đo đầu chờ nhật ký khi game chưa đóng bị hết giờ, đã sửa công cụ để đọc sau khi thoát rồi chạy lại thành công.

## Kiểm tra lại

Giải nén hai tệp vào cùng thư mục. Dùng hồ sơ Windows thử riêng vì bản game dùng chung đường dẫn MyHomeTown. Khi mở từ Editor, nhấn F5. Không phải chỉnh scene. Trong Cài đặt, từ thanh Nhạc nhấn lên, trái để tới VSync. Bắt đầu trò chơi, bỏ qua mở đầu, nhấn E rồi chọn xem bản đồ. Quay lại hai lần và kiểm tra di chuyển.

Chạy các script như [hướng dẫn D7](UI_D7.md#cách-chạy-lại), bỏ --max-fps để kiểm tra giới hạn trong dự án. Với EXE dùng `rtk proxy python -B tests/windows_d7.py đường_dẫn_exe --observe`. Nhật ký mong đợi có `Outdoor world ready.`, `Interface captures complete. Failures: 0`, `Menu benchmark failures: 0` và `Windows D7 failures: 0`. Tên D7 là tên bài thử được dùng lại.

## Điều kiện còn mở

Godot báo 0 tay cầm kết nối. Phải thử thiết bị thật, đổi thiết bị giữa bảng, kiểm tra xé hình và đo trên máy đích. Chưa có kết quả [5 người mới và A/B sổ](D7_PLAYTEST.md). Cần nghiệm thu các mục P1 còn mở, gồm độ tương phản biểu tượng và điều hướng toàn bộ bảng. Chưa chạy lại phiên dài 33 vòng trên RC1.

## Gói thử

ZIP nội bộ ở `build/d8-ed6b75336774406f99977d244cd90723/PhoNhaMinh-RC1-Windows.zip`, đã kiểm tra CRC. Không đưa build vào Git.

| Tệp | SHA-256 |
|---|---|
| ZIP | `b51a03a9157ed125d17f8e467df27b41dcf31d1f313a227dc2d8df523d54775f` |
| EXE | `3D19EE4A764E8BB153BFA7F811F98E0DFB0139C9E0C8BC6B76B93D3ED09185BF` |
| PCK | `F311DCB07C69D1600BBD4201CDCA6A7057586E79CE2766037F115209718E11D2` |
