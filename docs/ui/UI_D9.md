# Phase 9 · Phố Nhà Mình RC2

**30/12/2026 · Dùng thử nội bộ.** Còn khựng khi tải. Chưa nghiệm thu với người mới và tay cầm vật lý.

## Thời gian tải

Godot 4.7.2 stable, D3D12 Forward+, AMD Radeon(TM) Graphics, 640×360. [Số liệu gốc](D9_TIMINGS.txt) gồm ba lượt mỗi PCK chạy xen kẽ trên cùng máy. Mỗi lượt dùng hồ sơ mới, bấm Chơi mới sau ít nhất một giây ở menu, bỏ qua phim để đo riêng tải cảnh, lưu rồi quay lại menu và Tiếp tục. Các số dưới là trung vị, làm tròn tới mili giây. Khoảng chờ tính từ khi bấm đến khi mở khóa điều khiển. Khung dài nhất là khoảng cách lớn nhất giữa hai tín hiệu process_frame, kể cả 0,65 giây đầu sau mở khóa.

| Phép đo (ms) | RC1 | RC2 |
|---|---:|---:|
| Khung dài nhất khi mở menu lần đầu | 80 | 142 |
| Khung dài nhất khi Chơi mới | 3.088 | 403 |
| Chơi mới tới khi điều khiển được | 3.271 | 2.796 |
| Khung dài nhất khi Tiếp tục | 657 | 576 |
| Tiếp tục tới khi điều khiển được | 840 | 776 |

Khung dài nhất lúc Chơi mới giảm 87%, thời gian chờ giảm khoảng 15%. Một phần công việc chuyển sang menu. Khung dài nhất ở menu tăng khoảng 62 ms. Trong ba lượt RC2, thao tác Chơi mới xảy ra sau 1,07–1,12 giây ở menu, so với 1,01 giây ở RC1. Tiếp tục được đo trong cùng tiến trình, có tài nguyên đã nạp. Các số này không đại diện cho mọi máy.

## Thay đổi trong game

- `scripts/main_menu.gd` chuẩn bị theo nhóm và nhường khung sau khi đã dùng 6 ms. Một lần đọc riêng vẫn có thể lâu hơn. Tạm dừng khi mở bảng hoặc xem phim. Hiện tiến độ nếu phải đợi. Tạo cảnh trước khi cho phép thay thế bản lưu. Cách tải đa luồng thử nghiệm bị loại vì phát sinh cảnh báo đối tượng tồn dư.
- `scripts/neighborhood_gameplay.gd` chia bước dựng khu phố ở Chơi mới. Khi Tiếp tục hoặc vào thẳng cảnh, giữ thứ tự khôi phục cũ. Chỉ mở điều khiển và lưu sau bước vật lý.
- `scripts/life_rpg.gd` hoãn tạo ba node hoạt cảnh đường phố đến khi khởi tạo thành công. Bài từ chối bản lưu không hợp lệ đã hết cảnh báo ba node tồn dư.

## Độ ổn định

| Phiên | Vòng | Khung trên 33,33 ms | Đỉnh | Lỗi chức năng |
|---|---:|---:|---:|---:|
| Bản phát triển đầu D9, trên 15 phút | 33 | 1.104 / 53.818 (2,05%) | 231,53 ms | 0 |
| PCK RC2, chế độ 5 vòng | 5 | 188 / 9.122 (2,06%) | 287,37 ms | 0 |

Hai phiên chạy qua chín vùng, mưa, nhà, cửa hàng, tiệc và xem lại lễ hội. Có lúc chạy song song với kiểm thử khác. Sử dụng để phát hiện lỗi chức năng, không coi đây là đo FPS độc lập. Bản cuối chưa chạy lại đủ 15 phút. Các dòng sample trong nhật ký có định dạng như [D7](UI_D7.md).

Các bài phase1, save_v3, save_migration, release_end2end, intro, main_story và quest_slice trên dự án đều có dòng tổng kết 0 lỗi. Bài menu Thoát sớm không ghi bản lưu. Khi ép thoát bằng --quit-after 300 ở headless, Godot báo hai tài nguyên nhạc còn được dùng. Nút Thoát bình thường không tái hiện cảnh báo này.

## EXE Windows

Bản độc lập đã qua sáu kích thước cửa sổ của D7, Chơi mới, Tiếp tục và bản lưu cuối truyện D7 có 37 phản hồi cùng 185.000 đ. Ba lượt chính ghi nhận 59–60 FPS trong 15 giây cuối khi đứng yên. Lúc chuyển cảnh có mẫu xuống 23 FPS. Một lượt riêng theo dõi ví thất lạc có mẫu 56 FPS.

Một lần so sánh toàn bộ nhiệm vụ sau 20 giây chơi báo khác biệt. Không có ảnh chụp dữ liệu trước khi mở lại ở lần đó nên chưa thể xác định chắc nguyên nhân. Bài Windows hiện lưu bản đối chiếu trước khi Tiếp tục và kiểm tra riêng lịch Q06. Đã tái hiện thay đổi hợp lệ từ phút 459 qua 460 tới 479, ví xuất hiện tới phút 600 và mốc kế tiếp là 691. Thử cố ý đổi tiền, hành trang hoặc tiến trình đều bị phát hiện. Giữ nguyên định dạng save.

## Chạy lại

1. Giải nén EXE và PCK cùng thư mục. Dùng tài khoản Windows thử nghiệm vì game dùng chung thư mục MyHomeTown. F5 trong Godot chạy dự án, không phải chỉnh scene.
2. Mỗi bài Godot đặt APPDATA và MYHOMETOWN_STORY_TEST_ROOT cùng trỏ vào thư mục trống mới có tên bắt đầu bằng story-test-. Chạy `rtk proxy godot --resolution 640x360 --path . --script tests/startup_d9.gd -- --trace-startup`. Kết quả mong đợi là `Startup D9 failures: 0`. Thay --trace-startup bằng --early-quit để kiểm tra thoát từ menu.
3. Chạy `rtk proxy godot --resolution 640x360 --path . --script tests/world_soak.gd` đến khi thấy `World soak failures: 0`. Thêm `-- --five-cycles` cho lượt ngắn. Để đo gói đã xuất, thay --path bằng --main-pack kèm đường dẫn PCK. Dùng bản tạm của script bên ngoài gói, thay các tham chiếu res://tests/ bằng đường dẫn tuyệt đối tới script kiểm thử vì preset loại thư mục tests.
4. Kiểm tra EXE bằng `rtk proxy python -B tests/windows_d7.py đường_dẫn_exe --observe`. Bài này dùng hồ sơ tạm riêng. Dòng tổng kết tên cũ là `Windows D7 failures: 0`.

## Mã bản thử

Thư mục cục bộ `build/d9-f54c5ded3ef843018c06ac5e65048c27/` nằm ngoài Git. Đã kiểm tra CRC hai tệp trong ZIP.

| Tệp | SHA-256 |
|---|---|
| PhoNhaMinh-RC2-Windows.zip | `222ac43e43cd99466ecd3e20525306963cfb327bb1bae2502b0ec9f04b00de3a` |
| PhoNhaMinh.exe | `3d19ee4a764e8bb153bfa7f811f98e0dfb0139c9e0c8bc6b76b93d3ed09185bf` |
| PhoNhaMinh.pck | `03d4acb93afe49061b067aa0fec3b7cecfd8223afa93bee7f59c63fe39ca7eb9` |
