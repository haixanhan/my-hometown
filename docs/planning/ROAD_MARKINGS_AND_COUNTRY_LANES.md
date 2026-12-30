# Vạch đường và đường làng

**Đã triển khai · Đồ họa ngoài trời trên Godot 4.7.2**

[Phố](../screenshots/roads/town.png) · [Xóm vườn](../screenshots/roads/village.png) · [Lối ra ruộng](../screenshots/roads/lane.png) · [Bàu Sen](../screenshots/roads/farm.png) · [Bến sông](../screenshots/roads/river.png) · [Mưa](../screenshots/roads/rain.png) · [Chiều tối](../screenshots/roads/dusk.png)

- Nền hiển thị vẽ mỗi nét vàng thành hai nửa 1 px ở hai phía đường nối ô. Hàm `center_lines` xử lý trên tọa độ thế giới trước khi đóng gói. Hàm `country_roads` gán vật liệu theo tọa độ địa phương. Nếu dời đường vào ruộng hoặc bến sông, kiểm tra lại mốc x của hai đoạn chuyển tiếp.
- `python -B tests/road_markings.py` kiểm tra 80 nét vàng, 20 lối sang đường, mẫu qua biên chunk và vật liệu. `python -B tools/generate_terrain.py --check` đã đối chiếu 11.180 ô. Godot xác minh 15 chunk, kiểm tra đường nối và nạp lại vùng thành công.
- Chụp lại bằng `tests/road_capture.gd` với hồ sơ cách ly như [cảnh mở đầu](../gameplay/INTRO.md). Menu và sáu cảnh field, river, mai, lan, yard, arrival đã cập nhật. Dữ liệu bản đồ và va chạm giữ nguyên.

## Kế hoạch đã duyệt

Mục tiêu là nhìn một khung hình 640×360 không có HUD vẫn phân biệt được phố, xóm vườn, bờ ruộng và bến sông. Người chơi đi lại như hiện tại.

## 1. Chẩn đoán

- [Ngã rẽ cạnh Tiệm Hoa Đầu Ngõ](../screenshots/intro/named.png) có hai hàng nét vàng trên cùng một tuyến. Ở đường ngang, các sọc trắng kéo dài từ vỉa hè này sang vỉa hè kia. Đường dọc gặp lỗi tương ứng.
- Trong `tools/generate_expansion_regions.py`, `street()` tạo hai ô lòng đường và hai ô lề. `save()` có thể đặt ô nét đứt ở cả hai làn cùng nhịp. Trong `tools/generate_terrain.py`, `asphalt()` vẽ nét 18/19 giữa từng ô. Xoay cả bộ tile sẽ giữ lỗi hai hàng và làm sai cả hướng nét vàng.
- Ô 20/21 có cùng vấn đề hướng sọc trắng trong bản vẽ nền và atlas gốc `tools/generate_street_network.py`. Cần đồng bộ hai nơi. Giữ nguyên ID và cặp ô xác định vị trí sang đường.
- [Cánh đồng và Ngoại ô](../screenshots/wildlife/fields.png) đã có đường đất. Tuy nhiên đường vào ruộng còn rộng đều, còn trục Ngoại ô và đường vào Bờ sông được dựng bằng cùng hàm đường phố. Ưu tiên xử lý sự thay đổi giữa các đoạn này.

## 2. Quy tắc sơn đường

| Tình huống | Nét vàng | Sọc trắng sang đường |
|---|---|---|
| Xe chạy trái ↔ phải | Một hàng ngang trên tim đường | Từng thanh nằm ngang, xếp từ trên xuống dưới |
| Xe chạy trên ↕ dưới | Một hàng dọc trên tim đường | Từng thanh thẳng đứng, xếp từ trái sang phải |
| Ngã ba, ngã tư, khúc ngoặt | Ngắt trước vùng giao nhau, nối lại khi đường thẳng | Chỉ giữ vị trí sang đường đã bố trí, thẳng với lối lên vỉa hè |
| Hẻm, sân, đường làng | Không sơn | Không tự thêm |

- Xác định trục và cặp ô lòng đường từ bản đồ ghép toàn thế giới trước khi chia ảnh. Vẽ nét trên mép chung, rộng 2 px, dài 22 px. Giữ nhịp hiện có nếu đều, tránh hai nét sát nhau khi qua ranh khu.
- Với lối đi bộ, vẽ lại các thanh trong từng ô của cặp, chừa khoảng hở ở hai đầu và chia đều khoảng cách cả đoạn. Nét vàng dừng trước phần sơn trắng. Giữ vạch bến xe, ô đỗ, dốc lên vỉa hè, nắp cống và đầu cầu theo chức năng riêng.
- Kiểm tra cả dữ liệu viết tay của Khu phố và Chợ cùng dữ liệu sinh tự động. Tránh đổi hàng loạt tọa độ atlas hoặc sửa tay chunk.

## 3. Phân cấp đường theo địa điểm

