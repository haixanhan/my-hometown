# Save v3 và chuyển đổi dữ liệu cũ

`life.dog_chases` là trường tùy chọn. Lưu ngày, bộ đếm `hero`, `crowd`, `traffic` và số giây chờ `cool`. Khi tải lại, thú đi theo tuyến thường. Chi phí R01 lưu cùng lần ghi với bộ đếm. Nếu chó tới chơi và đã hồi sức thì `life.luck.used` lưu D13 riêng, không chiếm mã L13. Bản lưu chưa có trường này bắt đầu với bộ đếm trống.

Trường tùy chọn `life.luck` lưu ngày, mã lộc đã nhận, tổng tiền và NL thưởng thường, số lượt hiếm trong tuần, cờ trúng khoản lớn, lần mua đầu ngày, thời gian chờ và số lượt xét. Khi Continue, lịch theo ngày được dựng lại từ `site_seed`. Hiệu ứng và nhân vật tạm thời không ghi vào save. Bản lưu cũ bắt đầu với lịch sử trống và chờ 75 giây chơi tự do trước cơ hội đầu tiên. Xem [Lộc đầu ngõ](../gameplay/LUCK.md).

Trường tùy chọn `life.incidents` lưu ngày phát sinh gần nhất, chi phí theo mã trong `entries`, số giây chờ `cooldown` và tùy chọn `bill` (x, y, left). Save cũ không có trường này bắt đầu với lịch sử trống. Chỉ R09 có thể có tiền đang rơi. Số tiền đã trừ được lấy từ `entries.R09`. Khi nhặt, xoá `bill` và hoàn tiền trong cùng lần lưu, giữ nguyên lượt để tránh nhận lại. Xem [Chuyện xui đầu ngõ](../gameplay/INCIDENTS.md).

`user://savegame.json` là file lưu chính. `settings.cfg` lưu âm lượng
riêng. Save v3 hỗ trợ vị trí ngoài trời và trong nội thất.

