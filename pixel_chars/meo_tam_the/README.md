# Mèo tam thể của Bác Tư

[Xem năm động tác](preview.gif) · [Xem tám hướng](directions.gif) · [So với nhân vật chính](compare.png) · [Atlas](calico.png) · [SpriteFrames](calico.tres)

Mèo lông kem, tai phải vàng gừng, tai trái đen than, cổ đeo chuông vàng trên dây đỏ gạch. Chóp đuôi trắng giúp nhận ra mèo khi chạy khuất sau bụi cây. Màu lấy từ bộ vẽ nhân vật chính. Dùng khung xương `cat_chibi` của `quad_iso8`, dựng điểm ảnh tại máy. Dáng ngồi và biên độ vẫy đuôi được bổ sung riêng.

## Bố cục

`calico.png` trong suốt, 384×1280 px, 8 cột × 40 hàng. Mỗi ô 48×32 theo kích thước ô LostCat. Trong mỗi nhóm, các hàng theo thứ tự S, SE, E, NE, N, NW, W, SW. Ví dụ `walk_se` là đi chéo xuống phải. Bản xem nhanh gồm ba hướng SE, E, N. Ảnh GIF tám hướng chạy chung nhịp để so tư thế.

| Hàng, từ 0 | Tên | FPS | Chuyển động |
|---|---|---:|---|
| 0–7 | idle | 4 | Đứng, thở, chớp mắt |
| 8–15 | walk | 8 | Nhấc từng chân, đuôi cong |
| 16–23 | run | 14 | Vươn chân trước, thu chân sau rồi đạp |
| 24–31 | sit | 4 | Gập chân sau, khép mắt nghỉ, đuôi ôm sườn |
| 32–39 | wag | 8 | Đứng vẫy đuôi |

Mỗi đoạn có 8 khung, lặp liên tục, có giữ tư thế ở các đoạn nghỉ. Mèo cao 22–27 px tùy góc và pha chuyển động, mẫu đi SE đầu tiên cao 23 px, nhân vật chính đứng cao 35 px. Ảnh so sánh đặt hai nhân vật cùng đường đất, cùng mức phóng đại. Các khung đi có thứ tự vươn chân xa nhất về trước là sau phải, trước phải, sau trái, trước trái tại 0, 2, 4, 6.

## Xem thử trong Godot 4.7

Tạo cảnh tạm có AnimatedSprite2D, chọn Texture Filter = Nearest, scale 1× và gán `res://pixel_chars/meo_tam_the/calico.tres`. Chọn từng đoạn trong bảng SpriteFrames. Có thể xem bên cạnh `res://pixel_chars/pho_nho/player_frames.tres` với chân hai nhân vật cùng hàng.

## Đã tích hợp vào nhiệm vụ Tìm mèo lạc

[LostCat](../../scenes/interactables/lost_cat.tscn) dùng AnimatedSprite2D tại (0, −4). Vùng va chạm 18×10 và bán kính tương tác 15 px giữ nguyên. Mèo trang trí và mèo ở nhiệm vụ khác vẫn dùng tài nguyên riêng.

[Bộ điều khiển](../../scripts/lost_cat.gd) chọn một trong tám hướng theo dịch chuyển thực. Trong game, thay vì dùng FPS xem mẫu, mỗi chu kỳ đi ứng với 32 px và mỗi chu kỳ chạy ứng với 48 px. Mèo chuyển sang chạy khi đạt 110 px/s và trở lại đi khi dưới 100 px/s. Khi đứng yên, mèo giữ hướng cuối, vẫy đuôi từ giây thứ 2, ngồi từ giây thứ 3 và bắt đầu lại ở giây thứ 9.

Trong Godot 4.7.2, nhấn F5 và dùng bản lưu chưa hoàn thành nhiệm vụ. Quan sát mèo ở Công viên, nhận nhiệm vụ từ Bác Tư, tiến lại gần, nhấn E rồi dẫn mèo về. Khi nhiệm vụ đã hoàn thành, game khôi phục vị trí mèo từ bản lưu. Không cần chỉnh scene trong Editor.

Kiểm tra tự động bằng [Phase 1](../../tests/phase1_smoke.gd) với thư mục người dùng tạm theo AGENTS.md. Kết quả mong đợi là `Phase 1 smoke complete. Failures: 0`.

## Tái tạo

Từ gốc dự án chạy `node pixel_chars/meo_tam_the/build.cjs` với Node 26 và môi trường trong [hướng dẫn skill](../../docs/PIXEL_CHARACTER_SKILL.md). Trên Windows, `rig.py` được gọi qua `build/nb3-venv/Scripts/python.exe` để lấy tọa độ các khớp từ mannequin. Bộ xuất dùng hàm ghi PNG/GIF và bảng màu trong [pilot.cjs](../pho_nho/pilot.cjs). Lệnh ghi lại tài nguyên trong thư mục này, không gọi API.
