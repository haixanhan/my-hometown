# D6 · Phố Nhà Mình

Mẫu xanh giữ tên game thẳng hàng với các nút và dành khoảng trống cho hoa giấy. Mẫu đỏ mô phỏng biển tiệm, chỉ dùng để đối chiếu trong test.

![Menu mặc định](../screenshots/ui_d6/menu.png)
![Biển hiệu đỏ](../screenshots/ui_d6/sign.png)

Trong [Cài đặt](../screenshots/ui_d6/settings.png), bật **Cánh hoa bay** để thử ba cánh hoa trên nền. Tắt để dừng tween. Mặc định tắt, lưu lựa chọn trong settings.cfg. D7 cần so sánh thời gian khung hình bật/tắt trên máy mục tiêu.

[Tin nhắn](../screenshots/ui_d6/phone.png) dùng góc vuông phía người gửi. [Ba lựa chọn](../screenshots/ui_d6/choice.png) nằm ngoài khung điện thoại. Nội dung và nhánh trả lời giữ nguyên.

## Kiểm thử Godot 4.7.2

Chạy mỗi script với APPDATA và MYHOMETOWN_STORY_TEST_ROOT cùng trỏ đến một thư mục tạm trống riêng có tên bắt đầu bằng story-test-.

| Script trong tests | Chế độ | Kết quả |
|---|---|---|
| intro_smoke.gd | Cửa sổ | P10 smoke failures: 0 |
| festival_party_smoke.gd | Headless, fixed-fps 60 | F5 party smoke failures: 0 |
| memory_roll_smoke.gd | Cửa sổ và headless | Memory roll smoke failures: 0 |

Đã kiểm tra trả điều khiển sau tiệc, [ảnh nhóm](../screenshots/ui_d6/photo_12.png), [trang cuối](../screenshots/ui_d6/end.png), PNG hỏng và [bản lưu cũ](../screenshots/ui_d6/illustrated.png). Không cần sửa cảnh kết. Còn thử tay cầm thật và người chơi mới trong D7.
