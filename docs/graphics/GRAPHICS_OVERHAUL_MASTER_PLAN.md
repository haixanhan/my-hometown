# Một Góc Phố Nhỏ · Đồ họa

## Execution State

- Ngày 21/12/2026 · Hoàn thành **09 · Giao diện**. [So sánh gameplay](../images/graphics-overhaul/ui-comparison.png).
- **Current Phase · 11 · Nghiệm thu** · 22/12/2026. Đã xong Phase 10. Hồi quy đạt 17/17. Còn đối chiếu thủ công toàn bộ ảnh và đo dài hạn trên máy đích.
- Next Task · Theo [trạng thái chung](../MASTER_STATUS.md), kiểm tra cả HUD và chuyển vùng trong phiên dài. Các số liệu Phase 09 bên dưới là lịch sử.
- Phase 09 đã kiểm tra 16 cặp ảnh và 3 ảnh điều khiển bổ sung. Kiểm tra giao diện đạt. Regression gốc đạt 12/16 bộ ở 60 FPS. Ba bộ kiểm tra đường đi đạt khi tăng thời gian di chuyển trong bản thử riêng. `life_rpg` còn 4 lỗi cũ sau khi điều chỉnh thời gian chạy trong bản thử.
- Mỗi lượt hoàn thành một Phase rồi dừng. Không đổi va chạm, nhiệm vụ, lịch, tọa độ hay định dạng save.
- Ảnh đối chiếu ở [graphics-overhaul](../images/graphics-overhaul). Mọi ảnh gameplay lấy từ viewport 640×360 của Godot 4.7.2.

## Art Direction và Reference Analysis

Pixel art Việt Nam hoài niệm, phối cảnh đứng nhìn từ trên xuống. Năm ảnh MELAN ở [art_reference](../../art_reference) chỉ định hướng mỹ thuật. Không lấy pixel, nhân vật hay bố cục từ ảnh.

| Cảnh | Chi tiết làm chuẩn | Kiểm tra trong game |
|---|---|---|
| Hẻm nắng | Tường kem, gạch lộ, mái lạnh, cửa xanh, đồ đạc theo cụm | Nhìn thấy bậc cửa, mặt tiền và lối đi giữa các cụm hàng |
| Hành lang trường | Gạch xen kẽ, bóng lan can, đồ gỗ và bảng tên trên giấy | Giữ tỷ lệ người so với cửa, khoảng trống và độ rõ của chữ |
| Hành lang tối | Mảng tối lớn, nguồn sáng cục bộ, nhân vật có viền | Giữ nhận diện người và vật tương tác trong bóng tối |
| Nội thất | Ảnh 4 có vùng sáng ấm trên gạch hoa và bàn ghế, góc phòng sẫm hơn | Giữ vân gạch và viền gỗ dưới đèn, phân biệt cửa sổ và nguồn sáng trong phòng |

## Visual Standards

- 1 pixel đồ họa bằng 1 pixel viewport. Tile 32×32, nearest, không mipmap, nhân cửa sổ theo số nguyên. Khối nhà khoảng 3×3 ô, mái có thể nhô thêm. Khung người 40×40, chân quanh hàng 34, bóng đến hàng 36.
- Sáng từ trên trái. Bóng chạm nền sát vật và bóng đổ về phải dưới. Nắng xế kéo dài bóng, mưa giảm nắng. Dùng đèn cục bộ đang có. Tách lớp mặt đất, vật thể xếp theo chân, dây và bảng hiệu.
- Viền mận 1 px #291E2C, tóc #443041 → #68423F → #A46849. Tường #BF8048 → #F3D391 → #FFF0C2. Tôn #383D55 → #72798F → #A5A8AF. Sân #B19877 → #EFD8AC → #FFF0CB. Lá #536B40 → #929F55 → #DEE576.
- Vật liệu có ít nhất ba mức sáng. Chi tiết tập trung ở mái, mép, bàn tay, gấu áo và đạo cụ. Hạn chế độ tương phản vân mặt đường. Không phủ nhiễu lên bề mặt.

## Asset Inventory

- [Mặt tiền và đạo cụ](../../assets/block/frontage.png) · atlas 512×512, 16 ô neo dưới giữa. [Mặt đường](../../assets/block/street.png) · atlas 256×256. [Người chơi](../../assets/block/player.png) · 320×160.
- Nguồn riêng của dự án ở [tools/block_source](../../tools/block_source). Hai bản nháp sản xuất bằng ImageGen tích hợp ngày 19/12/2026, chuẩn hóa theo lưới, giảm màu, vẽ thêm tán nghiêng, bồn cây, tiệm hoa và địa hình bằng `tools/generate_block_art.py`. Nhân vật mẫu vẽ theo từng pixel ở `tools/generate_block_player.py`.
- `scripts/neighborhood_block.gd`, `block_tile_mask.gd` và `block_paving.gd` gắn vào `area_manager.gd`. Phần mẫu thuộc chunk (0,0), dùng tile gốc để chọn hướng bó vỉa và vạch đường. Màu vẽ trong vùng thay thế được ẩn riêng với va chạm.

## Checklist và Acceptance Criteria

- [x] 00 · Đối chiếu ảnh, tài liệu, asset và ảnh gốc của hai cửa.
- [x] 01 · Khu mẫu có nhà, tạp hóa, vỉa hè, cây, cột, dây điện, xe và người chơi. Vào được cả hai cửa và đọc được lời nhắc.
- [x] 02 · Nhân vật, khách chợ, người dự hội và động vật. Kiểm tra hướng, nhịp đi, chân, nhận diện và tương tác.
- [x] 03 · Kiến trúc. Phân biệt công trình bằng mái, mặt đứng và công năng. Đã đối chiếu 14 cặp ảnh, kiểm tra va chạm và save.
- [x] 04 · Địa hình. Đã kiểm tra mép, góc, độ lặp, đường, đất, cỏ, nước và chuyển động phản sáng ở cầu.
- [x] 05 · Đạo cụ. Kiểm tra tỷ lệ, bóng chạm, cụm vật dụng và khả năng nhìn thấy nhân vật qua 18 cặp ảnh và một góc dưới tán cây.
- [x] 06 · Bố cục chín Region. Giữ nguyên dữ liệu mốc, đường đi và va chạm. Đã đi qua 13 điểm nối theo cả hai chiều và đối chiếu 22 cặp ảnh.
- [x] 07 · Nội thất hai phòng. Giữ lối đi, điểm tương tác và giới hạn camera. Đã đối chiếu 9 cặp ảnh và kiểm tra lưu trong phòng.
- [x] 08 · Ánh sáng. Đối chiếu 17 cặp ảnh sáng, trưa, xế, đêm, mưa, đèn trong hai phòng và hai trạng thái nâng cấp nhà.
- [x] 09 · Giao diện. Đã đối chiếu 16 cặp ảnh, kiểm tra dấu tiếng Việt, tầm nhìn vào quầy, bàn phím, chuột và tín hiệu tay cầm.
- [x] 10 · Chuyển động môi trường. Kiểm tra pha gió, nước, đèn, hơi nóng và sinh hoạt.
- [ ] 11 · Đối chiếu toàn bộ ảnh, hồi quy gameplay và đo hiệu năng trên máy đích.

## Screenshot Comparison

| Góc máy | Trước | Khu mẫu | Tiêu chí |
|---|---|---|---|
| Nhà | [Gốc](../images/graphics-overhaul/before-home.png) | [Mẫu](../images/graphics-overhaul/after-home.png) | Tán nghiêng để lộ người ở cửa, mái ngói lam, hoa giấy và xe |
| Tiệm | [Gốc](../images/graphics-overhaul/before-grocer.png) | [Mẫu](../images/graphics-overhaul/after-grocer.png) | Tôn có gân, hàng hai bên lối vào, biển chữ thật |
| Đầu phố | [Gốc](../images/graphics-overhaul/before-street.png) | [Mẫu](../images/graphics-overhaul/after-street.png) | Cột và dây tránh tâm nhìn, vạch đường bám ô gốc |
| Xế | [Gốc](../images/graphics-overhaul/before-dusk.png) | [Mẫu](../images/graphics-overhaul/after-dusk.png) | Bóng dài về bên phải |
| Đêm | [Gốc](../images/graphics-overhaul/before-night.png) | [Mẫu](../images/graphics-overhaul/after-night.png) | Ánh ấm dưới mái |
| Mưa | [Gốc](../images/graphics-overhaul/before-rain.png) | [Mẫu](../images/graphics-overhaul/after-rain.png) | Phản chiếu gần đèn và nước nhỏ dưới hiên |

## Test Results

Khu mẫu đạt 10 bộ smoke gồm Phase 1, interior, world_expansion, atmosphere, entity_streaming, chunk_streaming, save_v3, world_map, world_chunks và main_story. Phase 1, world_chunks và main_story có thông báo tài nguyên còn giữ lúc thoát. Chưa có phép đo FPS dài hạn.

## Phase 02 · Nhân vật và động vật

[So sánh cùng camera, trước bên trái](../images/graphics-overhaul/cast-comparison.png) · [Bảng dáng và động tác](../images/graphics-overhaul/residents.png) · [Tài nguyên Godot](../../assets/characters/residents)

### Checklist

