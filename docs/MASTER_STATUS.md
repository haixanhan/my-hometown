# Một Góc Phố Nhỏ · Trạng thái dự án

## EXECUTION STATE

- Current Phase · Cốt truyện 11, đồ họa 11, lễ hội F6. Chờ nghiệm thu trực tiếp.
- Last Completed · Đồ họa 10, sửa ba bộ hồi quy và dọn âm thanh trong sáu bộ kiểm thử. Cảnh Đêm Rằm của kế hoạch 120 phút đã có trước đợt rà soát.
- Next Task · Đọc [quy trình đo](planning/MYHOMETOWN_120_MIN_PLAN.md#7-cách-đo-thời-lượng) và [F6](festival/MID_AUTUMN_FESTIVAL_MASTER_PLAN.md). Ghi lượt chơi đầu tiên khi có người tham gia.
- Checkpoint · 22/12/2026. Chưa phát hiện lỗi P0 trong các ca đã chạy. Chưa nghiệm thu phát hành.

## Khám phá nhiệm vụ · 24/12/2026

- Kiểm kê · 8 NPC theo lịch ở 2 khu. Đã lưu danh mục ban đầu, tọa độ runtime và lưới đi bộ 8 px bằng `tests/exploration_walk.gd` trong hồ sơ riêng.

- Thiết kế và triển khai · Bác Tư trông cổng Công viên, Bà Sáu ở phía đông sân, Cô Hạnh về dãy hàng khô. Thêm sáu người chỉ đường, bốn ghi chép K. Giữ nguyên ID bước, điều kiện lựa chọn và sân hội. Đã tạo lại 15 chunk. Lượt đo đầu bị thay đổi chỉ mục giữa chừng, đã loại và đo lại bằng bản sao tách biệt.

## Project Overview

RPG đời sống Việt Nam, Godot 4.7.2, 640×360. [Menu](../MainMenu.tscn) mở [gameplay](../scenes/neighborhood_gameplay.tscn). Chín khu dùng chung 13 lối nối và 15 chunk. Save ngoài v3, dữ liệu truyện v5 và lễ hội v3.

## Phase Progress

| Module | Phase | Status | Progress | Next Task | Source |
|---|---|---|---|---|---|
| Thế giới mở | 0–10 | Tích hợp | 15/15 chunk | Chạy Profiler khi đi xa | [Kế hoạch](world/OPEN_WORLD_MASTER_PLAN.md.txt) |
| Khám phá | 1–5 | Đã triển khai | 5 giai đoạn có báo cáo | Xem lại ảnh HUD | [World Art](world/WORLD_ART_EXPLORATION_MASTER_PLAN.md) |
| NPC và đời sống | 4, 8, 10 | Đạt smoke | — | Theo dõi phiên dài | [NPC](gameplay/NPC_LIFECYCLE.md) · [Lịch](gameplay/LIVING_WORLD.md) · [Đời sống](gameplay/LIFE_RPG.md) |
| Nhiệm vụ | Vertical Slice | Tích hợp | 15/15 Q và 3 nhiệm vụ gốc | Giữ hồi quy | [Roadmap](quests/QUEST_ROADMAP.md) |
| Cốt truyện | 11 | Hậu tiệc đã tích hợp | 12/12 nhiệm vụ, 0 lượt đo thật | Chơi mới và Tiếp tục | [120 phút](planning/MYHOMETOWN_120_MIN_PLAN.md) |
| Đêm Rằm | F6 | Đạt tự động | 6/6 đoạn cảnh | Kiểm tra HUD khi xem lại | [Lễ hội](festival/MID_AUTUMN_FESTIVAL_MASTER_PLAN.md) |
| Đồ họa | 11 | Đang nghiệm thu | 10/11 mục đã đánh dấu | So ảnh, đo phiên dài | [Đồ họa](graphics/GRAPHICS_OVERHAUL_MASTER_PLAN.md) |
| UI và bản đồ | 09, 7 | Tích hợp | — | Chơi tay ba tỷ lệ | [Bản đồ](ui/WORLD_MAP.md) |
| Save | v3 | Đạt smoke | — | Giữ fixture cũ | [Migration](technical/SAVE_MIGRATION.md) |

## Dấu giao nhiệm vụ · 24/12/2026

Trong **Cài đặt → Dấu giao nhiệm vụ**, chọn Tất cả NPC có nhiệm vụ mới (mặc định), Chỉ ở gần (80 px thế giới) hoặc Tắt. Cài đặt cũ Chỉ nhiệm vụ tương đương Tất cả. Lựa chọn nằm trong `user://settings.cfg`, mục `ui/interaction_markers`, độc lập với save v3. Phím E và bong bóng hội thoại giữ nguyên.

[InteractionMarker](../scripts/ui/interaction_marker.gd) chỉ đánh dấu NPC đang có ít nhất một nhiệm vụ có thể nhận. Kiểm tra điều kiện mở, giờ nhận việc và chỗ trống cho vật phẩm được cấp. Khi đã nhận hết việc, dấu biến mất, kể cả khi cần quay lại trả nhiệm vụ. [MarkerArt](../scripts/ui/marker_art.gd) tạo dấu 7×11 px và 8×12 px cho nhiệm vụ chính, cách đầu 1–3 px. Khóa điều khiển và hội thoại ẩn cả lớp.

Chạy [marker_capture.gd](../tests/marker_capture.gd) bằng Godot 4.7.2 có cửa sổ với `APPDATA` và `MYHOMETOWN_BLOCK_TEST_ROOT` cùng trỏ tới thư mục tạm mới có tiền tố `block-test-`. Kiểm tra dòng `Marker checks complete.` và ảnh trong `.godot/markers/`. Cảnh lễ hội dùng bố cục ban đêm của chế độ xem thử. Dòng `Window capture` xác nhận ảnh cửa sổ 1280×720, còn `Viewport 2x` báo ảnh phóng từ viewport khi cửa sổ không khả dụng.

[Ảnh kiểm tra](screenshots/markers/) · [Trước](screenshots/markers/before.png) · [Sau](screenshots/markers/street1.png) · [Cận cảnh](screenshots/markers/closeup.png)

## Documentation Index

Bảng trên trỏ tới kế hoạch đang dùng. Tài liệu bổ trợ gồm

- [Dữ liệu thế giới](technical/WORLD_DATA_FORMAT.md), [khu mở rộng](world/WORLD_EXPANSION.md), [nội thất](world/INTERIORS.md).
- [Chỉ đạo mỹ thuật](graphics/ART_DIRECTION.md), [kiểm kê](graphics/ASSET_AUDIT.md), [màu nhân vật](graphics/character_palette.md), [màu tile](graphics/vietnam_neighborhood_palette.md), [atlas](graphics/vietnam_neighborhood_atlas_map.md).
- [Đối chiếu hình ảnh](testing/WORLD_VISUAL_IMPROVEMENTS.md), [báo cáo lễ hội](FESTIVAL_VISUAL_REPORT.html), [hướng dẫn chạy từng phase](../AGENTS.md).
- [Bản hai giờ cũ](archive/TWO_HOUR_GAMEPLAY_MASTER_PLAN.md) giữ lịch sử. Không khởi động lại nhánh chọn hai chủ đề, quầy ngày 3 hoặc chỉ dẫn bắt đầu Phase 0. Không có quyết định hủy riêng nào khác được xác nhận.

## Completed Tasks

- Tổ chức 21 tài liệu, sửa liên kết và đích xuất tài liệu atlas. Tệp mẫu cũ được giữ theo kiểm kê. [Danh mục vật phẩm](../scripts/item_database.gd) dùng icon PNG.
- Sửa kiểm thử đường vòng nhà sách, đường vào chợ và chạy nhanh theo tốc độ hiện hành. Kiểm tra khôi phục phần thưởng quầy cũ qua Tiếp tục.
- Thêm chuyển động phản chiếu thuyền theo gió. [Trước](screenshots/graphics/motion-before-pier.png) · [Sau](screenshots/graphics/motion-after-pier.png) · [Sau 0,8 giây](screenshots/graphics/later-pier.png).

## In Progress

P2 và P3 đã kiểm tra hậu tiệc, lưu, tải lại chunk và thưởng một lần. P4 và P5 đã kiểm tra chuyển động tại ba điểm và đo ngắn 1×/2×/3×. Các bước nghiệm thu dưới đây vẫn mở.

## Pending Tasks

- [ ] P2 · Chơi mới, ghé việc phụ và Tiếp tục giữa truyện. Ghi theo chương, mục tiêu 3–5 người chơi lần đầu.
- [ ] P3 · Kiểm tra bằng tay cả ba tỷ lệ khi xem lại và trả điều khiển.
- [ ] P4–P5 · Đối chiếu toàn bộ ảnh, đo FPS, khung chậm, bộ nhớ và số node xuyên khu trong phiên dài.

## Implemented But Unverified

Chưa xác minh thời lượng tự nhiên, độ dễ đọc khi chơi tay và độ ổn định dài hạn. [Kịch bản đi bộ cũ](../tests/story_walk.gd) còn kiểm tra lựa chọn theme và số dư trước Đêm Rằm. Không dùng số liệu đó cho bản mới. Smoke cảnh tiệc dùng dữ liệu chuẩn bị sẵn.

## Blockers

Chưa có người chơi lần đầu hoặc xác nhận chơi tay. Godot headless báo lỗi đọc kho chứng chỉ Windows. Công cụ kiểm tra biên dịch vẫn báo hai tài nguyên khi thoát. Không thay đổi chứng chỉ hệ thống.

## Dependencies

Chỉ cân chỉnh nhịp truyện sau khi có số đo. Giữ bốn chương, năm trụ cột khai hội và trạng thái party_done khi tải lại. Không mở lại các mốc lịch sử theo thứ tự cũ.

## Testing Status

Godot 4.7.2, hồ sơ APPDATA tạm riêng, headless ở 60 FPS mô phỏng. 99 script biên dịch, 0 lỗi. 15 chunk khớp. 17/17 bộ smoke đạt sau sửa và chạy lại các bộ liên quan.

| Nhóm | Bộ đạt |
|---|---|
| Thế giới | phase1, world_chunks, chunk_streaming, entity_streaming, interior, world_map, living_world, world_expansion |
| Hệ thống | save_v3, life_rpg, atmosphere, exploration |
| Nội dung | quest_catalog, quest_slice, main_story, festival_story, festival_party |

Kiểm tra 316 PNG thuộc ba nhóm đồ họa, chuyển động và Trung thu. 123 cặp trước/sau cùng kích thước và có thay đổi pixel. 17/17 đường dẫn asset trong danh mục và các liên kết cục bộ của báo cáo HTML tồn tại.

Sáu bộ dùng [dọn âm thanh](../tests/audio_cleanup.gd) đã chạy lại không còn báo giữ nhạc nền. Benchmark D3D12 đạt 59,1–60,1 FPS theo cảnh, 4/1.080 khung trên 33,33 ms. Không dùng fixed-fps để đo thời lượng thật.

## Next Action

Chạy F5 với hồ sơ thử riêng. Output có `Outdoor world ready.`. Đi Bờ sông, nhìn bóng thuyền cạnh cầu rồi quay lại sân chung bằng Tiếp tục sau hội. Không cần chỉnh scene. Ghi kết quả vào kế hoạch module và cập nhật bảng trên.

## Last Updated

22/12/2026 · Chưa commit hoặc push.
