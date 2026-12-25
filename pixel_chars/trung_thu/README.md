# Đêm Trung thu · Một Góc Phố Nhỏ

[Xem chuyển động](preview.gif) · [Atlas trong suốt](festival.png) · [SpriteFrames](festival.tres)

Bộ động tác dùng nhân vật chính áo trắng, quần denim và ba lô đỏ gạch. GIF minh họa lặp lại cả năm cột trên nền tím. Các hàng trong GIF là xuống, phải, lên, trái. Trong Godot, ăn bánh kết thúc với miếng bánh đã cắn trên tay, chào kết thúc ở dáng đứng thẳng.

## Thông số Godot 4.7

Atlas PNG RGBA 384×960, 8 cột × 20 hàng, ô 48×48 không có khoảng cách. Mỗi nhóm xếp theo thứ tự của nhân vật trong game, với hậu tố `_down`, `_left`, `_right`, `_up`. Đếm hàng từ 0.

| Hàng | Tên | FPS | Thời lượng | Lặp | Điểm chuyển động |
|---|---|---:|---:|---|---|
| 0–3 | hold | 5 | 1,6 s | Có | Nâng đèn ông sao, tua đỏ đung đưa |
| 4–7 | parade | 10 | 0,8 s | Có | Bước tại chỗ, tay tự do đánh nhịp |
| 8–11 | clap | 10 | 0,8 s | Có | Hai bàn tay gặp nhau ở khung 2 và 6 |
| 12–15 | mooncake | 5 | 1,6 s | Không | Nâng bánh, cắn một góc rồi hạ tay |
| 16–19 | greet | 5 | 1,6 s | Không | Cúi đầu rồi đứng thẳng |

Mỗi đoạn có 8 khung, gồm cả tư thế giữ nhịp. Khi quay lưng, thân và ba lô che bàn tay phía trước. Ô lớn hơn 40×40 để giữ nguyên đèn và tua. Với tâm ở (24, 24), đế giày ở y=40, cùng khoảng cách 16 px từ tâm như nhân vật đang chơi. Giữ tỉ lệ 1×, không cắt viền.

## Đã triển khai trong Đêm Rằm

[Cảnh phim](../../scripts/festival_cinematic.gd) ẩn Player thật và dùng [nhân vật trong sân](../../scripts/festival_performance.gd) để trình diễn. Đồng hồ của cảnh phim điều khiển khung hình ngay cả khi gameplay tạm dừng.

| Cảnh | Động tác trong game |
|---|---|
| Thắp đèn | Cầm đèn ông sao, hướng xuống |
| Mâm cỗ chung | Đưa bánh lên sau 0,9 giây, trở về tư thế đứng ở giây 2,5 |
| Rước đèn | Đi sang phải ở hàng trước đoàn trẻ |
| Múa lân | Quay trái vỗ tay khớp từng tiếng trống, kể cả nhịp nhanh |
| Điều ước dưới trăng | Giữ nguyên cảnh pháo hoa |
| Ảnh tập thể | Cúi chào trong 1,6 giây, sau đó đứng nhìn máy ảnh |

Nhấn F5, mở Đêm Rằm ở sân chung hoặc chọn **Xem lại Đêm Rằm** sau khi hoàn thành. Sau cảnh phim, kiểm tra HUD và đi lại bằng nhân vật thật. Chạy `python -B tests/festival_visual_preview.py --godot <đường-dẫn-Godot> --check --f5` để kiểm tra với dữ liệu tạm. Dòng kết quả mong đợi là `F5 party smoke failures: 0`.

## Xem riêng trong Godot

1. Đợi nhập PNG. Tạo cảnh thử chưa lưu có AnimatedSprite2D, chọn Texture Filter = Nearest, Centered bật và Offset = (0, 0).
2. Kéo `res://pixel_chars/trung_thu/festival.tres` vào Sprite Frames. Chọn từng đoạn trong bảng SpriteFrames, chẳng hạn `parade_right`.
3. Giữ nguyên SpriteFrames của Player để bảo toàn idle, walk và run. Động tác ăn bánh chỉ diễn ra trong cảnh phim, không trừ vật phẩm.

## Nguồn và tái tạo

Các tư thế được vẽ lại bằng mã từ dáng tham khảo CC0 trong [danh mục hành động](../../.agents/skills/nb3-pixel-character-craft/mannequins/actions/ACTIONS_CATALOG.json). Dùng tay nâng của `uni_toast_tea` cho cán đèn, kết hợp bước đi của nhân vật chính. Tham khảo `uni_clap_cheer`, `uni_snack` và `uni_bow_greet` cho ba động tác còn lại. Chuyển tư thế từ góc chéo studio_64 sang bốn hướng chính, dùng ảnh phản chiếu cho hướng trái. Đèn ông sao và bánh được vẽ riêng.

Chạy `node pixel_chars/trung_thu/build.cjs` từ gốc dự án với Node 26 để ghi lại PNG, GIF và .tres trong thư mục này. Bộ xuất dùng lại hàm vẽ từ [pilot.cjs](../pho_nho/pilot.cjs). Không cần API, plugin hay thay đổi scene lễ hội.
