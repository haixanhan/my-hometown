# Kế hoạch sprite ba tiểu thương ở chợ

Đã tích hợp vào Một Góc Phố Nhỏ · Godot 4.7.2 · topdown4. Mục tiêu là nhận ra từng người ở 640×360 khi quầy che nửa thân dưới.

## Bản đang dùng

[Xem ba tiểu thương](../../pixel_chars/cho/lineup.png) · [Động tác tại sạp](../../pixel_chars/cho/market.gif) · [Bốn hướng](../../pixel_chars/cho/directions.gif)

Chạy `node pixel_chars/cho/build.cjs` từ gốc dự án để tạo lại PNG, GIF và SpriteFrames trong [pixel_chars/cho](../../pixel_chars/cho/). Mã dùng bảng màu và bộ xuất của [nhân vật chính](../../pixel_chars/pho_nho/pilot.cjs). Vẽ trực tiếp ở 40×40 theo tỉ lệ cozy_48 để không cần co ảnh. Các tài nguyên cư dân cũ vẫn tồn tại độc lập. Scene chợ, danh sách ID và khách mời trong truyện trỏ tới bộ mới.

Hai cân nhỏ là Sprite2D riêng tại vị trí sạp gốc, không có va chạm. Khi cân hàng, kim đổi vị trí ở khung 3 và 4. Nhân vật vẫy khi khách bước vào phạm vi trong lúc rảnh và đang làm việc. Nhấn E có thể ngắt cử chỉ ngay. NPC không có bộ cử chỉ mới tiếp tục dùng các tư thế cũ.

Trong Godot nhấn F5 rồi tới chợ. Thử ở 07:00, 12:20 và 14:00. Bài thử [Phase 8](../../tests/living_world_smoke.gd) kiểm tra cả ba NPC, hai động tác nghề, kim cân, hội thoại và nghỉ trưa. [Phase 4](../../tests/entity_streaming_smoke.gd) kiểm tra dỡ và tải lại Cô Mai. [F5](../../tests/festival_party_smoke.gd) kiểm tra Đêm Rằm. Không cần gán tài nguyên trong Editor.

Các phần dưới lưu phương án thiết kế ban đầu. Đường dẫn xuất và kích thước làm việc thực tế theo mục trên.

## Nhận diện

Lấy hai màu đầu mỗi dòng từ [trình tạo cư dân](../../tools/generate_residents.py) đang dùng. Màu thứ ba lấy từ [bảng màu nhân vật](character_palette.md) làm điểm nhấn. Dùng viền chung #29353B dày 1 px, ánh sáng từ trên trái, mắt 1×2 px và ba sắc độ mỗi chất liệu. Giữ mốc bàn chân của sprite cũ khi đứng và làm việc.

| Nhân vật | Màu áo · bóng · nhấn | Trang phục và dáng khi nhìn từ xa |
|---|---|---|
| Cô Mai · rau | #9EAE45 · #386452 · #D4B471 | Nón lá vành rộng, áo bà ba xanh non, quần sẫm. Hơi nghiêng về phía khách, khuỷu tay mở rộng. Dùng lá xanh đậm để bó rau nổi trên áo. |
| Chú Bảy · cá | #4390A3 · #273E5B · #729C9A | Mũ lưỡi trai, áo xanh biển xắn tay, tạp dề chống nước, ủng thấp. Hai chân đứng rộng, vai ngang, quay đầu trước khi xoay thân. |
| Cô Hạnh · thịt | #E3877D · #993D53 · #D8B789 | Tóc buộc cao, áo hoa nhỏ màu san hô, tạp dề mận và khăn màu be. Đứng thẳng, dồn trọng tâm sang một chân, tay thu sát thân. |

Đối chiếu [dữ liệu chợ](../../data/areas/cho.json) trước khi đặt đạo cụ. Giữ nguyên tên, lời thoại và mặt hàng. Không thêm thao tác mua bán hay trừ vật phẩm.

## Dựng chuyển động

