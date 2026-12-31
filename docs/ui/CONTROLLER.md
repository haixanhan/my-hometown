# Điều khiển bằng tay cầm

Khi đang đi trong phố, nhấn **↓ trên cụm phím hướng** để tạm dừng và xem sơ đồ. Có thể mở cùng màn hình từ **Cài đặt → Điều khiển** ở menu chính hoặc trong lúc chơi. Nhấn thử để xem nút sáng lên. Dùng **LB/RB** hoặc **L1/R1** để chuyển trang. Nhấn **B/○** để quay lại.

![Sơ đồ Xbox](../screenshots/controller/xbox.png)
![Sơ đồ PlayStation](../screenshots/controller/playstation.png)

## Nút mặc định

| Thao tác | Xbox | PlayStation |
|---|---|---|
| Đi bộ | Cần trái | Cần trái |
| Chạy khi di chuyển | Giữ RT | Giữ R2 |
| Tương tác, xác nhận, tiếp lời | A | ✕ |
| Hủy, quay lại | B | ○ |
| Chọn vật phẩm, bỏ qua ô trống | ← / → | ← / → |
| Dùng món đang chọn | X | □ |
| Mở tủ đồ trong nhà | Y | △ |
| Nhiệm vụ, sổ khám phá | LB, RB | L1, R1 |
| Sổ sinh hoạt | Nhấn cần phải | Nhấn cần phải |
| Bản đồ | View | Create |
| Bật hoặc ẩn bản đồ nhỏ | ↑ | ↑ |
| Xem hướng dẫn nhanh | ↓ | ↓ |
| Tạm dừng và cài đặt | Menu | Options |

Trong cửa sổ và danh sách, cụm phím hướng di chuyển vùng chọn. Trên đường phố, dùng cần trái để đi. Gợi ý đổi theo thiết bị vừa thao tác.

## Dùng đồ

- Khi đổi ô, tên món và tác dụng xuất hiện trong hai giây. Nếu đang ở ô trống, lần nhấn dùng đầu tiên chỉ chọn món có sẵn. [Xem thanh vật phẩm](../screenshots/controller/items.png).
- Trong tủ đồ, nhấn **A/✕** chọn chồng đồ, chọn ô đích rồi xác nhận lần nữa. Dùng **X/□** để tách đôi. **B/○** hủy lựa chọn trước khi đóng tủ.
- Khi có cần câu, tới mép nước và dùng cần bằng **X/□**. Nhấn **A/✕** khi phao chìm, sau đó làm theo hướng dẫn trên màn hình. **B/○** hủy lượt.

## Tùy chỉnh

Trang [Đổi nút](../screenshots/controller/bindings.png) cho phép chọn một trong bảy thao tác, xác nhận rồi nhấn nút mới. Nếu trùng, hai thao tác đổi chỗ. Chỉ chạy nhanh được gán vào cò. Khi chuyển từ cò sang nút đã dùng, thao tác cũ trên nút đó chuyển sang một nút còn trống. Xác nhận, hủy, tạm dừng, phím hướng và các nút riêng bên trong cửa sổ giữ nguyên.

Trang [Tùy chỉnh](../screenshots/controller/options.png) có biểu tượng tự động, Xbox hoặc PlayStation, độ rung, độ nhạy và vùng chết. Nếu nhân vật tự đi khi thả cần, tăng vùng chết từng nấc. Chọn **Thử rung** để kiểm tra hai nhịp trên thiết bị hỗ trợ. Đặt độ rung về 0% để tắt. Xác nhận hai lần để khôi phục mặc định. Cấu hình lưu riêng tại `user://controller.cfg`, dùng chung cho các lượt chơi.

## Kiểm thử trên Godot 4.7.2

Mỗi lần chạy dùng thư mục tạm mới có tiền tố tương ứng. Đặt cả `APPDATA` và biến môi trường trong bảng trỏ đến thư mục đó. Chạy bằng `godot --path . --fixed-fps 60 --script tests/<tên bài thử>.gd`. Riêng bài đi cốt truyện đặt thêm `MYHOMETOWN_ROUTE=main`.

| Bài thử | Tiền tố | Biến môi trường | Kết quả mong đợi |
|---|---|---|---|
| controller_smoke | block-test- | MYHOMETOWN_BLOCK_TEST_ROOT | Controller failures: 0 |
| pad_fishing_smoke | story-test- | MYHOMETOWN_STORY_TEST_ROOT | Fishing smoke failures: 0 |
| pad_story_walk | pacing-test- | MYHOMETOWN_WALK_ROOT | end failures=0 |

Bài thử cốt truyện dùng tín hiệu tay cầm giả lập, tự chọn tiêu điểm cho một số nút và tắt các sự kiện cộng trừ tiền ngẫu nhiên trong hồ sơ thử. Khi kiểm tra trên máy thật, hãy thử rút và cắm lại tay cầm, thả cần ở giữa, chuyển sang bàn phím rồi quay lại và kiểm tra rung khi cá cắn câu. Không cần gắn thêm node trong Editor.