- [x] Dùng nguyên 32 khung người chơi đã duyệt cả trong nhà và ngoài trời. Bỏ thao tác đổi sheet theo tọa độ ở `neighborhood_block.gd`. Vẫn dùng hoạt ảnh đi khi chạy như gameplay cũ.
- [x] Vẽ riêng Cô Lan, Cô Hoa, Bà Sáu, Bác Tư, khách hàng, Cô Mai, Chú Bảy, Cô Hạnh và Cô Mận. Mỗi người có bốn hướng, hai khung đứng mỗi hướng, sáu khung bước mỗi hướng và tám khung làm việc. Giữ thêm sáu khung lau quầy của Cô Hoa. `people.png` có 366 khung đã vẽ.
- [x] `visitors.png` có 72 khung cho ba khách chợ. `story.png` có hai khung đứng cho mỗi vai cố định gồm Tuấn, Bà Hai, Anh Khoa, trẻ làm đèn, cậu bé đánh trống và bà khách thử bánh. Chú Bảy dùng lại đúng hình của mình. Cô Mận giữ hướng nhìn sang trái. Anh Khoa đi cùng điểm hộp điện có sẵn, không thêm NPC, lịch hay tương tác mới.
- [x] Mèo nhiệm vụ có đuôi khoang, bụng sáng, vòng ngọc và chuông vàng. Mèo xám, chó, chim, trâu và bò có lớp lông, cánh, sừng và bóng theo từng dáng. Giữ thứ tự atlas 48×32 và 64×48. Giữ hàng xe máy cũ.
- [x] Kiểm tra lưới, alpha, viền, chân và chuyển động. Đã nâng vành nón Cô Mai để thấy mắt, chừa biên cho chóp nón, sừng trâu và chổi Bà Sáu. Các khung người giữ bóng tới hàng 36. Lúc nói chuyện NPC ngừng bước, khi đến điểm nghỉ trở lại tư thế đứng.

### Tích hợp và dựng lại

Hai scene `neighborhood_gameplay.tscn` và `interactables/market_vendor.tscn` chỉ đổi tham chiếu SpriteFrames. `market_vendor.gd`, `main_story_point.gd` và `street_life.gd` chọn đúng hình. `npc_performance.gd` chọn bộ bước thay cho hiệu ứng nhấc toàn sprite, vẫn lấy hướng từ NpcStreamer. Giữ tên các pose cũ, tốc độ di chuyển, các mốc làm việc và save v3.

Chạy `python -B tools/generate_block_player.py`, `python -B tools/generate_residents.py` và `python -B tools/generate_street_life.py`. Hình nhân vật do dự án vẽ bằng mã theo mẫu đã duyệt, dùng lại hàm vẽ dụng cụ của dự án. Atlas và bộ sinh cũ trong nhánh làm việc được giữ riêng. Godot nhập PNG lossless, nearest và tắt mipmap. Không cần đặt lại node trong Editor.

### Đối chiếu gameplay

| Vị trí | Trước | Sau | Điểm kiểm tra |
|---|---|---|---|
| Quầy Cô Hoa | [Ảnh](../images/graphics-overhaul/cast-before-shop.png) | [Ảnh](../images/graphics-overhaul/cast-after-shop.png) | Cùng zoom 2×, mặt nghiêng, túi đeo, tóc bob, tạp dề và thao tác mua |
| Tiệm bánh | [Ảnh](../images/graphics-overhaul/cast-before-lan.png) | [Ảnh](../images/graphics-overhaul/cast-after-lan.png) | Tóc búi và trang phục, lời nhắc nói chuyện |
| Khu phố | [Ảnh](../images/graphics-overhaul/cast-before-neighbors.png) | [Ảnh](../images/graphics-overhaul/cast-after-neighbors.png) | Dáng người già, mũ, mắt kính, phân biệt với người chơi |
| Chợ | [Ảnh](../images/graphics-overhaul/cast-before-market.png) | [Ảnh](../images/graphics-overhaul/cast-after-market.png) | Nón lá, khách đi qua, mèo xám |
| Công viên | [Ảnh](../images/graphics-overhaul/cast-before-cat.png) | [Ảnh](../images/graphics-overhaul/cast-after-cat.png) | Mèo vàng và người chơi ngoài phạm vi khu mẫu |
| Mưa | [Ảnh](../images/graphics-overhaul/cast-before-rain.png) | [Ảnh](../images/graphics-overhaul/cast-after-rain.png) | Ô che, màu trang phục, độ rõ của dáng |

Ảnh cùng vị trí và phút trong game. Khách qua đường và khung động tác có thể khác nhau. Bảng so sánh cắt cùng hình chữ nhật, nhân 3× nearest. Ảnh lấy ở viewport 640×360, đã kiểm tra thêm cửa sổ [1280×720](../images/graphics-overhaul/2x-lan.png) và [1920×1080](../images/graphics-overhaul/3x-lan.png). Công cụ `tools/capture_block.gd` nhận `-- cast-after` khi APPDATA và MYHOMETOWN_BLOCK_TEST_ROOT cùng trỏ vào một thư mục tạm mới tên bắt đầu bằng `block-test-`.

### Kết quả kiểm thử Phase 02

- Godot 4.7.2 kiểm tra 88 script, không có lỗi biên dịch. Kiểm tra alpha và số màu của 7 PNG nhân vật, khách và động vật đạt.
- 11/11 bộ smoke có 0 ca thất bại gồm `phase1`, `entity_streaming`, `save_v3`, `living_world`, `interior`, `atmosphere`, `chunk_streaming`, `world_map`, `world_expansion`, `main_story`, `festival_story`. Bổ sung kiểm tra bước chân theo lịch, dừng hội thoại và nghỉ trong `tests/living_world_smoke.gd`.
- Trong sandbox, Godot headless báo không đọc được kho chứng chỉ gốc. Một số lượt test báo tài nguyên còn giữ khi thoát. Chạy verbose với festival xác định tài nguyên là nhạc nền Ogg. Cửa sổ chụp gameplay kết thúc sạch sau khi dừng âm thanh. Chưa đo độ trượt chân theo từng pixel hoặc FPS dài hạn.
- Để xem trong Editor, chạy F5, gặp Cô Lan lúc 08:00, ghé quầy Cô Hoa bằng E và tới Chợ. Output dự kiến có `Outdoor world ready.`, `Interior ready: co_hoa_shop` và `Returned outdoors: neighborhood`.

## Phase 03 · Kiến trúc

- [Atlas 512×896](../../assets/block/architecture.png) gồm 28 khung neo dưới giữa. Hai nguồn ImageGen gốc [nhà phố](../../tools/block_source/town.png) và [công trình công cộng](../../tools/block_source/civic.png) dùng chung bước chuẩn hóa màu với khu mẫu trong `tools/generate_block_art.py`. Chạy `python -B tools/generate_architecture.py` để tạo lại atlas. Tạp hóa bến xe dùng lại mẫu Cô Hoa với màu mái và bạt riêng.
- `scripts/architecture.gd` gắn qua `scripts/area_manager.gd`, chọn mặt tiền theo ô của từng Region, giữ nguyên TileSet, chunk, va chạm và save. 86 vị trí gồm 61 công trình trên lớp Buildings và 25 mái, cổng, quầy, chòi trên các lớp còn lại. Đã đối chiếu đủ 548 ô Buildings cùng 63 ô của bảy nhà mẫu.
- Mái ngói và tôn có biến thể màu, nhà dân có bậc cửa, ống thoát, mảng tróc và số nhà trang trí. Bảng tên dùng chữ tiếng Việt của game. Bóng đổ theo giờ và độ mây. Đã hạ mái sát bãi xe, chỉnh biển khớp dầm, tách bạt chợ khỏi hàng hóa và làm mới lớp che hình cũ khi đổi chunk.

### Đối chiếu trong Godot 4.7.2

[Bảng trước và sau](../images/graphics-overhaul/arch-comparison.png) cắt cùng tọa độ và nhân 2× nearest. Ảnh đầy đủ 640×360 dưới đây giữ cùng vị trí máy, giờ và mưa. Người qua đường có thể khác khung chuyển động.

| Góc máy | Trước | Sau |
|---|---|---|
| Hiệu sách và tiệm sửa điện | [Ảnh](../images/graphics-overhaul/arch-before-shops.png) | [Ảnh](../images/graphics-overhaul/arch-after-shops.png) |
| Trường Hoa Sen | [Ảnh](../images/graphics-overhaul/arch-before-school.png) | [Ảnh](../images/graphics-overhaul/arch-after-school.png) |
| Quán trà đá | [Ảnh](../images/graphics-overhaul/arch-before-tea.png) | [Ảnh](../images/graphics-overhaul/arch-after-tea.png) |
| Bến xe | [Ảnh](../images/graphics-overhaul/arch-before-bus.png) | [Ảnh](../images/graphics-overhaul/arch-after-bus.png) |
| Quán phở | [Ảnh](../images/graphics-overhaul/arch-before-pho.png) | [Ảnh](../images/graphics-overhaul/arch-after-pho.png) |
| Cổng chợ | [Ảnh](../images/graphics-overhaul/arch-before-gate.png) | [Ảnh](../images/graphics-overhaul/arch-after-gate.png) |
| Mái bạt chợ | [Ảnh](../images/graphics-overhaul/arch-before-market.png) | [Ảnh](../images/graphics-overhaul/arch-after-market.png) |
| Nhà phố | [Ảnh](../images/graphics-overhaul/arch-before-houses.png) | [Ảnh](../images/graphics-overhaul/arch-after-houses.png) |
| Bưu điện và cà phê | [Ảnh](../images/graphics-overhaul/arch-before-post.png) | [Ảnh](../images/graphics-overhaul/arch-after-post.png) |
| Nhà ven sông | [Ảnh](../images/graphics-overhaul/arch-before-river.png) | [Ảnh](../images/graphics-overhaul/arch-after-river.png) |
| Xóm Vườn | [Ảnh](../images/graphics-overhaul/arch-before-village.png) | [Ảnh](../images/graphics-overhaul/arch-after-village.png) |
| Chòi nông cụ | [Ảnh](../images/graphics-overhaul/arch-before-fields.png) | [Ảnh](../images/graphics-overhaul/arch-after-fields.png) |
| Mưa trong hẻm | [Ảnh](../images/graphics-overhaul/arch-before-rain.png) | [Ảnh](../images/graphics-overhaul/arch-after-rain.png) |
| Đèn tiệm ban đêm | [Ảnh](../images/graphics-overhaul/arch-before-night.png) | [Ảnh](../images/graphics-overhaul/arch-after-night.png) |