Mỗi hàng dưới mô tả bốn tư thế chính. Với đoạn 8 khung, thêm tư thế chuyển giữa các mốc và dành thêm thời gian ở lúc đặt vật xuống hoặc đọc cân. Mở và kết thúc cùng mốc chân để nối về đứng yên.

| Sạp | `work` · 8 khung | `work_alt` · 8 khung |
|---|---|---|
| Cô Mai | Cúi chọn rau → nâng bó rau → đưa về phía khách → thu tay | Gom lá → chỉnh gốc → buộc dây → đặt xuống rổ |
| Chú Bảy | Nâng rổ cá → đặt lên cân → cúi đọc kim → nhấc rổ về | Cầm cá → nghiêng cho khách xem → đặt lên khay → lau tay |
| Cô Hạnh | Đưa gói thịt lên cân → buông tay → nhìn kim → giao gói | Trải giấy → gấp mép → kéo dây → khép gói |

Cân là đạo cụ cố định của quầy. Kiểm tra vị trí mặt cân với từng sạp trước khi duyệt. Nếu không có cân đúng tầm tay, đề xuất một đạo cụ tách lớp trong bản thử. Không vẽ cân hoặc bàn vào từng khung hay đổi va chạm. Khi NPC rời sạp, dừng động tác nghề để tránh cầm nhầm đạo cụ.

| Cử chỉ chung | Mẫu có sẵn | Biến thể cá nhân |
|---|---|---|
| Vẫy tay | `uni_wave_beckon` | Cô Mai vẫy ngang vai dưới vành nón. Chú Bảy nâng bàn tay cao. Cô Hạnh vẫy ngắn bằng cổ tay. |
| Trò chuyện | `uni_chat` | Cô Mai xòe tay giới thiệu. Chú Bảy gật đầu. Cô Hạnh nghiêng đầu và giơ nhẹ tay. |
| Nghỉ | `uni_stretch_yawn` và dáng idle | Cô Mai quạt bằng nón. Chú Bảy thả vai, chỉnh mũ. Cô Hạnh lau trán bằng khăn. Giữ tư thế đứng vì vị trí nghỉ có thể không có ghế. |

## Tái sử dụng mẫu NB3

1. Lấy ba sprite đang dùng trong `assets/characters/residents/` làm chuẩn nhận diện. So chiều cao với [nhân vật chính](../../pixel_chars/pho_nho/player_40.png). Dùng [mẫu cozy_48](../../.agents/skills/nb3-pixel-character-craft/starters/cozy_48/jp_urban_starter.png) cho tỉ lệ và nét mặt.
2. Dùng [mannequin topdown4](../../.agents/skills/nb3-pixel-character-craft/mannequins/cozy_48/topdown4/) cho đứng và đi. Chọn lại sáu pha đi sao cho hai chân tiếp đất cách nhau ba khung. Vẽ trên ô 48×48 với vùng an toàn 40×40 ở giữa. Chỉ cắt 4 px mỗi cạnh sau khi kiểm tra vành nón, tóc, ngón tay và vật cầm.
3. [Danh mục hành động](../../.agents/skills/nb3-pixel-character-craft/mannequins/actions/ACTIONS_CATALOG.json) dùng `studio_64` góc chéo. Dùng nhịp vai, khuỷu và cổ tay làm tham chiếu rồi vẽ lại theo bốn hướng chính. Bán rau và cân hàng cần tư thế riêng. Có thể mượn động tác nâng hai tay từ `uni_eat_bowl`, thay đổi điểm dừng ở mặt cân.
4. Ưu tiên công cụ cục bộ. Tách đầu, trang phục, tay và đạo cụ khi dựng. Làm S, E, N trước. Lật E thành W rồi sửa tay thuận, dây tạp dề, bóng và tóc. Hướng N chỉ thấy phía sau. Đặt sản phẩm thử tại `pixel_chars/cho/{co_mai,chu_bay,co_hanh}/`, giữ thư mục skill nguyên vẹn.

## Sprite sheet và SpriteFrames đề xuất

Mỗi người một PNG trong suốt 320×480, ô 40×40, 8 cột × 12 hàng. Dùng Nearest, tỉ lệ 1×. Đánh số từ 0. Trong mỗi nhóm bốn hướng, dùng thứ tự down, left, right, up. Hàng ghép hai động tác dùng hai đoạn AtlasTexture riêng.

