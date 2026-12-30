# D7 · Nghiệm thu Phố Nhà Mình

**29/12/2026 · Cho phép thử nội bộ, chưa duyệt 1.0.** Luồng chính đã chạy hết bốn chương. Chưa có dữ liệu từ người mới và tay cầm thật. Các mục P1 còn mở trong [kế hoạch](../planning/UI_UX_MASTER_PLAN.md) vẫn phải được nghiệm thu.

## Bản thử Windows x64

Godot 4.7.2 stable, D3D12 Forward+, AMD Radeon(TM) Graphics. Nguồn là cây làm việc tại b874fe1 có thay đổi chưa commit. Dùng mã băm để nhận diện đúng bản thử.

| Tệp | SHA-256 |
|---|---|
| PhoNhaMinh.exe | `3D19EE4A764E8BB153BFA7F811F98E0DFB0139C9E0C8BC6B76B93D3ED09185BF` |
| PhoNhaMinh.pck | `89551BC3D3FCCEBE0C401574AAE23368CA315CDB9D78E881307263CEA6881BC0` |
| PhoNhaMinh-D7-Windows.zip | `5698BA73DDEA27B4EAFB46A32367CBAD0F3D05A34333B88421176D829D137CE7` |

Gói ZIP nội bộ nằm trong `build/d7-cdb95b4c96074b86847a14bb18c29930/`, ngoài Git. Đã kiểm tra CRC của hai tệp. Giải nén cả hai cùng thư mục. Preset Windows loại tài liệu, test, công cụ, thư mục build, tranh tham khảo và bản sao thế giới. PCK giảm từ 53.242.660 xuống 10.038.000 byte. Bản đầu gặp lỗi ghi cài đặt Editor. Lần xuất mới hoàn tất sạch.

## Kết quả theo luồng

Mỗi bài dùng hồ sơ trống riêng, ngoại trừ lượt mở lại để kiểm tra lưu. Chỉ tính đạt khi có dòng tổng kết. Các tên trong bảng tương ứng script ở thư mục tests.

| Luồng | Bằng chứng | Kết quả |
|---|---|---|
| HUD, kho, điều khiển | hud_smoke, life_rpg_smoke, reading_smoke hai lượt, theme_contrast | 0 lỗi từng lượt |
| Bản đồ và sổ | world_map_smoke, hud_smoke, story_walk tuyến main | 0 lỗi, quay lại được sau xem đích |
| Mua, giao, ăn | economy_smoke, softlock_smoke, pho_smoke, pho_dining_smoke, lifestyle_ui_smoke | 0 lỗi, gồm cả Dining và Pho |
| Mở đầu, kết thúc | intro_smoke, memory_roll_smoke, festival_party_smoke | 0 lỗi. Đã nhận dòng F5 party smoke failures: 0 |
| Lưu và Tiếp tục | release_end2end_smoke | 0 lỗi, kiểm tra mốc đầu |
| Dữ liệu trong PCK xuất bản | main_story_smoke với Godot --main-pack, script nằm ngoài gói | Main story smoke complete. Failures: 0 |
| EXE độc lập | windows_d7.py, hồ sơ mới và bản sao sau kết truyện | Windows D7 failures: 0 ở cả hai lượt |

[Tuyến tự động bằng đầu vào](D7_WALK.txt) kết thúc sau 589,558 giây, đi 47.078 px và trở về điều khiển tự do. Tuyến này chạy trên dự án với công cụ tìm đường, bỏ nhanh thoại. Không dùng thời gian đó để ước lượng thời lượng của người chơi. EXE chạy trực tiếp đã tạo bản lưu, đóng và mở lại. Lượt riêng với bản sao cuối truyện giữ nguyên 37 phản hồi, 185.000 đ, kho và nhiệm vụ. EXE chưa được chơi thủ công từ đầu đến cuối. Lượt thử dùng --script trực tiếp với EXE không có tổng kết nên bị loại.

## Cửa sổ Windows

Gửi sự kiện chuột Win32 vào đúng cửa sổ EXE. Sau mỗi lần đổi cỡ, mở Cài đặt, chụp vùng nội dung cửa sổ, kiểm tra biên, so sánh từng pixel ở độ phân giải gốc rồi bấm Quay lại. Mỗi cỡ có ảnh menu và cài đặt. Các ảnh HUD, sổ và chữ lớn bổ sung là ảnh viewport từ Godot.

| Cửa sổ | Hệ số nguyên | Viền mỗi bên | Ảnh |
|---|---:|---|---|
| 640×360 | 1 | 0 | [Menu](../screenshots/ui_d7/menu-640x360.png) · [Cài đặt](../screenshots/ui_d7/640x360.png) |
| 1280×720 | 2 | 0 | [Menu](../screenshots/ui_d7/menu-1280x720.png) · [Cài đặt](../screenshots/ui_d7/1280x720.png) |
| 1920×1080 | 3 | 0 | [Menu](../screenshots/ui_d7/menu-1920x1080.png) · [Cài đặt](../screenshots/ui_d7/1920x1080.png) |
| 2560×1440 | 4 | 0 | [Menu](../screenshots/ui_d7/menu-2560x1440.png) · [Cài đặt](../screenshots/ui_d7/2560x1440.png) |
| 1920×1200 | 3 | Trên dưới 60 px | [Menu](../screenshots/ui_d7/menu-1920x1200.png) · [Cài đặt](../screenshots/ui_d7/1920x1200.png) |
| 2560×1080 | 3 | Trái phải 320 px | [Menu](../screenshots/ui_d7/menu-2560x1080.png) · [Cài đặt](../screenshots/ui_d7/2560x1080.png) |