### Kết quả kiểm thử Phase 03

- 89 script biên dịch thành công. `tools/build_world_chunks.gd -- --check` xác nhận đủ 15 chunk. Atlas có alpha nhị phân, không mipmap. Đã xem 14 cặp ảnh, chưa đo FPS dài hạn.
- Đạt 15 bộ gồm `world_chunks`, `chunk_streaming`, `world_expansion`, `entity_streaming`, `save_v3`, `interior`, `phase1`, `living_world`, `atmosphere`, `world_map`, `main_story`, `festival_story`, `exploration`, `quest_catalog`, `quest_slice`.
- `life_rpg` còn bốn lỗi ở bước chờ hội và khôi phục tiến trình. Test vẫn truy cập `lantern_night` đã bị gỡ khỏi Life. Chạy lại với bản AreaManager trong bộ nhớ bỏ ba dòng tích hợp Phase 03 cho cùng bốn lỗi. Giữ nguyên test, logic sự kiện và save. Một số lượt headless còn báo kho chứng chỉ Windows và tài nguyên khi thoát.
- Xem lại bằng F5, vào Trung tâm lúc 11 giờ và 19 giờ 30, đi từ hiệu sách tới tiệm sửa điện rồi qua bến xe. Kiểm tra lối ở cổng chợ, lời nhắc E tại trường và bàn trà. Output dự kiến có `Outdoor world ready.` Không cần chỉnh scene trong Editor.
- Để chụp lại sau thay đổi, đặt APPDATA và MYHOMETOWN_BLOCK_TEST_ROOT cùng trỏ tới thư mục tạm mới tên bắt đầu bằng `block-test-`. Chạy Godot có cửa sổ với `--path . --audio-driver Dummy --resolution 640x360 --fixed-fps 60 --script tools/capture_block.gd -- arch-after`. Giữ bộ `arch-before` gốc để so sánh.

## Phase 04 · Địa hình

### Asset và tích hợp

- `tools/terrain_materials.py` và `tools/generate_terrain.py` vẽ pixel theo lưới 32×32. Hướng mép lấy từ các ô lân cận trên toàn bản đồ trước khi đóng gói. Nền dùng các mảng màu, cụm cỏ, sỏi và lá có khoảng trống. Vệt bánh bám theo hướng đường đất. Hai bờ sông có tầng đất, đá, cỏ và phản sáng ngắt quãng.
- [Atlas địa hình](../../assets/block/terrain.png) 1536×1176 và [bảng tra](../../assets/block/terrain_index.png) 520×344 dùng nearest, không mipmap. Những khối 8×8 trùng nhau dùng chung pixel trong atlas. Mỗi ô bản đồ vẫn là 32×32. Chỉ số bắt đầu từ góc tây bắc của thế giới, kể cả tọa độ âm.
- `scripts/outdoor_dressing.gd` gắn hai texture vào `assets/tilesets/world_terrain_tone.gdshader` trên Ground và Roads. Hình vẽ đi theo các ô đang được nạp. `scripts/neighborhood_block.gd` và `scripts/block_paving.gd` giữ chi tiết riêng trước cửa nhà và tiệm. Giữ nguyên dữ liệu chunk, ID, va chạm, gameplay và save.
- Khi địa hình hoặc vị trí cây trong bản đồ thay đổi, sau khi dựng chunk hãy chạy `python -B tools/generate_terrain.py` rồi để Godot nhập lại hai PNG. Lệnh `python -B tools/generate_terrain.py --check` kiểm tra ảnh đã lưu và từng pixel giải mã so với bản vẽ gốc.

### Kiểm tra trực quan

[Trước bên trái, sau bên phải](../images/graphics-overhaul/terrain-comparison.png). Bảng cắt từ 15 cặp ảnh theo cùng vị trí máy, phút trong game và thời tiết, chọn bốn góc phóng 2× nearest. Người qua đường và khung chuyển động có thể khác nhau. Đã sửa hướng vệt bánh, giảm lặp các cụm lúa, hoa dại, nắp thoát nước và mảng vá đường.

| Góc máy | Trước | Sau |
|---|---|---|
| Cầu gỗ Xóm Vườn | [Ảnh](../images/graphics-overhaul/terrain-before-bridge.png) | [Ảnh](../images/graphics-overhaul/terrain-after-bridge.png) |
| Cầu ngắm sông | [Ảnh](../images/graphics-overhaul/terrain-before-pier.png) | [Ảnh](../images/graphics-overhaul/terrain-after-pier.png) |
| Bãi cỏ ven sông | [Ảnh](../images/graphics-overhaul/terrain-before-bank.png) | [Ảnh](../images/graphics-overhaul/terrain-after-bank.png) |
| Đường ngang qua ruộng | [Ảnh](../images/graphics-overhaul/terrain-before-field.png) | [Ảnh](../images/graphics-overhaul/terrain-after-field.png) |
| Đường dọc giữa ruộng | [Ảnh](../images/graphics-overhaul/terrain-before-path.png) | [Ảnh](../images/graphics-overhaul/terrain-after-path.png) |
| Ngã tư và nắp cống | [Ảnh](../images/graphics-overhaul/terrain-before-junction.png) | [Ảnh](../images/graphics-overhaul/terrain-after-junction.png) |
| Chỗ gửi xe chợ | [Ảnh](../images/graphics-overhaul/terrain-before-market.png) | [Ảnh](../images/graphics-overhaul/terrain-after-market.png) |
| Sân gạch bưu điện | [Ảnh](../images/graphics-overhaul/terrain-before-square.png) | [Ảnh](../images/graphics-overhaul/terrain-after-square.png) |
| Sân thể dục | [Ảnh](../images/graphics-overhaul/terrain-before-school.png) | [Ảnh](../images/graphics-overhaul/terrain-after-school.png) |
| Lối đi công viên | [Ảnh](../images/graphics-overhaul/terrain-before-park.png) | [Ảnh](../images/graphics-overhaul/terrain-after-park.png) |
| Hẻm và vạch qua đường | [Ảnh](../images/graphics-overhaul/terrain-before-alley.png) | [Ảnh](../images/graphics-overhaul/terrain-after-alley.png) |
| Bãi đỗ bến xe | [Ảnh](../images/graphics-overhaul/terrain-before-bus.png) | [Ảnh](../images/graphics-overhaul/terrain-after-bus.png) |
| Nhà người chơi | [Ảnh](../images/graphics-overhaul/terrain-before-pilot.png) | [Ảnh](../images/graphics-overhaul/terrain-after-pilot.png) |
| Đường phố ban đêm | [Ảnh](../images/graphics-overhaul/terrain-before-night.png) | [Ảnh](../images/graphics-overhaul/terrain-after-night.png) |
| Lối sang chợ khi mưa | [Ảnh](../images/graphics-overhaul/terrain-before-rain.png) | [Ảnh](../images/graphics-overhaul/terrain-after-rain.png) |

### Kết quả kiểm thử Phase 04

- Godot 4.7.2 biên dịch 89 script thành công. Xác minh 15 chunk. Kiểm tra atlas và bảng tra đạt trên 11.180 ô, gồm 521 ô nước và bờ. So sánh [khung cầu](../images/graphics-overhaul/terrain-after-bridge.png) với [khung sau một giây](../images/graphics-overhaul/terrain-water-motion.png) cho thấy vùng nước thay đổi còn ván cầu đứng yên.
- Đạt 15 bộ gồm `world_chunks`, `chunk_streaming`, `world_expansion`, `entity_streaming`, `save_v3`, `interior`, `phase1`, `living_world`, `atmosphere`, `world_map`, `main_story`, `festival_story`, `exploration`, `quest_catalog`, `quest_slice`. `life_rpg` vẫn có bốn lỗi cũ liên quan đến `lantern_night` và khôi phục tiến trình. Giữ nguyên test và logic sự kiện. Một số lượt headless có cảnh báo kho chứng chỉ Windows hoặc tài nguyên khi thoát. Chưa đo FPS dài hạn.
- Trong Editor, nhấn F5, đi từ Khu phố qua chợ rồi tới cầu gỗ Xóm Vườn. Kiểm tra vạch đường, chuyển vùng và gợn nước. Output dự kiến có `Outdoor world ready.` Không cần chỉnh scene. Có thể chụp lại bằng quy trình cô lập dữ liệu ở Phase 03 với đối số `-- terrain-after`.

## Phase 05 · Đạo cụ

- [Atlas đạo cụ](../../assets/block/street_props.png) gồm 128 khung 96×96, tính cả biến thể và hoạt ảnh. Dùng `python -B tools/generate_street_props.py` để tạo lại từ `utilities.png`, `market_goods.png` và `grove.png` trong `tools/block_source/`. Giữ mật độ pixel của khu mẫu, viền tím nâu, ánh sáng ấm và bóng chạm tại chân. Cột, dây võng và tán cây có thể vươn qua ô bên cạnh.
- `scripts/area_manager.gd` gắn lớp hiển thị `scripts/street_props.gd`. Đối chiếu 688 vị trí trên lớp Props, ưu tiên phần đã vẽ ở khu mẫu và Phase 03. Lớp mới bám theo chunk, sắp thứ tự theo trục Y và không có va chạm hay điều hướng. Giữ nguyên TileSet gốc, dữ liệu thế giới, nhiệm vụ và save.
- Đã chỉnh các quầy liền nhau, bạt phơi, đèn đường, biển công viên và chậu cây cạnh quán phở. Tán cây, dây phơi và quạt có khung chuyển động. Vật che người chơi giảm độ đục khi nhân vật đi phía sau. [Ảnh dưới tán cây](../images/graphics-overhaul/props-after-canopy.png).

