# Một Góc Phố Nhỏ · Nhân vật chính

[Xem chuyển động](preview.gif) theo hàng Idle, Walk, Run. Các cột lần lượt là xuống, phải, lên, trái. Xem từng động tác ở [Idle](idle.gif), [Walk](walk.gif), [Run](run.gif).

Áo thun trắng ngà dùng bóng kem #EBDBC0. Quai ba lô đỏ gạch #A7544C có khóa vàng, thân túi có ngăn nhỏ phía sau. Quần denim #42688A và viền #29353B. Tóc nâu đen rẽ lệch. Nhân vật chớp mắt, thở nhẹ, vung tay khi đi và nghiêng người khi chạy.

## Tài nguyên

- Các sheet `*_48.png` dùng topdown4, cozy_48, 8 cột × 4 hàng S/E/N/W. Hướng trái phản chiếu hướng phải. Các sheet `*_40.png` giữ thứ tự này và bỏ đúng 4 px trong suốt mỗi cạnh từng ô. Chân trụ ở y=36, khi chạy có hai pha rời đất.
- [Atlas Godot](player_40.png) 320×480 có 3 nhóm Idle, Walk, Run. Trong mỗi nhóm, thứ tự là xuống, trái, phải, lên theo game. [SpriteFrames](player_frames.tres) có 12 animation, mỗi animation 8 khung, lặp ở 4, 10 và 14 FPS tương ứng.
- Chạy `node pixel_chars/pho_nho/pilot.cjs` từ gốc để vẽ lại bằng Node 26. Lệnh ghi lại các PNG, GIF, dải hướng trong `strips/` và tài nguyên .tres tại đây. Mẫu được vẽ bằng mã cục bộ theo tỉ lệ và tư thế của skill. Không cần dịch vụ AI.

## Đã tích hợp trong Godot 4.7.2

Trong [cảnh gameplay](../../scenes/neighborhood_gameplay.tscn), Player/AnimatedSprite2D dùng trực tiếp `player_frames.tres` và lọc Nearest. Giữ cả tệp này và `player_40.png` trong thư mục hiện tại. Atlas cũ 320×160 vẫn được giữ riêng.

Nhấn F5 và vào game. Thử đi bốn hướng (140 px/s), giữ Shift khi đủ năng lượng để chạy (196 px/s), rồi thả Shift để đi tiếp. Dừng di chuyển hoặc mở hội thoại để kiểm tra tư thế đứng giữ hướng cuối. [player.gd](../../player.gd) dùng cùng trạng thái sprint cho tốc độ và animation.
