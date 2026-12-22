# Lịch sinh hoạt của khu phố và chợ

Phase 8 dùng thời gian trong game. Một giây chơi tương ứng một phút
trong khu phố. Đồng hồ dừng khi mở hội thoại, cửa hàng, túi đồ hoặc bản đồ.
Lịch lặp lại từ 00:00 mỗi ngày.

## NPC và tuyến đi bộ

`data/world/daily_routines.json` đặt lịch cho tám NPC theo ID trong
danh mục thế giới. Cô Lan, Khách hàng, Bà Sáu, Chú Bảy và Cô Hạnh có
các đoạn đi bộ ngắn. Bác Tư, Cô Hoa và Cô Mai đổi giữa làm việc và
nghỉ tại chỗ. Người chơi có thể tương tác với NPC nhiệm vụ cả trong ca
làm và giờ nghỉ.

| Trường | Cách khai báo |
|---|---|
| `npcs.<id>.periods` | Danh sách `[phút từ 00:00, "work" hoặc "rest", điểm đến]`, sắp xếp tăng dần từ 0. Điểm 0 là vị trí gốc, điểm 1 là cuối tuyến. |
| `npcs.<id>.route` | Các cặp `[x, y]` tính bằng pixel so với `anchor` của NPC. Tuyến bắt đầu mặc định ở `[0, 0]`. |
| `npcs.<id>.rain_shelter` | Khi mưa đạt 0,65 trên thang 0–1, NPC quay về điểm gốc để trú và mở ô. Chọn điểm gốc gần hàng quán hoặc mái che khi đặt NPC có cờ này. |
| `shop_hours` | Các cặp `[phút mở, phút đóng]` sắp xếp theo giờ trong ngày. Tiệm nhận khách từ phút mở đến ngay trước phút đóng. |

Đặt các điểm tuyến trên vỉa hè hoặc lối đi. Khi mở gameplay, game kiểm
tra va chạm dọc theo tuyến và dùng hoạt cảnh tại chỗ nếu tuyến bị chặn.
NPC gần người chơi đi theo từng bước trên chunk đã nạp. NPC ngoài vùng
quan sát cập nhật thẳng đến điểm theo lịch, tiết kiệm xử lý. Vị trí của
minimap và dấu nhiệm vụ lấy theo cùng ID. Khi điểm đến nằm gần camera,
NPC đi bộ từ ngoài khung nhìn vào. Hội thoại giữ NPC tại chỗ.
Save v3 giữ tọa độ và tiến độ dọc tuyến. [Vòng đời NPC](NPC_LIFECYCLE.md)

## Tạp hóa Cô Hoa

Tiệm mở **07:00–12:00** và **13:30–18:00**. Biển trước cửa hiện
trạng thái hiện tại. Nhấn **E** tại quầy khi tiệm đóng để hỏi giờ
mở tiếp theo. Quầy trong nhà và quầy ngoài phố dùng cùng lịch. Khi
nhiệm vụ Bà Sáu đang chờ mua nước mắm và túi đồ chưa có, Cô Hoa bán
một chai trong giờ nghỉ hoặc sau khi đóng cửa.

## Xe máy và chim

| Khung giờ | Số xe tối đa khi trời khô |
|---|---:|
| 06:30–09:00 và 16:30–19:00 | 8 |
| 22:00–05:30 | 2 |
| Các giờ còn lại | 5 |

Mưa làm xe chạy chậm hơn, kéo dài khoảng chờ giữa các lượt và giảm số xe
mới được phép vào. Xe đang chạy đi hết tuyến cũ. Chim cất cánh trong
khung 06:00–19:00 và tạm ngừng các lượt mới khi mưa lớn. Gió, lá bay,
vũng nước và chó, mèo cảnh tiếp tục dùng các tuyến và hiệu ứng ngoài
trời hiện có. **F3** trong bản debug hiển thị số xe đang chạy, số đang
hiện hình và giới hạn xe mới theo thời điểm.

[Lệnh kiểm thử Phase 8](../../AGENTS.md#phase-8-verification)

## Không khí ngoài trời

Phase 4 đồ họa dùng đồng hồ và thời tiết hiện có để điều chỉnh ánh sáng,
gió, hơi bếp, vũng mưa và phối âm. Đèn chiếu trên nền ướt, tạo vệt phản
chiếu gần nguồn sáng. Mái bạt nhỏ giọt khi mưa và đèn lồng đung đưa theo
gió. Bên trong nhà, hiệu ứng ngoài trời ẩn đi và âm mưa giảm âm lượng.

Buổi sáng có ba khách qua các sạp Chợ. Buổi tối, một khách đi quanh khu
ăn uống cùng đèn quán và hơi bếp. Khách vãng lai giảm dần khi mưa lớn
và khi hết khung giờ. Trạng thái hiển thị của họ lấy từ lịch tại thời điểm
hiện tại. Lịch giờ bán của các tiểu thương và điều kiện của nhiệm vụ
tiếp tục nằm trong `daily_routines.json` và hệ thống nhiệm vụ.

Vị trí nguồn sáng và tuyến khách ở `data/world/atmosphere.json`. **F3**
hiển thị số khách, đèn và lớp âm đang hoạt động. [Cách kiểm thử và sinh asset](../../AGENTS.md#kiểm-thử-phase-4-đồ-họa)

Ban ngày, xe đạp, xích lô và ô tô dùng cùng làn với xe máy. Xe xuất hiện
từ ngoài khung nhìn và giảm tốc khi gặp người chơi hoặc xe phía trước.
Xe đẩy hàng rong có lối riêng ở vỉa hè Khu phố và Chợ. Ở Công viên, Bờ
sông, Cánh đồng, Ngoại ô và Hẻm Hoa Giấy, đom đóm bay và chớp sáng theo
nhịp riêng sau khi trời tối. Mưa lớn làm chúng tản dần. Khói bếp bay theo
gió vào buổi sáng và tối. Đèn trong nhà chiếu đều toàn phòng, kể cả
khi ngoài trời đang tối hoặc mưa.

Các trường `fireflies`, `smoke`, `notices` và `vendors` trong
`data/world/atmosphere.json` dùng tọa độ pixel cục bộ theo khu. Đặt tờ
rơi trên mặt tiền và tuyến xe đẩy trên dải đi bộ đủ rộng.

## Thay đổi trong Phase 8

- File mới gồm `data/world/daily_routines.json`,
  `scripts/daily_routines.gd`, `tests/living_world_smoke.gd` và tài liệu này.
- Luồng tải thế giới, đồng hồ và NPC cập nhật trong `area_manager.gd`,
  `world_clock.gd`, `npc_streamer.gd` và `npc_performance.gd` ở
  `scripts/`. `save_format.gd` kiểm tra tiến độ tuyến khi đọc save v3.
- Giờ bán và biển tiệm cập nhật trong `npc_co_hoa.gd`,
  `interaction_manager.gd`, `interior_manager.gd` và `ui/shop_ui.gd`.
  `street_weather.gd`, `street_life.gd` và `ui/streaming_debug.gd` đọc
  cường độ mưa, điều chỉnh giao thông và báo giới hạn xe.
- Tiến độ và hướng dẫn sử dụng được cập nhật trong `AGENTS.md`,
  `docs/world/OPEN_WORLD_MASTER_PLAN.md.txt`, `docs/gameplay/NPC_LIFECYCLE.md`,
  `docs/world/INTERIORS.md` và `docs/technical/SAVE_MIGRATION.md`.