### Đối chiếu gameplay

[Ảnh ghép trước ở trái, sau ở phải](../images/graphics-overhaul/props-comparison.png). Mỗi cặp dùng cùng vị trí, giờ và thời tiết trong `tools/capture_block.gd`.

| Góc chụp | Trước | Sau |
|---|---|---|
| Cột điện, đường dây và xe bánh mì | [Trước](../images/graphics-overhaul/props-before-lane.png) | [Sau](../images/graphics-overhaul/props-after-lane.png) |
| Vườn và ngõ nhỏ | [Trước](../images/graphics-overhaul/props-before-garden.png) | [Sau](../images/graphics-overhaul/props-after-garden.png) |
| Bàn trà đá sân chung | [Trước](../images/graphics-overhaul/props-before-tea.png) | [Sau](../images/graphics-overhaul/props-after-tea.png) |
| Quán phở | [Trước](../images/graphics-overhaul/props-before-noodles.png) | [Sau](../images/graphics-overhaul/props-after-noodles.png) |
| Bãi xe chợ | [Trước](../images/graphics-overhaul/props-before-parking.png) | [Sau](../images/graphics-overhaul/props-after-parking.png) |
| Sạp rau quả | [Trước](../images/graphics-overhaul/props-before-produce.png) | [Sau](../images/graphics-overhaul/props-after-produce.png) |
| Rổ, mẹt và biển giá | [Trước](../images/graphics-overhaul/props-before-baskets.png) | [Sau](../images/graphics-overhaul/props-after-baskets.png) |
| Quầy cá | [Trước](../images/graphics-overhaul/props-before-fish.png) | [Sau](../images/graphics-overhaul/props-after-fish.png) |
| Quầy đồ khô | [Trước](../images/graphics-overhaul/props-before-dry.png) | [Sau](../images/graphics-overhaul/props-after-dry.png) |
| Đài phun nước | [Trước](../images/graphics-overhaul/props-before-park.png) | [Sau](../images/graphics-overhaul/props-after-park.png) |
| Sân trường | [Trước](../images/graphics-overhaul/props-before-school.png) | [Sau](../images/graphics-overhaul/props-after-school.png) |
| Bến xe | [Trước](../images/graphics-overhaul/props-before-station.png) | [Sau](../images/graphics-overhaul/props-after-station.png) |
| Kè sông | [Trước](../images/graphics-overhaul/props-before-river.png) | [Sau](../images/graphics-overhaul/props-after-river.png) |
| Cây đa Xóm Vườn | [Trước](../images/graphics-overhaul/props-before-orchard.png) | [Sau](../images/graphics-overhaul/props-after-orchard.png) |
| Bạt phơi nông sản | [Trước](../images/graphics-overhaul/props-before-fields.png) | [Sau](../images/graphics-overhaul/props-after-fields.png) |
| Cà phê vỉa hè | [Trước](../images/graphics-overhaul/props-before-cafe.png) | [Sau](../images/graphics-overhaul/props-after-cafe.png) |
| Đèn đường buổi tối | [Trước](../images/graphics-overhaul/props-before-night.png) | [Sau](../images/graphics-overhaul/props-after-night.png) |
| Hẻm Hoa Giấy lúc mưa | [Trước](../images/graphics-overhaul/props-before-rain.png) | [Sau](../images/graphics-overhaul/props-after-rain.png) |

### Kết quả kiểm thử Phase 05

- Godot 4.7.2 biên dịch 90 script, xác minh 15 chunk. Atlas đủ 128 khung có nội dung và nền trong suốt. Đã kiểm tra trực quan ảnh gameplay 640×360, gồm cảnh đêm, mưa và tương tác cạnh NPC.
- Đạt cùng 15 bộ như Phase 04, gồm kiểm tra di chuyển, streaming, tương tác và `save_v3`. Bộ `life_rpg` còn bốn lỗi cũ liên quan đến `lantern_night` và khôi phục tiến trình khi Continue. Giữ nguyên logic sự kiện và test. Một số lượt headless báo lỗi kho chứng chỉ Windows hoặc tài nguyên còn giữ khi thoát.
- Trong Editor nhấn F5, kiểm tra Output có `Outdoor world ready.` Đi qua bãi xe chợ, ngắm đèn lúc tối và đi sau cây đa gần cầu gỗ Xóm Vườn. Không cần chỉnh scene. Chụp lại với dữ liệu cô lập như Phase 03 và đối số `-- props-after`.

## Phase 06 · Bố cục chín Region

- Khu phố nối các khoảng trống giữa nhà bằng cổng hoa giấy, tường phơi đồ, xe máy và sân lát. Chợ có các cụm bạt theo mặt hàng, sọt và rãnh thoát nước. Trường học thêm hành lang tường vàng, cửa xanh, bảng tin và viền gạch sân.
- Công viên có sân trượt, ghế dưới đèn lồng và bồn hoa. Trung tâm có cụm quán và cờ trên quảng trường. Bến xe có ô đỗ, vạch đón khách, bảng giờ và hành lý.
- Cánh đồng có rãnh tưới, rơm, nông cụ và lúa lay theo gió. Ngoại ô có giàn rau, hàng rào và lối đá. Bờ sông có thuyền neo, bóng phản chiếu, cọc và dây dọc mép cầu.
- [Nguồn hình riêng](../../tools/block_source/districts.png) và [atlas](../../assets/block/districts.png) do `python -B tools/generate_districts.py` chuẩn hóa theo khu mẫu. Có 32 khung cảnh vật và 16 ô lúa. Lọc nearest, không mipmap. Dùng lại một số cây và sọt từ Phase 05.
- `scripts/area_manager.gd` gắn `scripts/district_scenery.gd` trước lớp mặt tiền. 255 vị trí trang trí tính theo gốc từng Region, chỉ vẽ ở phần bản đồ đã nạp gần camera. Không thêm vật cản, trigger, dữ liệu save hay thay đổi vị trí NPC. Lúa chỉ vẽ trên 342 ô ruộng không có lớp đường chồng lên.

### Đối chiếu gameplay

[Ảnh ghép trước ở trái, sau ở phải](../images/graphics-overhaul/district-comparison.png). Ảnh gốc 640×360 chụp theo cùng danh sách điểm, giờ và thời tiết trong `tools/capture_block.gd`.

| Góc chụp | Trước | Sau |
|---|---|---|
| Phố liền kề | [Trước](../images/graphics-overhaul/district-before-lane.png) | [Sau](../images/graphics-overhaul/district-after-lane.png) |
| Sân trà đá | [Trước](../images/graphics-overhaul/district-before-tea.png) | [Sau](../images/graphics-overhaul/district-after-tea.png) |
| Hẻm dân cư | [Trước](../images/graphics-overhaul/district-before-alley.png) | [Sau](../images/graphics-overhaul/district-after-alley.png) |
| Khu mẫu và lối sang trường | [Trước](../images/graphics-overhaul/district-before-home.png) | [Sau](../images/graphics-overhaul/district-after-home.png) |
| Chợ rau | [Trước](../images/graphics-overhaul/district-before-market.png) | [Sau](../images/graphics-overhaul/district-after-market.png) |
| Hàng cá | [Trước](../images/graphics-overhaul/district-before-fish.png) | [Sau](../images/graphics-overhaul/district-after-fish.png) |
| Hàng trái cây | [Trước](../images/graphics-overhaul/district-before-fruit.png) | [Sau](../images/graphics-overhaul/district-after-fruit.png) |
| Hành lang trường | [Trước](../images/graphics-overhaul/district-before-school.png) | [Sau](../images/graphics-overhaul/district-after-school.png) |
| Sân trường | [Trước](../images/graphics-overhaul/district-before-yard.png) | [Sau](../images/graphics-overhaul/district-after-yard.png) |
| Công viên | [Trước](../images/graphics-overhaul/district-before-park.png) | [Sau](../images/graphics-overhaul/district-after-park.png) |
| Sân chơi | [Trước](../images/graphics-overhaul/district-before-play.png) | [Sau](../images/graphics-overhaul/district-after-play.png) |
| Quảng trường | [Trước](../images/graphics-overhaul/district-before-plaza.png) | [Sau](../images/graphics-overhaul/district-after-plaza.png) |
| Dãy cửa tiệm | [Trước](../images/graphics-overhaul/district-before-shops.png) | [Sau](../images/graphics-overhaul/district-after-shops.png) |
| Bến xe | [Trước](../images/graphics-overhaul/district-before-bus.png) | [Sau](../images/graphics-overhaul/district-after-bus.png) |
| Bờ ruộng | [Trước](../images/graphics-overhaul/district-before-fields.png) | [Sau](../images/graphics-overhaul/district-after-fields.png) |
| Chòi canh | [Trước](../images/graphics-overhaul/district-before-farm.png) | [Sau](../images/graphics-overhaul/district-after-farm.png) |
| Vườn bên cầu | [Trước](../images/graphics-overhaul/district-before-orchard.png) | [Sau](../images/graphics-overhaul/district-after-orchard.png) |
| Sân nhà ngoại ô | [Trước](../images/graphics-overhaul/district-before-village.png) | [Sau](../images/graphics-overhaul/district-after-village.png) |
| Bến sông | [Trước](../images/graphics-overhaul/district-before-pier.png) | [Sau](../images/graphics-overhaul/district-after-pier.png) |
| Kè sông | [Trước](../images/graphics-overhaul/district-before-bank.png) | [Sau](../images/graphics-overhaul/district-after-bank.png) |
| Phố trong mưa | [Trước](../images/graphics-overhaul/district-before-rain.png) | [Sau](../images/graphics-overhaul/district-after-rain.png) |
| Công viên đêm | [Trước](../images/graphics-overhaul/district-before-night.png) | [Sau](../images/graphics-overhaul/district-after-night.png) |