| Khu vực | Mặt đường và lề đề xuất | Điểm giữ nguyên |
|---|---|---|
| Khu phố, Chợ, Trung tâm, Bến xe, Trường học, Công viên | Giữ nhựa và bó vỉa ở trục xe chạy, sửa sơn theo mục 2 | Sân trường, lối công viên, nền chợ và bến đỗ |
| Ngoại ô | Qua dãy nhà là bê tông xám ấm, mạch tấm thưa, vá nhỏ. Thay bó vỉa cao bằng lề đất cỏ thấp. Trước cổng nhà có đoạn xi măng nối ra đường | Ngõ đất, lối vào nhà, cầu và đường vật nuôi |
| Cánh đồng Bàu Sen | Trục chính đất nện vàng nâu, hai vệt bánh mờ ngắt quãng. Bờ ruộng hẹp hơn về thị giác, cỏ lấn mép, rơm và đất ẩm gần mương | Lối hái nguyên liệu, chòi nông cụ, biển chỉ đường, lối ra trường |
| Bờ sông | Đường vào bằng bê tông cũ, chuyển sang sỏi lẫn đất gần bờ. Dùng ít rêu tối ở mép ẩm | Sân lát đá, cầu, sàn gỗ và đường xuống bến |

**Chuyển cảnh** — Trong 3–5 ô dọc tuyến từ phố ra xóm, kết thúc nét vàng trên nhựa, hạ dần bó vỉa, xen lề đất rồi mới đổi mặt đường. Từ xóm ra ruộng, đất phủ dần mép bê tông trước khi thành đường đất. Không cắt vật liệu theo đường biên vuông của khu. Không sơn trên đất.

**Độ rộng** — Thử trên hành lang 4 ô bằng cách dành khoảng 2 ô giữa cho mặt đường chính, phần còn lại là lề thấp đi được. Trên lối đất nhỏ chỉ làm lệch mép vài pixel. Giữ lối đi sáng rõ, tránh vẽ bụi rậm trông như vật cản. Dùng biến thể cố định theo tọa độ thế giới để cỏ, sỏi và vệt bánh không nhảy khi nạp lại.

## 4. Thứ tự triển khai sau duyệt

1. **Chụp mốc và sửa sơn**. Chụp cùng góc máy ở Tiệm Hoa Đầu Ngõ, đoạn dọc, cổng trường, Chợ và Bến xe. Sửa quy tắc vẽ trong hai công cụ tạo nền và atlas. Thêm kiểm tra mẫu ngang, dọc, nút giao và cặp ô qua biên chunk.
2. **Làm mẫu tại Ngoại ô**. Dùng một đoạn qua cổng nhà và một nhánh ra ruộng. Bổ sung vật liệu trong `tools/terrain_materials.py` và cách chọn đoạn trong `tools/generate_terrain.py`. So ảnh ban ngày, trời mưa và chiều tối ở kích thước chơi thật. Nếu lề dễ bị hiểu là tường, giảm tương phản và cỏ.
3. **Mở rộng ra Cánh đồng và Bờ sông**. Áp dụng theo tuyến, bảo vệ các ngoại lệ ở mục 3. Chỉ sửa `tools/generate_expansion_regions.py` và dữ liệu khu nếu cần phân loại tuyến mà nền hiện tại không thể hiện. Không đổi vật liệu dùng chung của tất cả ngõ.
4. **Đồng bộ và kiểm thử**. Nếu dữ liệu khu thay đổi, dựng lại chunk bằng Godot với `tools/build_world_chunks.gd` trước khi tạo nền. Chạy `python -B tools/generate_terrain.py`, nhập lại ảnh trong Godot 4.7.2 và chạy lại với `--check`. So ảnh menu và các cảnh mở đầu trong `assets/intro/`, chụp lại những khung có đường đã đổi bằng quy trình tương ứng, gồm `tests/intro_capture.gd`. Giữ nguyên thời lượng và lời dẫn.

## 5. Điều kiện nghiệm thu

- Ảnh trước và sau cùng vị trí cho thấy mỗi đường hai làn có tối đa một hàng nét giữa, sọc trắng đúng cả hai hướng, không có nét thừa ở góc, bến xe và cầu.
- Tắt HUD vẫn phân biệt được ba vùng ngoài phố. Đi bộ từ phố ra ruộng không có đoạn đổi màu đột ngột, vệt bánh chạy ngang tuyến hay sơn lọt lên đất.
- Kiểm tra 13 lối nối của chín khu, cả khi quay lại sau khi chunk bị dỡ. Bản đồ nhỏ, mốc nhiệm vụ, xe, NPC, vật nuôi và đường lấy nguyên liệu vẫn khớp. Chạy `tools/build_world_chunks.gd -- --check` và `tests/world_chunks_smoke.gd` bằng Godot headless, kiểm tra hình ảnh riêng trong game.
- Không thay đổi va chạm, tốc độ, mật độ xe, lịch NPC, nhiệm vụ, save hoặc âm thanh. Tách phần sửa sơn và phần tạo vật liệu thành hai thay đổi độc lập để có thể tinh chỉnh đường làng mà vẫn giữ bản sửa sơn.
