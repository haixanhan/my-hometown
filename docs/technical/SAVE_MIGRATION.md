# Save v3 và chuyển đổi dữ liệu cũ

`user://savegame.json` là file lưu chính. `settings.cfg` lưu âm lượng
riêng. Save v3 hỗ trợ vị trí ngoài trời và trong nội thất.

| Trường trong v3 | Ý nghĩa |
|---|---|
| `version`, `world_id`, `location_type` | Phiên bản 3, ID từ `data/world/world.json` và loại vị trí `outdoor` hoặc `interior`. |
| `area_id`, `player_position`, `player_facing` | Region và tọa độ pixel thế giới ngoài trời của người chơi, cùng hướng hiện tại. Khi lưu trong nhà, tọa độ này là điểm quay về ngoài trời. |
| `interior_id`, `interior_position`, `outdoor_return_facing` | Có khi lưu trong nhà. ID phòng, tọa độ cục bộ trong phòng và hướng quay khi trở ra. |
| `cat.area_id`, `cat.position`, `cat.is_following` | Region và tọa độ ngoài trời độc lập của mèo. Mèo đi cùng vào nhà có thêm `cat.interior_position`. Trạng thái theo người được đối chiếu với nhiệm vụ. |
| `inventory`, `wallet_balance`, `quests`, `selected_hotbar_index`, `time_minutes` | Túi đồ, tiền, nhiệm vụ, ô đang chọn và thời gian tính bằng phút từ nửa đêm. |
| `weather` | Mức mưa hiện tại và mục tiêu, độ ướt, gió hiện tại và mục tiêu, thời gian còn lại đến lần đổi gió và số phút trong game đến lần đổi mưa. |
| `world_changes.npcs` | Vị trí và hoạt cảnh NPC lưu theo ID ổn định, kể cả tiểu thương đã rời vùng nạp. NPC di chuyển theo lịch có thể lưu thêm `routine_progress` từ 0 đến 1. NPC mới dùng dữ liệu vùng. Game bỏ qua ID của NPC đã bị xóa khỏi bản đồ. |
| `world_map` | Dữ liệu tùy chọn gồm `discovered_regions`, `minimap_visible` và `waypoint` nếu có. Mốc dùng tọa độ pixel thế giới ngoài trời. |
| `life` | Dữ liệu tùy chọn gồm ngày, năng lượng, phần lẻ tiêu hao khi chạy, thân thiết, danh tiếng từ hoạt động, việc đang làm, lịch sử việc, trang trí, tủ đồ và ngày nhận bánh Trung thu. |

Tile tĩnh, hạt mưa, lá bay, xe và thú cảnh được tạo lại khi vào scene.

## Chuyển đổi và phục hồi

V1 dùng Region `neighborhood` cho cả người chơi và mèo. V2 khai báo
Region riêng cho từng nhân vật. Game cộng gốc Region nhân kích thước
tile vào từng tọa độ cục bộ. Save cũ thiếu hướng sẽ quay xuống, thiếu
giờ sẽ bắt đầu lúc 07:00, và dùng thời tiết khởi tạo của scene.
Khi save thiếu `world_map`, game bật minimap, bắt đầu khám phá từ
Region tại điểm khôi phục và để trống mốc. [Bản đồ thế giới](../ui/WORLD_MAP.md)
Phase 9 thêm bảy Region vào cùng world. Save từ các phase trước tiếp
tục dùng tọa độ và tên Region đã ghi. Các khu mới được đánh dấu khám
phá khi người chơi đến.
Phase 10 khởi tạo ngày 1, năng lượng 100 và sổ sinh hoạt mới nếu save
thiếu `life`. Danh tiếng từ nhiệm vụ tìm mèo lấy từ tiến độ đã lưu
trong `quests`. [Sinh hoạt ở khu phố](../gameplay/LIFE_RPG.md)
Save cũ có mèo chưa được bắt ở vị trí cũ sẽ đưa mèo tới Công viên khi
tiếp tục. Mèo đang đi theo người chơi hoặc đã trả về dùng vị trí đã lưu.
Save v3 thiếu `routine_progress` khởi tạo tiến độ tuyến bằng 0.
Nếu vị trí đã lưu khác điểm tương ứng trên tuyến hiện tại, NPC giữ vị
trí đã lưu và tiếp tục đổi hoạt cảnh theo giờ tại đó.
[Lịch sinh hoạt](../gameplay/LIVING_WORLD.md)

Continue kiểm tra phiên bản, world, Region và dữ liệu trước khi vào
gameplay. Vị trí bị chặn được chuyển đến tâm tile đi được gần nhất
trong Region. Game nạp chunk ở điểm khôi phục trước khi bật điều khiển
và autosave. Nếu khôi phục thất bại, file hiện có vẫn được giữ.
Một vị trí cục bộ bị chặn được thay bằng điểm vào an toàn của phòng.
Nếu ID phòng không còn khả dụng, Continue khôi phục ở điểm quay về
ngoài trời của save. Game lưu sau khi chuyển cửa hoàn tất. [Hệ thống nội thất](../world/INTERIORS.md)

- `savegame.json.bak` là bản lưu hợp lệ trước lần ghi gần nhất. Khi
  file chính thiếu hoặc sai định dạng, Continue chọn bản này nếu hợp lệ
  và hiển thị nguồn bản lưu trong tooltip. Save của phiên bản mới hơn,
  world khác hoặc vị trí chưa hỗ trợ khiến Continue bị khóa để giữ file gốc.
- `savegame.json.v1.bak` và `savegame.json.v2.bak` giữ nguyên byte của
  file cũ ở lần chuyển đổi đầu từ từng phiên bản. Game tạo bản lưu trữ
  trước khi thay thế file chính bằng v3.
- Game kiểm tra nội dung file tạm rồi đổi tên vào vị trí file chính. Nếu
  không thể ghi hoặc tạo backup, file chính được giữ lại. Khi tiếp tục từ
  backup, lần ghi đầu tiên giữ nguyên bản backup đã dùng để phục hồi.
- Chơi mới đã xác nhận sẽ xóa file chính và bản dự phòng của ô lưu.
  File lưu trữ chuyển đổi vẫn có thể dùng để phục hồi thủ công. Đóng game
  trước khi chép một bản lưu trữ trở lại vị trí `savegame.json`.

Các bài kiểm thử dùng thư mục người dùng riêng. [Hướng dẫn kiểm thử Phase 5](../../AGENTS.md#phase-5-verification)