### Kết quả kiểm thử Phase 06

- Godot 4.7.2 biên dịch 91 script và xác minh 15 chunk. `world_expansion` đi bộ qua lại 13 điểm nối. Đã kiểm tra [khung ruộng sau 0,75 giây](../images/graphics-overhaul/district-rice-motion.png) so với ảnh bờ ruộng, lúa chuyển động trong khi đường đất đứng yên.
- Đạt cùng 15 bộ như Phase 04 và 05, gồm streaming, tương tác và `save_v3`. Bốn lỗi cũ của `life_rpg` liên quan đến `lantern_night` và khôi phục tiến trình bằng Continue. Không sửa logic sự kiện hay thay test. Một số lượt headless báo lỗi kho chứng chỉ hoặc tài nguyên còn giữ khi thoát.
- Trong Editor nhấn F5, kiểm tra Output có `Outdoor world ready.` Đi từ khu phố qua chợ đến bến xe và kiểm tra mốc, lối đi, biển hiệu. Không cần chỉnh scene. Để chụp lại, dùng quy trình cô lập dữ liệu ở Phase 03 với đối số `-- district-after`.

## Phase 07 · Nội thất hai phòng

### Asset và tích hợp

- Vẽ mới bằng mã trong `tools/generate_interiors.py`, dùng Pillow của dự án. Chạy `python -B tools/generate_interiors.py` để dựng lại ba PNG. Căn theo Art Direction, ghi chú MELAN và ảnh mẫu nhà, tiệm ở Phase 01. Không có tệp MELAN gốc trong lượt này.
- [Nhà](../../assets/interiors/player_house.png) 384×240 có gạch hoa đất nung, cửa lá sách, chăn xanh, chiếu dệt, bàn trà, quạt và góc bếp. [Tiệm](../../assets/interiors/co_hoa_shop.png) 448×256 có gạch xanh nhạt, kệ gói treo, tủ mát, trái cây, cân đĩa và sổ bán hàng. Giữ hai Sprite2D nền, zoom 2× và giới hạn camera theo kích thước ảnh.
- [Bàn đèn và chậu cây](../../assets/interiors/house_upgrade.png) 50×48 dùng alpha, lọc nearest, không mipmap. `LampDesk` hiện sẵn trong nhà. `scripts/home_furnishings.gd` vẽ giá truyện, bàn PC và TV.

### Đối chiếu gameplay

[So sánh giường và quầy](../images/graphics-overhaul/rooms-comparison.png) · Cột trái là bản cũ, cột phải là bản mới. Chụp lúc 11 giờ ở cùng tọa độ với HUD bật. Đã dời quạt khỏi chân nhân vật khi mở tủ, hạ chồng bát bên giường, giảm tương phản nền và loại hàng gạch dư dưới chân tường. Từ cửa tiệm, HUD góc phải vẫn che một phần Cô Hoa như bản cũ. Đến quầy thấy rõ người bán và lời nhắc mua hàng.

| Góc máy | Trước | Sau |
|---|---|---|
| Nhà sau khi lắp bàn đèn | [Trước](../images/graphics-overhaul/rooms-before-home.png) | [Sau](../images/graphics-overhaul/rooms-after-home.png) |
| Nghỉ tại giường | [Trước](../images/graphics-overhaul/rooms-before-bed.png) | [Sau](../images/graphics-overhaul/rooms-after-bed.png) |
| Mở tủ đồ | [Trước](../images/graphics-overhaul/rooms-before-storage.png) | [Sau](../images/graphics-overhaul/rooms-after-storage.png) |
| Trang trí nhà | [Trước](../images/graphics-overhaul/rooms-before-upgrade.png) | [Sau](../images/graphics-overhaul/rooms-after-upgrade.png) |
| Ra khỏi nhà | [Trước](../images/graphics-overhaul/rooms-before-player_house-exit.png) | [Sau](../images/graphics-overhaul/rooms-after-player_house-exit.png) |
| Vào tiệm | [Trước](../images/graphics-overhaul/rooms-before-shop.png) | [Sau](../images/graphics-overhaul/rooms-after-shop.png) |
| Kệ hàng và tủ mát | [Trước](../images/graphics-overhaul/rooms-before-shelves.png) | [Sau](../images/graphics-overhaul/rooms-after-shelves.png) |
| Mua hàng | [Trước](../images/graphics-overhaul/rooms-before-counter.png) | [Sau](../images/graphics-overhaul/rooms-after-counter.png) |
| Ra khỏi tiệm | [Trước](../images/graphics-overhaul/rooms-before-co_hoa_shop-exit.png) | [Sau](../images/graphics-overhaul/rooms-after-co_hoa_shop-exit.png) |

### Kiểm tra trong Godot 4.7.2

- Nhấn F5 rồi E tại từng cửa. Kiểm tra giường, tủ, trang trí và lối ra. Tại quầy Cô Hoa, mua hàng rồi dùng Tiếp tục. Output có `Outdoor world ready.`, `Interior ready: player_house` hoặc `Interior ready: co_hoa_shop`, sau đó `Returned outdoors: neighborhood`. Không cần chỉnh scene.
- Dùng hồ sơ tạm và lệnh chụp Phase 03 với `-- rooms-after` để chụp lại. Giữ bộ `rooms-before` gốc. Công cụ `tools/capture_block.gd` dùng E qua cửa, kiểm tra vị trí đặt nhân vật, bật trạng thái nâng cấp trong hồ sơ tạm từ ảnh trang trí và ghép ảnh đối chiếu.

### Kết quả kiểm thử Phase 07

- Biên dịch 91 script không lỗi, xác minh 15 chunk. Đạt cùng 15 bộ như Phase 03. `interior` đạt cả lượt chạy lại sau khi sửa hình, gồm va chạm bàn, camera, mèo theo người, mua nước mắm, lưu và tiếp tục trong tiệm, trở về đúng cửa. `save_v3` đạt.
- Chạy `life_rpg` trên hồ sơ tạm trước khi thay hình và sau khi hoàn tất đều ghi nhận 4 lỗi. Hai kiểm tra chờ hội liên quan đến `lantern_night`, hai kiểm tra sau Continue liên quan đến quan hệ, uy tín và lịch sử hoạt động. Các kiểm tra tủ đồ và nâng cấp nhà đạt. Không sửa test hoặc logic sự kiện. Một số lượt headless báo lỗi đọc kho chứng chỉ Windows và còn tài nguyên khi thoát.

## Phase 08 · Ánh sáng

### Asset và tích hợp

- Đối chiếu năm ảnh MELAN với khu mẫu Phase 01. Ảnh 1 và 3 định hướng màu nắng trên tường kem và mái lạnh. Ảnh 2 và 5 cho thấy bóng đổ có hướng và cách giữ rõ nhân vật ở vùng tối. Ảnh 4 là chuẩn cho ánh sáng ấm ở giữa phòng, tối dần về góc.
- `tools/generate_lighting.py` vẽ mới bảy PNG trong [assets/lighting](../../assets/lighting). Bốn bản đồ 192×192 dùng alpha cho đèn đường, hiên, bếp và lồng đèn. Atlas 48×16 có ba kiểu chụp đèn. `area_street_details.gd` giữ tối đa chín PointLight2D, giảm cường độ khi đèn gần nhau. `street_weather.gd` lấy phản chiếu theo mẫu của đèn chiếu tới vũng nước.
- `world_clock.gd` điều chỉnh màu trời theo nắng và mưa. `neighborhood_block.gd`, `architecture.gd` và `district_scenery.gd` dùng chung độ dài bóng. Dây điện có bóng trên nền khu mẫu. Bóng đổ kéo dài lúc xế, nhạt khi mưa và sau hoàng hôn.
- `tools/generate_interiors.py` dựng lại hai nền bỏ vệt nắng cố định. `room_light.gdshader` đọc bản đồ nhà 384×240 và tiệm 448×256 theo từng pixel gốc. Kênh đỏ điều khiển nắng qua cửa, xanh lá cho ánh sáng trần, xanh lam cho kính, đèn bàn và tủ mát. `interior_room.gd` nhận đồng hồ và trạng thái hiện có từ `life_rpg.gd`. Bàn đèn chỉ hắt sáng khi đã nâng cấp. Không thêm trường save.
- Dựng lại bằng `python -B tools/generate_interiors.py` rồi `python -B tools/generate_lighting.py`. Godot nhập ảnh lossless, không mipmap. Giữ lọc nearest, zoom trong phòng và lớp HUD hiện có.

### Đối chiếu gameplay

[Ảnh so sánh](../images/graphics-overhaul/light-comparison.png) đặt bản cũ bên trái, bản mới bên phải. Đã sửa vùng cháy sáng trên nồi phở, nâng chụp đèn sát hiên và tách bóng cây, sách khỏi kính cửa sổ. Các cặp dùng cùng giờ, cường độ mưa và vị trí nhân vật. Người đi đường và hạt mưa có thể khác nhau.

