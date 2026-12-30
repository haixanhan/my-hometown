# D5 · Đọc và điều khiển

Chạy F5 trong Godot 4.7.2. Mở **Cài đặt** từ màn hình chính hoặc nhấn Esc / Start khi đi dạo. Đổi **Cỡ chữ đọc** và **Tốc độ hội thoại** để xem câu mẫu. Không cần sửa scene trong Editor.

| Menu chính | Trong game |
|---|---|
| ![Cài đặt](../screenshots/ui_d5/reading-menu.png) | ![Cài đặt trong game](../screenshots/ui_d5/reading-settings.png) |

## Khả năng đọc

| Phần giao diện | Chuẩn | Lớn |
|---|---:|---:|
| Hội thoại | 14 px | 18 px |
| [Phụ đề mở đầu](../screenshots/ui_d5/yard.png) | 16 px | 18 px |
| Mô tả trong [J](../screenshots/ui_d5/reading-book-J.png), [K](../screenshots/ui_d5/reading-book-K.png), [L](../screenshots/ui_d5/reading-book-L.png) | 12 px | 15 px |
| Nút hành động dùng chung trong sổ | 12 px | 14 px |

Cỡ chữ đọc giữ nguyên tỷ lệ HUD, bản đồ và túi đồ. Tốc độ Chậm, Chuẩn và Nhanh tương ứng 24, 45 và 80 ký tự/giây ở cấu hình mặc định. Hiện ngay bỏ hiệu ứng gõ từng chữ. Phụ đề phim giữ thời gian theo cảnh. Tùy chọn lưu trong nhóm `ui` của `user://settings.cfg` qua AudioManager, khóa `large_text` và `reading_speed`. Thiếu khóa thì dùng Chuẩn. Không thay đổi save v3.

| Hội thoại chuẩn | Chữ lớn và phân trang |
|---|---|
| ![Chuẩn](../screenshots/ui_d5/reading-standard.png) | ![Lớn](../screenshots/ui_d5/reading-large.png) |

- Hội thoại tối đa năm dòng mỗi trang. Khi chữ đang chạy, E/A hiện hết trang rồi đợi lần nhấn kế. Bài thử dùng đoạn tiếng Việt lặp để kiểm tra không rơi ký tự.
- Khi [mô tả dài](../screenshots/ui_d5/reading-pages.png), chọn Đọc tiếp bằng phím hướng rồi Enter/A. Trang cuối có Về đầu. Danh sách hành động vẫn cuộn độc lập.
- [Thẻ hành lý](../screenshots/ui_d5/suggestion.png) hỗ trợ D-pad trái/phải để chọn sáu tên gợi ý và quay lại tên đã nhập. A xác nhận khi nút Cất thẻ được chọn. Tên tùy ý cần bàn phím.
- [Túi tại nhà](../screenshots/ui_d5/reading-split.png) dùng T/X trên chồng từ hai món, chọn ô đích rồi Enter/A để tách. Esc/B hủy chọn trước khi đóng túi. Chuột phải vẫn kéo tách như cũ.

## Kiểm tra tự động

Mở PowerShell riêng ở gốc dự án với Godot 4.7.2 trên PATH. Lệnh thứ hai dùng lại hồ sơ của lệnh đầu để kiểm tra sau khởi động.

```powershell
$d = Join-Path $env:TEMP ('block-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_BLOCK_TEST_ROOT = $d
rtk proxy godot --max-fps 60 --path . --script tests/reading_smoke.gd
rtk proxy godot --headless --path . --script tests/reading_smoke.gd -- resume
```

| Kiểm tra đã chạy | Output |
|---|---|
| reading_smoke, mở lại và hud_smoke trên hồ sơ riêng | `Interface captures complete. Failures: 0` |
| intro_smoke ở cỡ Lớn | `P10 smoke failures: 0` |
| main_story_smoke qua bốn chương | `Main story smoke complete. Failures: 0` |

Đã kiểm tra bàn phím và nút tay cầm mô phỏng. Bài đọc chọn giá trị qua tín hiệu OptionButton, kiểm tra D-pad chuyển focus, dùng đoạn văn thử và kiểm tra số món sau khi tách. Bài HUD kiểm tra chuyển qua các sổ, bản đồ và Tiếp tục. Chưa nghiệm thu một lượt liên tục bằng tay cầm thật qua cửa hàng và mọi bảng. Các tùy chọn giảm chuyển động, tương phản cao và đổi phím chưa triển khai.