[Chơi mới](../screenshots/ui_d7/new.png) · [Tiếp tục](../screenshots/ui_d7/continue.png) · [Sau lễ hội](../screenshots/ui_d7/epilogue.png) · [HUD thu gọn](../screenshots/ui_d7/after-quiet.png) · [Đích từ sổ](../screenshots/ui_d7/after-destination-house.png) · [Chữ lớn](../screenshots/ui_d7/reading-large.png) · [Túi đầy](../screenshots/ui_d7/large-full.png) · [Thoát](../screenshots/ui_d7/after-return.png)

## Hiệu năng

[Phiên dài](D7_SOAK.txt) hoàn tất 33 vòng qua chín vùng, trời khô và mưa, hai nội thất, cả xem lại lễ hội. World soak failures: 0. Trong 17.861 khung có 6.678 khung vượt 33,33 ms (37,4%), đỉnh 227,19 ms. Phiên này có các bài chạy song song nên chỉ dùng để đánh giá độ ổn định chức năng. Các dòng sample lần lượt ghi thời điểm µs, khu vực, tổng khung, khung chậm, đỉnh µs, bộ nhớ tĩnh, số node, node mồ côi và tài nguyên.

Đo riêng bằng Godot có cửa sổ 640×360, giới hạn 60 FPS, 300 khung mỗi mẫu. Cùng cảnh trong nhà sau khi đóng túi. p95 dùng khung thứ 285 sau sắp xếp. Mẫu D1–D2 cũ lấy khung thứ 286 và báo 18,21 ms. Mức tăng vượt ngưỡng điều tra 10% dù đã ngừng các phiên khác.

| HUD | FPS | p95 (ms) | Lệnh vẽ tối đa |
|---|---:|---:|---:|
| VSync mặc định 1 | 19,09 | 155,20 | 49 |
| VSync mặc định 2 | 19,10 | 156,24 | 47 |
| VSync mặc định 3 | 19,10 | 155,99 | 47 |
| VSync tắt trong cùng phiên | 60,00 | 17,31 | 47 |

Thay đổi VSync trong bài đo cải thiện thời gian khung hình trên máy này. Chưa xác định vai trò của driver, trạng thái cửa sổ và màn hình. Giữ nguyên project.godot. Trước khi duyệt, đo lại bản độc lập trên màn hình đích khi cửa sổ có focus, so mặc định với --disable-vsync --max-fps 60 và kiểm tra xé hình.

Menu có ba lượt 300 khung cho mỗi trạng thái. Cả hai phiên đều báo Menu benchmark failures: 0 và tối đa 19 lệnh vẽ. Chưa thấy chi phí đáng kể của cánh hoa trong phép đo này.

| VSync | Cánh hoa | FPS | p95 từng lượt (ms) |
|---|---|---|---|
| Mặc định | Tắt | 19,08–19,10 | 157,19 / 156,58 / 156,93 |
| Mặc định | Bật | 19,10–19,13 | 156,30 / 156,13 / 156,26 |
| Tắt | Tắt | 60,00–60,01 | 17,16 / 17,27 / 17,23 |
| Tắt | Bật | 60,00 | 17,19 / 17,21 / 17,25 |

## Cách chạy lại

1. Xuất preset Windows Desktop vào thư mục trống. Chạy `rtk proxy python -B tests/windows_d7.py đường_dẫn_exe` trên Windows có Pillow. Thêm `--checkpoint đường_dẫn_save_thử` để thử riêng Tiếp tục. Script tự tạo hồ sơ mới và chỉ chụp vùng game.
2. Với mỗi bài HUD hoặc menu, đặt APPDATA và MYHOMETOWN_BLOCK_TEST_ROOT vào cùng thư mục trống mới có tên bắt đầu bằng block-test-. Chạy riêng từng lệnh `godot --path . --max-fps 60 --script tests/hud_smoke.gd -- --benchmark` và `godot --path . --max-fps 60 --script tests/ui_d7.gd`. Kỳ vọng Interface captures complete. Failures: 0 và Menu benchmark failures: 0. Lặp bài menu với --disable-vsync trước --script.
3. Dùng APPDATA và MYHOMETOWN_STORY_TEST_ROOT trỏ cùng thư mục trống mới dạng story-test- cho `godot --path . --max-fps 60 --resolution 640x360 --script tests/world_soak.gd`. Chờ hết vòng cuối. Không cần sửa scene trong Editor.

## Trước khi phát hành

- **P1 · Trải nghiệm đầu.** Lúc xuất phát, E trỏ đúng bảng việc làm (347, 326). Bảng chào ở (616, 440). Đây là nguy cơ nhầm mục tiêu. Dùng [phiếu quan sát](D7_PLAYTEST.md) để phân biệt bấm nhầm và chủ động nhận việc. Chưa có người tham gia, chưa thể tính tỷ lệ.
- **P1 · Thiết bị.** Nút tay cầm trong script là sự kiện mô phỏng. Cần thử thiết bị thật, đổi kiểu nhập giữa chừng, kiểm tra toàn bộ bảng và focus. Chưa nghiệm thu đầy đủ độ tương phản icon, các trạng thái ví và so sánh sổ A/B.
- **P2 · Bản cập nhật sau vòng thử.** Giữ cánh hoa tắt mặc định. Chỉ cân nhắc thay đổi sau đo trên thiết bị mục tiêu và phản hồi người chơi.