| Góc máy | Trước | Sau |
|---|---|---|
| Nhà · 07:15 | [Trước](../images/graphics-overhaul/light-before-morning.png) | [Sau](../images/graphics-overhaul/light-after-morning.png) |
| Tiệm · 12:00 | [Trước](../images/graphics-overhaul/light-before-noon.png) | [Sau](../images/graphics-overhaul/light-after-noon.png) |
| Trường · 17:10 | [Trước](../images/graphics-overhaul/light-before-school.png) | [Sau](../images/graphics-overhaul/light-after-school.png) |
| Nhà · 17:40 | [Trước](../images/graphics-overhaul/light-before-dusk.png) | [Sau](../images/graphics-overhaul/light-after-dusk.png) |
| Đèn hiên · 20:10 | [Trước](../images/graphics-overhaul/light-before-porch.png) | [Sau](../images/graphics-overhaul/light-after-porch.png) |
| Tiệm · 20:30 | [Trước](../images/graphics-overhaul/light-before-night.png) | [Sau](../images/graphics-overhaul/light-after-night.png) |
| Tiệm trong mưa · 15:00 | [Trước](../images/graphics-overhaul/light-before-rain.png) | [Sau](../images/graphics-overhaul/light-after-rain.png) |
| Quầy phở trong mưa · 19:30 | [Trước](../images/graphics-overhaul/light-before-noodles.png) | [Sau](../images/graphics-overhaul/light-after-noodles.png) |
| Khu ăn uống · 18:50 | [Trước](../images/graphics-overhaul/light-before-market.png) | [Sau](../images/graphics-overhaul/light-after-market.png) |
| Cửa sổ · 11:00 | [Trước](../images/graphics-overhaul/light-before-window.png) | [Sau](../images/graphics-overhaul/light-after-window.png) |
| Nhà chưa lắp bàn đèn · 20:10 | [Trước](../images/graphics-overhaul/light-before-evening.png) | [Sau](../images/graphics-overhaul/light-after-evening.png) |
| Nhà đã lắp bàn đèn · 20:10 | [Trước](../images/graphics-overhaul/light-before-upgrade.png) | [Sau](../images/graphics-overhaul/light-after-upgrade.png) |
| Cửa ra khỏi nhà · 20:10 | [Trước](../images/graphics-overhaul/light-before-player_house-exit.png) | [Sau](../images/graphics-overhaul/light-after-player_house-exit.png) |
| Quầy đang mở · 11:00 | [Trước](../images/graphics-overhaul/light-before-counter.png) | [Sau](../images/graphics-overhaul/light-after-counter.png) |
| Quầy đã đóng · 20:10 | [Trước](../images/graphics-overhaul/light-before-late.png) | [Sau](../images/graphics-overhaul/light-after-late.png) |
| Tủ mát · 20:10 | [Trước](../images/graphics-overhaul/light-before-cooler.png) | [Sau](../images/graphics-overhaul/light-after-cooler.png) |
| Cửa ra khỏi tiệm · 20:10 | [Trước](../images/graphics-overhaul/light-before-co_hoa_shop-exit.png) | [Sau](../images/graphics-overhaul/light-after-co_hoa_shop-exit.png) |

### Kiểm tra trong Godot 4.7.2

- Nhấn F5, quan sát bóng cột và dây điện trước nhà lúc sáng và xế. Vào nhà sau 19 giờ, so sánh trước và sau khi lắp bàn đèn. Ghé tiệm kiểm tra tủ mát và lời nhắc E ở quầy. Output có `Outdoor world ready.`, `Interior ready: player_house`, `Interior ready: co_hoa_shop` và `Returned outdoors: neighborhood` khi ra phố. Không cần chỉnh scene.
- Để chụp lại, dùng hồ sơ cô lập và lệnh chụp ở Phase 03 với `-- light-after`. Giữ bộ `light-before`. `tools/capture_block.gd` dùng E qua hai cửa, đổi giờ trong phòng và bật nâng cấp trong hồ sơ tạm để đối chiếu tại cùng vị trí.

### Kết quả kiểm thử Phase 08

- Godot 4.7.2 biên dịch 91 script và xác minh đủ 15 chunk. Đạt cùng 15 bộ như Phase 07. `atmosphere` xác nhận giới hạn chín đèn, phản chiếu trước quán phở khi mưa, tắt hiệu ứng ngoài trời trong phòng và khôi phục khi Continue. `interior` và `save_v3` đạt. Đã xác minh đủ 17 cặp ảnh 640×360, ảnh ghép khớp sáu ảnh nguồn.
- `life_rpg` vẫn báo 4 lỗi đã ghi ở Phase 07 liên quan đến `lantern_night`, quan hệ và lịch sử sau Continue. Không sửa logic gameplay, test hoặc định dạng save. Một số lượt headless vẫn báo lỗi đọc kho chứng chỉ Windows và còn tài nguyên khi thoát.

## Phase 09 · Giao diện

### Thanh nhanh và cài đặt khi chơi · 25/12/2026

[Thanh nhanh và túi đồ trước, sau](../screenshots/hud/compare.png) · [Âm thanh và xác nhận về menu](../screenshots/hud/settings.png)