| Hàng | Cột 0–3 | Cột 4–7 | Nhịp |
|---|---|---|---|
| 0–3 | Cột 0–1 đứng, 2–3 bắt đầu bước | Bốn khung đi còn lại | `idle_*` giữ 2,5 s và chớp 0,16 s. `walk_*` 6 khung, 7,5 FPS |
| 4 | `work` | tiếp `work` | 5,5 FPS, phát một lần |
| 5 | `work_alt` | tiếp `work_alt` | 5,5 FPS, phát một lần |
| 6–9 | `wave_*` | `talk_*` | 6 FPS một lần và 4 FPS lặp |
| 10 | `rest_down` | `rest_left` | 2 FPS lặp |
| 11 | `rest_right` | `rest_up` | 2 FPS lặp |

Mỗi người có 22 đoạn, 96 ô. Tổng cộng 66 đoạn, 288 ô cho ba người. Giữ hai động tác nghề quay về quầy như cơ chế hiện tại. Năm nhóm đứng, đi, vẫy, nói và nghỉ có đủ bốn hướng. Khi tính thời lượng làm việc, giữ trọng số khung đầu và cuối giống `work` hiện tại.

## Trình tự và điều kiện nghiệm thu

1. **Duyệt nhận diện.** Trình ba dáng đứng S cạnh nhau, cạnh nhân vật chính và trên nền chợ thật. Thử che nửa dưới. Nếu chưa phân biệt được qua mũ, tóc và vai thì sửa dáng trước khi thêm chi tiết.
2. **Duyệt động tác S.** Trình một vòng nghề cho mỗi sạp, kèm tư thế chào chung. Chỉ dựng hàng loạt sau khi người dùng duyệt ngoại hình và hướng S. Kiểm tra bàn tay chạm bó rau hoặc đĩa cân đúng lúc, không xuyên mặt quầy.
3. **Xuất và kiểm tra.** Kiểm tra đủ 22 tên mỗi người, 96 ô, không mất pixel, không trượt chân, không đổi tay giữa hai hướng. Xem thử bằng AnimatedSprite2D trong cảnh riêng. Dùng kích thước thật và phóng 3× để tìm lỗi viền.
4. **Tích hợp sau khi duyệt.** [Ba người dùng chung scene](../../scenes/interactables/market_vendor.tscn). Giữ ánh xạ ID trong [market_vendor.gd](../../scripts/market_vendor.gd). Khi đưa vào dự án, cập nhật trình tạo và tài nguyên theo đường dẫn cũ để [cảnh truyện](../../scripts/main_story_point.gd) cũng nhận đúng Cô Mai và Chú Bảy. Kiểm tra lại ảnh nhóm và người đánh trống.
5. **Chọn động tác.** [npc_performance.gd](../../scripts/npc_performance.gd) đã luân phiên `work` và `work_alt`. Đề xuất phát `wave_*` một lần khi người chơi tới gần trong giờ bán, không chặn E. Khi hội thoại mở, ưu tiên `talk_*` quay về người chơi, sau đó tiếp tục đúng lịch. Đi bộ ưu tiên hơn hoạt cảnh nghỉ hoặc làm việc. Chỉ dùng clip mới nếu NPC có clip đó. Không thêm tên mới vào trường lưu `next_work_pose`.
6. **Kiểm thử Godot 4.7.2.** Theo [lịch chợ](../../data/world/daily_routines.json), xem cả ba làm việc lúc 07:00, nghỉ lúc 12:20 và trở lại lúc 14:00. Thử trời mưa với Chú Bảy và Cô Hạnh. Kiểm tra E giữa động tác, mở và đóng hội thoại, rời khu chợ rồi quay lại, tải bản lưu cũ và mới. Xác nhận không đổi vùng tương tác 32 px, lịch, UI hay lời thoại. Chạy các bộ Phase 4 và Phase 8 bằng thư mục dữ liệu tạm, yêu cầu `Failures: 0` và không có lỗi thiếu animation.