| Trường trong v3 | Ý nghĩa |
|---|---|
| `opening` | Tùy chọn từ P10. `name` tối đa 16 ký tự, `reply` thuộc 0–2. Mặc định tên trống và câu trả lời đầu tiên. Chỉ ghi khi có lựa chọn khác mặc định. Xem lại chỉ đọc bản lưu đã xác thực. Tên ở nhà trong P7 độc lập với tên người chơi. |
| `version`, `world_id`, `location_type` | Phiên bản 3, ID từ `data/world/world.json` và loại vị trí `outdoor` hoặc `interior`. |
| `area_id`, `player_position`, `player_facing` | Region và tọa độ pixel thế giới ngoài trời của người chơi, cùng hướng hiện tại. Khi lưu trong nhà, tọa độ này là điểm quay về ngoài trời. |
| `interior_id`, `interior_position`, `outdoor_return_facing` | Có khi lưu trong nhà. ID phòng, tọa độ cục bộ trong phòng và hướng quay khi trở ra. |
| `cat.area_id`, `cat.position`, `cat.is_following` | Region và tọa độ ngoài trời độc lập của mèo. Mèo đi cùng vào nhà có thêm `cat.interior_position`. Trạng thái theo người được đối chiếu với nhiệm vụ. |
| `inventory`, `wallet_balance`, `quests`, `selected_hotbar_index`, `time_minutes` | Túi đồ, tiền, nhiệm vụ, ô đang chọn và thời gian tính bằng phút từ nửa đêm. |
| `quests.main_story.p7` | Tùy chọn, phiên bản 1. Các ID đã thấy nằm trong `clues`, `tet`, `topics` và `objects`. Mốc `stage` bằng 0 hoặc 11–15. `invited` giữ lời hẹn ở cửa, `reply` và `played` giữ câu đáp và kết quả ván cuối. Save cũ hoặc phiên bản P7 lạ bắt đầu với ký ức trống, không đặt lại truyện chính. |
| `quests.festival` | Dữ liệu lễ hội v4 trong bản lưu v3. `program` là −1 trước khi chốt giờ, 0 cho mâm cỗ, 1 thêm rước đèn và múa lân, 2 thêm pháo hoa. Tiếp tục giữa phim hoặc xem lại dùng mức đã chốt. Dữ liệu cũ đã khai hội hoặc đã kết thúc giữ mức 2. Nếu chưa chọn giờ, game xét danh tiếng khi chọn giờ. |
| `weather` | Mức mưa hiện tại và mục tiêu, độ ướt, gió hiện tại và mục tiêu, thời gian còn lại đến lần đổi gió và số phút trong game đến lần đổi mưa. |
| `world_changes.npcs` | Vị trí và hoạt cảnh NPC lưu theo ID ổn định, kể cả tiểu thương đã rời vùng nạp. NPC di chuyển theo lịch có thể lưu thêm `routine_progress` từ 0 đến 1. NPC mới dùng dữ liệu vùng. Game bỏ qua ID của NPC đã bị xóa khỏi bản đồ. |
| `world_map` | Dữ liệu tùy chọn gồm `discovered_regions`, `minimap_visible` và `waypoint` nếu có. Mốc dùng tọa độ pixel thế giới ngoài trời. |
| `life` | Dữ liệu tùy chọn gồm ngày, năng lượng, phần lẻ tiêu hao khi chạy, thân thiết, danh tiếng từ hoạt động, việc đang làm, lịch sử việc, trang trí, tủ đồ và ngày nhận bánh Trung thu. |
| `life.memory_book` | Chỉ mục ảnh tùy chọn v1, không thay phiên bản ngoài v3. Xem [Ảnh lưu bút](#ảnh-lưu-bút). |

Tile tĩnh, hạt mưa, lá bay, xe và thú cảnh được tạo lại khi vào scene.

## Ảnh lưu bút

Khi sao lưu hoặc chuyển máy, chép cả `user://memory_book/` cùng `savegame.json` và bản dự phòng. Mỗi lượt có một thư mục riêng. Ảnh PNG 320×160 và ảnh cả xóm mới 640×360 nằm tại `user://memory_book/<folder>/<photo>.png`. Hai mã là chuỗi 16 chữ số thập lục phân. Chơi mới cấp mã thư mục khác. Game không tự xóa PNG của lượt trước.

`life.memory_book` v1 lưu `folder` và mảng `rows` theo thứ tự phát sinh. Mỗi dòng có `key` và `photo`. Ảnh đời thường còn lưu `npc`, điểm chọn ngẫu nhiên `score` và cờ giữ ảnh `fixed`. `day` và `tried` tránh xét lại tương tác trùng trong ngày. Xem sổ không tự ghi save. Cờ giữ ảnh sẽ được ghi khi game lưu như thường lệ.

Chỉ mục trống hoặc hỏng không ngăn Tiếp tục. Các mốc đã có trong tiến độ được minh họa theo tuyến truyện khi thiếu ảnh. Không dựng lại tương tác đời thường từ điểm thân thiết hoặc số tiền. Bản dự phòng dùng chỉ mục riêng của nó, không quét thêm ảnh trong thư mục.

## Giỏ cá

Bản lưu v3 giữ cần tre `can_tre` trong `inventory_layout`. Từ mẻ cá đầu tiên,
`life.fishing` lưu hai mảng `basket` và `caught` theo thứ tự cá rô đồng, cá lóc,
cá chép. `shown` đánh dấu đã khoe cá, `gift` lưu mức thưởng đã góp (0, 2, 3, 4),
`sold_day` và `sold` ghi ngày và số con đã bán trong ngày đó. Điểm đã cộng
nằm trong `life.reputation_bonus`. Tiếp tục chơi không phát lại thưởng.
Bản cũ thiếu trường này bắt đầu với giỏ trống. Lượt câu đang dở kết thúc
khi tải lại, năng lượng trừ lúc thả câu và cá được ghi khi kéo lên thành công.

## Chuyển đổi và phục hồi

`selected_hotbar_index` đếm từ 0. Bản lưu cũ vẫn nhận giá trị 0–8.
Khi tải, giao diện giữ các chỉ số 0–4 và chuyển 5–8 về 4 (ô nhanh thứ năm).
Lần lưu tiếp theo ghi chỉ số 0–4. Nút ngôi nhà chỉ chuyển
về menu sau khi người chơi xác nhận và `SaveManager.save_game()` thành công.

Trường v3 tùy chọn `inventory_layout.slots` lưu 5 ô mang theo rồi 14 ô
tại nhà. `inventory` lưu tổng đồ mang theo và vật nhiệm vụ. Khi đọc, tổng
của 5 ô phải khớp số lượng từng vật phẩm thường. Bản cũ chưa có bố cục sẽ
xếp đồ theo mã, chuyển phần dư cùng tủ cũ `life.storage` về nhà. Phần vượt
14 ô được giữ trong `inventory_layout.pending`, tự điền khi chuyển đồ để
trống ô ở nhà. Phiếu giao hàng được cấp bù nếu đã hoàn thành nhiệm vụ
nước mắm và chưa có phiếu ở bất kỳ nơi nào.

`life.site_seed` giữ vị trí ghế và kết quả ra quả theo ngày. `harvest_day`
và `picked` lưu số quả đã hái theo cây. `fines` lưu số điểm danh tiếng
đã trừ. `delivery_day` giữ ngày đặt món. `last_outdoor_rest_day` và
`outdoor_rest_used` ghi ngày nghỉ gần nhất và số điểm thực sự hồi ở ghế
trong ngày đó (1–20). Nếu chưa nghỉ thì bỏ qua cả hai trường. Save v3 cũ
chỉ có ngày nghỉ được tính là đã dùng đủ 20 điểm trong ngày đó. Sang ngày
mới, cả chín khu lại có chung 20 điểm. `sprint_remainder` vẫn là phần lẻ
của một điểm tiêu hao khi chạy, nằm trong khoảng từ 0 đến dưới 1.
`order` chứa món đã trả tiền và số giây còn chờ. Đơn mới lưu thêm
`shop` (hoa hoặc nam), `paid` (tổng tiền đã trừ) và `gift` nếu có quẩy
tặng. Đơn cũ chỉ có món và thời gian vẫn giao bình thường. Mã suất
phở gồm tên món và phần tùy chọn 1–63, bỏ hậu tố khi bằng 0. Hai bit
thấp là mức hành, tiếp đến chanh, ớt, quẩy, trà. Giữ nguyên mã khi
chuyển ô, nhận đơn hoặc lưu vào tủ. Tải lại sẽ dựng đường
đi mới cho shipper. Hành động ăn, ngồi và hái đang dở dừng khi thoát.

`life.pho` là trường tùy chọn của v3, gồm giỏ bốn phần, số bước nấu,
số tô đã phục vụ, suất gần nhất, ngày gặp ngẫu nhiên và các cờ quà mời,
tấm ảnh, lời hẹn ngày hội, đoạn kết. Bản lưu thiếu trường này bắt đầu
với giỏ trống. Điều kiện nhận việc và mời tô đầu đọc từ tiến độ có sẵn.
Ăn tại chỗ chỉ trừ tiền khi kết thúc động tác. Suất giao tính vào số tô
khi nhận, không tính lại nếu dùng từ túi.

Các khóa T01, T04, T05, T09, T10, T11 trong `life.humor` ghi ngày khách mời nói câu gần nhất. Khi tải lại, đếm các mã khách có ngày trùng ngày hiện tại để giữ giới hạn ba lượt. Không cần chuyển đổi dữ liệu cũ.

Hai số nguyên tùy chọn trong `life.pho` ghi nhớ hoạt cảnh sân quán.
`scene_day` là ngày phát cảnh gần nhất. Bảy bit thấp của `scenes`
đánh dấu lần lượt ăn cay, mèo xin ăn, chụp ảnh, sợi phở dài, né mưa,
ngủ gật và nhường quẩy. Thiếu hai trường này thì cả hai bằng 0.
Khi tải lại, khách vãng lai được bố trí theo giờ hiện tại. Tô đã ăn,
quà, đơn đã trả tiền và ảnh Lưu bút vẫn theo dữ liệu riêng.

`life.humor` là từ điển tùy chọn của v3. Mỗi giá trị là ngày nguyên từ 1 đến ngày lưu. `sauce` ghi ngày nhận thưởng nước mắm, `purchase` ghi lần dùng món tại quán hoặc đặt giao từ Bác Năm. H11 và H14 chỉ kiểm tra đã có khóa hay chưa. H18 ghi ngày đã xét đơn kể cả khi không trúng. Các mã còn lại giới hạn theo ngày. Save cũ thiếu từ điển này dùng dữ liệu rỗng. Nếu đã xong nước mắm mà không có ngày nhận thưởng thì dùng ngày 1 làm mốc. Số tô phở đã ăn vẫn chặn lời chào khách mới. Không lưu tác nhân, thời gian chờ 90 giây hay vị trí hoạt cảnh.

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