- Nhấn F5 và vào game. Dùng phím 1–4, chuột hoặc con lăn trên thanh nhanh. Phím I mở đủ 27 ô theo lưới 9×3. Chọn vật phẩm trong túi và nhấn F để dùng đồ ăn, thức uống. [Quy tắc tải ô cũ](../technical/SAVE_MIGRATION.md#chuyển-đổi-và-phục-hồi).
- [GameSettings](../../scripts/ui/game_settings.gd) thêm hai nút 24×24 ở góc dưới phải. Bánh răng, Esc hoặc Start mở cài đặt. Hai thanh trượt áp dụng mức 0–100% qua AudioManager, dùng chung `settings.cfg` với menu. Đồng hồ và điều khiển nhân vật tạm dừng khi mở hộp thoại. Nút nhà mở xác nhận lưu, mặc định chọn hủy. Dùng Esc hoặc B để đóng.
- Chạy `python -B tools/generate_interface.py` để tạo lại [bốn icon 16×16](../../assets/ui/neighborhood/hud_actions.png) trên atlas RGBA 64×16. Dùng nearest và giữ kích thước gốc. Chạy `godot --headless --path . --import` nếu cần nhập lại asset. Không cần đặt nút trong Editor.
- Đặt `APPDATA` và `MYHOMETOWN_BLOCK_TEST_ROOT` cùng trỏ vào thư mục tạm mới có tên bắt đầu bằng `block-test-`. Chạy `godot --path . --max-fps 60 --resolution 640x360 --script tests/hud_smoke.gd` với cửa sổ đồ họa. Thêm `-- before` khi chạy trên bản trước. Ảnh PNG nằm trong thư mục tạm. Output có `Outdoor world ready.` và `Interface captures complete. Failures: 0`.
- Godot 4.7.2 D3D12, AMD Radeon, cùng vị trí trước nhà. Trong 300 khung, FPS trung bình 59,94 → 59,26, P95 17,82 → 17,87 ms, draw calls cao nhất 391 → 374. Đã kiểm tra cửa sổ 1× và 2×, thao tác chuột, bàn phím và sự kiện tay cầm mô phỏng, dùng món thứ năm, lưu và Tiếp tục.

Biên dịch đạt 115/115 script. Đạt `hud`, `phase1`, `world_map`, `life_rpg`, `exploration`, `quest_slice`, `interior`, `save_migration` và `atmosphere`. Bộ `save_v3` vẫn báo lỗi cũ khi khôi phục vị trí và tư thế Cô Mai. Kiểm tra headless còn thông báo kho chứng chỉ Windows và hai tài nguyên khi thoát kiểm tra biên dịch.

### Bản giao diện ban đầu

[So sánh thanh đồ, hội thoại và túi đồ](../images/graphics-overhaul/ui-comparison.png) · Bên trái là giao diện cũ, bên phải là bản mới. Các ảnh giữ nguyên lưới pixel của viewport.

- `python -B tools/generate_interface.py` vẽ 21 PNG tại `assets/ui/neighborhood/`. Viền mận 1 px, giấy kem, gờ gỗ sáng phía trên trái và góc đồng theo bảng màu khu mẫu. `ui/themes/main_theme.tres` dùng khung chín phần để giữ nét ở nhiều kích thước. Nền menu lấy từ cảnh chơi khi ẩn HUD.
- Thanh đồ và túi đồ hiển thị biểu tượng 24×24, tách số ô và số lượng. Bảng tên đỏ và chữ nâu trên giấy sáng giúp phân biệt người nói với lời thoại. Các cửa sổ mua hàng, nhật ký, bản đồ và menu dùng chung màu chọn và đường viền.
- Chuyển phím tắt xuống dưới nhiệm vụ để thấy Cô Hoa ngay từ cửa. Hướng dẫn chuyển giữa bàn phím và tay cầm, kể cả trong nhật ký. Giữ nguyên ánh xạ phím, quy tắc tương tác và dữ liệu lưu.

| Màn hình | Trước | Sau |
|---|---|---|
| Menu chính | [Trước](../images/graphics-overhaul/ui-before-menu.png) | [Sau](../images/graphics-overhaul/ui-after-menu.png) |
| Cài đặt âm lượng | [Trước](../images/graphics-overhaul/ui-before-settings.png) | [Sau](../images/graphics-overhaul/ui-after-settings.png) |
| Trước nhà, túi trống | [Trước](../images/graphics-overhaul/ui-before-home.png) | [Sau](../images/graphics-overhaul/ui-after-home.png) |
| Thanh đồ nhanh | [Trước](../images/graphics-overhaul/ui-before-items.png) | [Sau](../images/graphics-overhaul/ui-after-items.png) |
| Túi đồ · bàn phím | [Trước](../images/graphics-overhaul/ui-before-inventory.png) | [Sau](../images/graphics-overhaul/ui-after-inventory.png) |
| Túi đồ · D-pad | [Trước](../images/graphics-overhaul/ui-before-pad.png) | [Sau](../images/graphics-overhaul/ui-after-pad.png) |
| Phím tay cầm | [Trước](../images/graphics-overhaul/ui-before-pad-hud.png) | [Sau](../images/graphics-overhaul/ui-after-pad-hud.png) |
| Nhật ký nhiệm vụ | [Trước](../images/graphics-overhaul/ui-before-journal.png) | [Sau](../images/graphics-overhaul/ui-after-journal.png) |
| Sổ tay khu phố | [Trước](../images/graphics-overhaul/ui-before-notebook.png) | [Sau](../images/graphics-overhaul/ui-after-notebook.png) |
| Sổ sinh hoạt | [Trước](../images/graphics-overhaul/ui-before-life.png) | [Sau](../images/graphics-overhaul/ui-after-life.png) |
| Bản đồ thế giới | [Trước](../images/graphics-overhaul/ui-before-map.png) | [Sau](../images/graphics-overhaul/ui-after-map.png) |
| Hội thoại Cô Lan | [Trước](../images/graphics-overhaul/ui-before-dialogue.png) | [Sau](../images/graphics-overhaul/ui-after-dialogue.png) |
| Vừa vào tiệm | [Trước](../images/graphics-overhaul/ui-before-door.png) | [Sau](../images/graphics-overhaul/ui-after-door.png) |
| Quầy Cô Hoa | [Trước](../images/graphics-overhaul/ui-before-counter.png) | [Sau](../images/graphics-overhaul/ui-after-counter.png) |
| Mua hàng | [Trước](../images/graphics-overhaul/ui-before-shop.png) | [Sau](../images/graphics-overhaul/ui-after-shop.png) |
| Ra phố ban đêm | [Trước](../images/graphics-overhaul/ui-before-night.png) | [Sau](../images/graphics-overhaul/ui-after-night.png) |

Kiểm tra thêm [đặt mốc](../images/graphics-overhaul/ui-after-waypoint.png), [nhật ký bằng LB](../images/graphics-overhaul/ui-after-pad-journal.png) và [túi đồ ở cửa sổ 2×](../images/graphics-overhaul/ui-after-inventory-2x.png). Cửa sổ 1280×720 vẫn lấy ảnh từ viewport 640×360. Tiền và vật phẩm minh họa chỉ có trong hồ sơ thử.

### Kiểm tra lại Phase 09

- Chạy F5 trong Godot 4.7.2, vào game, thử I, J, K, L, M và Esc, nói chuyện với Cô Lan rồi nhấn E ở cửa và quầy tạp hóa. Khi ra ngoài, Output lần lượt có `Outdoor world ready.`, `Interior ready: co_hoa_shop` và `Returned outdoors: neighborhood`. Không cần chỉnh scene trong Editor.
- Đặt `APPDATA` và `MYHOMETOWN_BLOCK_TEST_ROOT` cùng trỏ đến một thư mục tạm mới tên `block-test-<GUID>`. Dùng `godot --path . --audio-driver Dummy --resolution 640x360 --fixed-fps 60 --script tools/capture_ui.gd -- ui-after`. Mỗi lần chạy dùng hồ sơ riêng. Chỉ dùng `ui-backdrop` khi cần chụp lại nền menu và nhập lại PNG trong Godot.

### Kết quả kiểm thử Phase 09

- Godot 4.7.2 báo `Interface captures complete. Failures: 0`. Đã kiểm tra chuột, bàn phím, tín hiệu tay cầm mô phỏng, trả tiêu điểm khi đóng bảng, vào và ra khỏi tiệm. Ảnh ghép khớp sáu ảnh nguồn. Biên dịch đạt 92 script, xác minh đủ 15 chunk.
- Lượt cuối dùng `--headless --fixed-fps 60`, đạt 12/16 bộ gồm `world_chunks`, `entity_streaming`, `save_v3`, `phase1`, `living_world`, `main_story`, `festival_story`, `exploration`, `quest_catalog`, `world_map`, `interior` và `atmosphere`.
- Ở tốc độ hiện có 140 px/s khi đi và 196 px/s khi chạy, các mốc thời gian trong `chunk_streaming` (1 lỗi), `world_expansion` (2), `quest_slice` (4) và thao tác Shift trong `life_rpg` quá ngắn. Ví dụ, đoạn qua đường cần hơn 98 px trong 0,53 giây nhưng đi được khoảng 74 px.
- Chạy riêng bản sao tạm, giữ nguyên điều kiện kiểm tra đích, tăng thời gian đi theo tỷ lệ 200/140, giới hạn 170 lên 243 khung hình ở khúc cua và thời gian chạy từ 0,32 lên 0,46 giây. Ba bộ đường đi và thao tác Shift đều đạt. `life_rpg` từ 5 lỗi còn 4 lỗi như Phase 08 về `lantern_night`, quan hệ và lịch sử khi Continue. Không sửa tốc độ, test gốc hoặc định dạng save. Một số lượt headless báo lỗi đọc kho chứng chỉ Windows và tài nguyên còn giữ khi thoát.

## Phase 10 · Chuyển động môi trường

Ngày 22/12/2026, Godot 4.7.2 D3D12, viewport 640×360. Giữ nguyên cọc neo vẽ chung với thân thuyền. Bóng nước dịch 1–2 px theo gió và vị trí, dùng nhịp vẽ lại của lúa khi có thuyền trong vùng nạp. Không đổi va chạm. Giữ nguyên chuyển động lúa, hơi nóng và đèn đã có.

| Cảnh | Trước | Sau | Sau 0,8 giây |
|---|---|---|---|
| Bờ sông | [Gốc](../screenshots/graphics/motion-before-pier.png) | [Mới](../screenshots/graphics/motion-after-pier.png) | [Khung kế](../screenshots/graphics/later-pier.png) |
| Cánh đồng | [Gốc](../screenshots/graphics/motion-before-fields.png) | [Mới](../screenshots/graphics/motion-after-fields.png) | [Khung kế](../screenshots/graphics/later-fields.png) |
| Quán phở trong mưa | [Gốc](../screenshots/graphics/motion-before-noodles.png) | [Mới](../screenshots/graphics/motion-after-noodles.png) | [Khung kế](../screenshots/graphics/later-noodles.png) |

So sánh hai khung sau chỉnh sửa. Dưới thuyền có 959 pixel thay đổi tại (460,279) kích thước 86×17, mặt cầu (450,175) 70×25 không đổi. Lúa thay đổi 3.082 pixel, đường đất đứng yên. Quán phở có ánh đèn, mưa, hơi bếp và mèo di chuyển. Dùng hồ sơ riêng như Phase 09 với `--script tools/capture_block.gd -- motion-after`. Chế độ `motion-before` phải chạy trên bản trước thay đổi để lấy mốc gốc.

## Phase 11 · Kiểm tra tự động

- [x] Hồi quy gameplay, kiểm tra chunk và đối chiếu ba cảnh Phase 10.
- [x] Đo nhanh lễ hội ở ba tỷ lệ. Xem [kết quả](../festival/MID_AUTUMN_FESTIVAL_MASTER_PLAN.md).
- [x] Kiểm tra tính toàn vẹn 316 PNG và so tự động 123 cặp trước/sau cùng kích thước. Không có cặp trùng pixel.
- [ ] Đối chiếu toàn bộ ảnh ở tỷ lệ yêu cầu và đo dài hạn khi đi qua nhiều Region.

## Ranh giới giữa các khu · 25/12/2026

Đã thay nét thẳng và cọc đều nhau trên 19 đoạn phân cách. Trong các ảnh bên dưới, bên trái là bản gốc `b874fe1`, bên phải là bản mới. Mỗi khung giữ nguyên 640×360 pixel, gồm cả HUD.

| Ảnh đối chiếu | Các góc nhìn từ trên xuống |
|---|---|
| [Cánh đồng và Ngoại ô](../screenshots/dividers/fields.png) | Rừng cây xen gò đá phủ rêu phía trường, sườn đá cạnh vườn, đường ra đồng và vườn sau nhà |
| [Bờ sông và Chợ](../screenshots/dividers/river.png) | Lạch nước có lau và dừa, rào tre dưới rặng dừa, đường qua cổng chợ |
| [Công viên và Trường học](../screenshots/dividers/park.png) | Viền hoa và tán cây, phượng phía Trung tâm, rào cây gần nhà người chơi |
| [Khu phố và Bến xe](../screenshots/dividers/town.png) | Dải tre cạnh bến, góc giao ba khu, lối tắt Hẻm Hoa Giấy và đường phía đông trong mưa tối |

### Dựng lại

[Generator](../../tools/generate_dividers.py) lấy `perimeter` và `seams` từ chỉ mục chunk, vẽ gò đá, lạch, bụi thấp và rào tre, ghép cây ở tỷ lệ gốc từ [đạo cụ của dự án](../../assets/block/street_props.png). Chỉ dùng công cụ và hình trong dự án. [Atlas](../../assets/block/dividers.png) RGBA 2048×1144, 695.234 byte trên đĩa, khoảng 8,94 MiB nếu giải nén RGBA8. Lọc nearest, không mipmap. Tám cột rộng 96 px có trục x = 48. Mười một hàng cao 104 px có chân y = 92. Từng nhóm xếp theo x rồi y thế giới.

[AreaManager](../../scripts/area_manager.gd) vẽ các dải tĩnh sau nhân vật trên node `SeamFences`. Hai đầu mỗi dải bỏ 1 px chồng khớp của hình va chạm. Cây, nước và bóng có thể nhô ra hai bên đường biên. Chỉ `OutdoorPerimeter` chặn đường tại trục cũ. Không thêm va chạm theo từng cây hay đổi nước trên minimap. Nếu thay vị trí khu hoặc lối qua, kiểm tra lại lựa chọn địa hình trong `habitat()` sau khi dựng chunk.

1. Chạy `python -B tools/generate_dividers.py`, sau đó `godot --headless --path . --import`. Không cần chỉnh scene. Dùng `python -B tools/generate_dividers.py --check` để so từng pixel và kiểm tra độ phủ dọc trục.
2. Nhấn F5, đi qua cổng chợ trên đường phía bắc rồi thử đi về phía đông trên đường phía nam. Đường phía nam vẫn bị chặn. Kiểm tra thêm lối tắt Hẻm Hoa Giấy và lạch nước ở phía đông Ngoại ô.
3. Để chụp lại, trỏ `APPDATA` và `MYHOMETOWN_BLOCK_TEST_ROOT` tới cùng thư mục tạm mới bắt đầu bằng `block-test-`. Chạy `godot --path . --resolution 640x360 --fixed-fps 60 --script tests/divider_capture.gd -- after`. Ảnh nằm trong thư mục tạm. Dùng `before` với cùng script trên bản gốc. Để đo, dùng hồ sơ mới, thay `--fixed-fps 60` bằng `--max-fps 60` và `after` bằng `bench`.

### Kiểm tra trên Godot 4.7.2

Log khởi động có `Outdoor world ready.`. [Kiểm thử thế giới](../../tests/world_expansion_smoke.gd) theo hồ sơ Phase 9 trong [AGENTS.md](../../AGENTS.md) cho `Closed divider cells checked: 382` và `Phase 9 smoke complete. Failures: 0`. Đã dò thân va chạm ở tâm từng đoạn 32 px, đi cả hai chiều qua 13 lối nối, kiểm tra đường phía nam bằng Phase 1 và xác nhận 15 chunk khớp.

Đạt 16/18 bộ smoke. Hai lỗi cũng tái hiện khi dùng lại mã gốc `b874fe1` với hồ sơ tạm riêng. `living_world` báo chim chưa bay lại sau mưa. `save_v3` báo vị trí hoặc tư thế Cô Mai sau khi tải. `save_migration`, nhiệm vụ chính, lễ hội và các kiểm thử chuyển khu đều đạt. Godot headless vẫn báo lỗi đọc kho chứng chỉ Windows đã ghi trước đó.

Đo D3D12 Forward+ trên AMD Radeon, 14 điểm đứng, chờ 0,4 giây rồi lấy 60 khung mỗi điểm, giới hạn 60 FPS. Đây là lượt đo ngắn, chưa đo phiên dài hoặc lúc dịch chuyển.

| Lượt | FPS trung bình | P95 thời gian khung | Khung trên 33,33 ms | Draw calls cao nhất | Bộ nhớ tĩnh cao nhất |
|---|---:|---:|---:|---:|---:|
| Trước | 59,80 | 21,19 ms | 6/840 | 1.565 | 125,92 MiB |
| Sau | 59,95 | 21,22 ms | 2/840 | 498 | 125,37 MiB |

## Sinh vật đồng ruộng · 25/12/2026

[Ảnh động 4×](../screenshots/wildlife/motion.gif) ghép ba vùng cắt từ gameplay. [Ruộng lúa](../screenshots/wildlife/fields.png) và [bãi cỏ, mưa tối, phố](../screenshots/wildlife/meadow.png) có sáu cặp ảnh 640×360, bên trái trước, bên phải sau. Động vật và thời tiết trong nền có thể khác pha.

[Generator local](../../tools/generate_field_insects.py) vẽ trực tiếp [atlas 64×60](../../assets/characters/field_insects.png) với 17 màu kể cả trong suốt, nearest, không mipmap. Năm hàng lần lượt là bướm vàng, bướm hồng, chuồn chuồn xanh, chuồn chuồn đỏ và ếch xanh. Mỗi hàng bốn khung 16×12, neo tại (8, 10). Hình rộng 11–13 px. Bóng nằm sát mặt đất, đỉnh cú nhảy cao 9 px. [StreetLife](../../scripts/street_life.gd) cập nhật một lớp vẽ chung dưới nhân vật. Xem [vị trí và điều kiện](../gameplay/LIVING_WORLD.md#bướm-chuồn-chuồn-và-ếch).

Chạy `python -B tools/generate_field_insects.py`, `godot --headless --path . --import` rồi `python -B tools/generate_field_insects.py --check`. Không cần sửa scene. Nhấn F5, đến bãi cỏ gần Cầu gỗ Xóm Vườn vào ban ngày và đứng khoảng 3 giây. Output có `Outdoor world ready.`. Dùng [kiểm thử Phase 8](../../tests/living_world_smoke.gd) với hồ sơ tạm theo AGENTS.md, chờ `Phase 8 smoke complete. Failures: 0`.

Để chụp, dùng hồ sơ `block-test-` như mục ranh giới và thêm `fields` cuối lệnh, ví dụ `godot --path . --resolution 640x360 --fixed-fps 60 --script tests/divider_capture.gd -- after fields`. Chế độ `before fields` dùng trên bản trước khi tích hợp. Dùng `--max-fps 60` thay cho `--fixed-fps 60` và `-- bench fields` để đo.

Godot 4.7.2 D3D12, sáu điểm, chờ 2,4 giây rồi đo 120 khung mỗi điểm. Lượt ngắn đạt 59,94 → 59,93 FPS, P95 19,72 → 19,28 ms, cả hai lượt đều 0/720 khung trên 33,33 ms. Draw calls cao nhất 388 → 396, bộ nhớ tĩnh cao nhất 122,05 → 122,14 MiB.

112 script biên dịch, 0 lỗi. Đạt `living_world`, `phase1`, `world_expansion`, `entity_streaming`, `chunk_streaming`, `atmosphere`, `interior`, `quest_slice` và `save_migration`. `save_v3` còn lỗi Cô Mai đã tái hiện trên bản gốc. Headless vẫn báo kho chứng chỉ Windows và hai tài nguyên khi thoát kiểm tra biên dịch.

## Đèn đường và hộp đèn · 25/12/2026

15 cặp ảnh gameplay 640×360, trước bên trái và sau bên phải. [Khu phố và đối chứng ban ngày](../screenshots/electric/street.png) · [Chợ, hiệu sách và quán phở khi mưa](../screenshots/electric/stores.png) · [Bến xe, quảng trường, trường học và công viên](../screenshots/electric/public.png) · [Bờ sông, ngoại ô và cánh đồng](../screenshots/electric/outskirts.png).

- [Dữ liệu từng khu](../../data/world/atmosphere.json) lưu tọa độ chân đèn theo pixel cục bộ. Có 26 cột chụp đồng `post` và 12 cột cầu kính `globe`. [StreetProps](../../scripts/street_props.gd) căn lại tâm sáng theo chụp đèn có sẵn. Tất cả chỉ là hình ảnh, không sinh vật cản.
- [ElectricLighting](../../scripts/electric_lighting.gd) vẽ quầng kính và viền hộp đèn màu hổ phách, xanh ngọc cho 16 biển hiệu. Chữ lấy từ Label gốc. Biển chỉ đường giữ nguyên. [AreaStreetDetails](../../scripts/area_street_details.gd) điều khiển ánh sáng từ 17:15 đến 18:45 và tắt dần từ 05:20 đến 06:30. Khi mưa lớn ban ngày, cột đèn có thể sáng tới 38%, hộp đèn vẫn tắt. Nguồn chiếu xuống nền dùng chung tối đa 9 PointLight2D, ưu tiên đèn lễ hội.
- Chạy `python -B tools/generate_lighting.py` rồi `godot --headless --path . --import` để tạo lại năm PNG trong `assets/lighting/`. Không cần đặt node bằng tay. Nhấn F5, vào game, kiểm tra Output có `Outdoor world ready.` và ghé Bến xe lúc 20:30. [Kiểm thử ánh sáng](../../tests/atmosphere_smoke.gd) kiểm tra trưa, chạng vạng, đêm, sáng hôm sau và phản chiếu. Kết quả mong đợi là `Atmosphere smoke complete. Failures: 0`.

Đặt `APPDATA` và `MYHOMETOWN_BLOCK_TEST_ROOT` cùng trỏ đến một thư mục tạm mới có tên bắt đầu bằng `block-test-`. Dùng `godot --path . --resolution 640x360 --fixed-fps 60 --script tests/divider_capture.gd -- after lights`. Tham số `before lights` đặt tên ảnh trên bản cũ, `after posts` chụp riêng 38 chân cột ban ngày. Để đo, đổi sang `--max-fps 60` và `-- bench lights`.

Godot 4.7.2, D3D12 AMD Radeon, chờ 0,4 giây tại mỗi điểm rồi lấy 60 khung. Trên 900 khung, FPS trung bình 59,93 → 59,79, P95 22,23 → 21,93 ms, số khung trên 33,33 ms tăng từ 4 lên 6. Draw calls cao nhất 385 → 410, bộ nhớ tĩnh cao nhất 125,89 → 126,36 MiB. Ở Bến xe, độ sáng trung bình dải ảnh từ hàng 80 đến 309 lúc 20:30 tăng từ 74,14 lên 92,27 trên thang xám 255. Số đo chỉ đại diện cho góc chụp này.

Biên dịch đạt 113/113 script, xác minh đủ 15 chunk. Đạt `atmosphere`, `world_expansion`, `phase1`, `living_world`, `interior`, `quest_slice`, `festival_story`, `festival_party` và `save_migration`. `save_v3` còn một lỗi khôi phục vị trí và tư thế Cô Mai đã tái hiện trên bản gốc. Headless vẫn báo kho chứng chỉ Windows và hai tài nguyên khi thoát bài kiểm tra biên dịch.
