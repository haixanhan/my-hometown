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

## Gà và vịt

Từ 06:00 đến trước 19:00, khi mưa dưới 0,65, có thể gặp đàn gà hoặc vịt
trong vườn ở Ngoại ô, ven Cánh đồng và Bờ sông. Vịt còn bơi ở sông Xóm Vườn
và gần bến thuyền. Mỗi đàn có 2–4 con, tối đa một đàn trên cạn và một đàn
dưới nước trong vùng nhìn. Con non đi theo đường con lớn vừa đi qua.

[Đàn gà trong vườn](../screenshots/wildlife/garden_fowl.png) ·
[Vịt trên cạn](../screenshots/wildlife/meadow_fowl.png) ·
[Cầu gỗ](../screenshots/wildlife/bridge_fowl.png) ·
[Bến thuyền](../screenshots/wildlife/river_fowl.png)

`StreetLife` cập nhật [GardenFlocks](../../scripts/garden_flocks.gd) theo camera.
Các đàn chỉ được vẽ, dùng bộ sinh số ngẫu nhiên riêng và được dọn khi đổi khu.
Không có va chạm, tương tác, thay đổi danh tiếng hay trạng thái lưu.
Chạy `python -B tools/generate_poultry.py` để tái tạo 56 khung pixel 32×24.
Chạy `tests/garden_flocks_smoke.gd` trong hồ sơ Phase 8 riêng. Thêm
`-- --capture` ở cuối lệnh Godot có cửa sổ để cập nhật bốn ảnh trên.
Kết quả mong đợi là `Poultry smoke failures: 0`.

## Người đi đường và lời thoại

![Sân thể dục giờ ra chơi](../screenshots/ambient/playground.gif)

[Sân trường](../screenshots/ambient/school.png) ·
[Công viên](../screenshots/ambient/park.png) ·
[Bong bóng thoại](../screenshots/ambient/talk.png) ·
[Khu phố](../screenshots/ambient/neighbor.png) ·
[Cài đặt](../screenshots/ambient/settings.png)

Chạy F5 và chọn Chơi mới hoặc Tiếp tục. Thử đứng cách người đi đường
khoảng ba đến năm ô, tránh đứng sát cửa hoặc NPC có lời nhắc tương tác.
Mở Cài đặt trong menu chính hoặc nhấn Esc trong game để đổi **Mật độ môi
trường** giữa Thấp, Vừa và Cao, hoặc tắt **Hội thoại đời thường**. Hai
tùy chọn lưu vào `user://settings.cfg`. Mặc định là Cao và Bật.

| Nơi quan sát | Thời điểm trong game | Hoạt động |
|---|---|---|
| Trường học | Ngày 1–5 mỗi tuần, 06:00–07:15, 08:45–09:15, 11:00–11:45, 13:00–13:30, 15:00–15:30, 16:30–17:30 | Học sinh đeo cặp, phụ huynh, nhóm chơi cầu lông, đá cầu, đá bóng, đuổi bắt, nhảy dây hoặc thổi bong bóng. |
| Công viên | Cuối tuần từ 06:15 đến trước 18:50. Ngày thường trước giờ học, buổi trưa và sau 16:30 | Trẻ em chơi theo nhóm, người chạy bộ, đọc sách hoặc tập thể dục. |
| Khu phố và Chợ | Buổi sáng ít mưa | Người xách giỏ, hàng rong, lời rao theo mặt hàng và hàng xóm trò chuyện. |
| Trung tâm, Bến xe | Ban ngày | Người đi làm, hành khách kéo vali và khách chụp ảnh. |
| Cánh đồng, Ngoại ô, Bờ sông | Sáng và chiều | Người mang rau, đi bộ, ngắm sông và côn trùng bay. |

[PedestrianManager](../../scripts/pedestrian_manager.gd) sử dụng 24 mẫu nhân vật
với hai phiên bản hình ảnh. Các nhóm di chuyển trên 95 tuyến dựng sẵn từ
bản đồ. Tối đa 10 nhân vật nền được tái sử dụng, kể cả trong lúc mờ dần.
Số nhân vật được chọn giảm khi mưa, gần quán phở, khách chợ hoặc khi diễn
ra hội. Họ nhường đường, không có thân va chạm hoặc vùng tương tác, không
thêm chấm lên bản đồ, không lưu vào tiến độ hay lưu bút.

[Các cảnh tình cờ](../../scripts/street_encounters.gd) gồm đàn bướm bay lên,
chó đuổi bướm, trẻ chạy theo bóng, người dừng che mưa, hàng xóm chào nhau,
trẻ chạy tới xe kem, nón bay, chim bay lên, khách chụp ảnh và giũ ô sau mưa.
Các cảnh xuất hiện theo tình huống, mỗi lần một cảnh. Tiếng chuông xe kem
dùng kênh Hiệu ứng. Tiếng rao là chữ trong bong bóng.

[Kho lời thoại](../../data/world/ambient_dialogue.json) gồm 200 mục, trong đó
có những đoạn hai người nói luân phiên. [AmbientDialogue](../../scripts/ambient_dialogue.gd)
chỉ đọc trạng thái truyện, thời tiết và sinh hoạt. Một bong bóng có tối đa
hai dòng, hiện khoảng 2,5–3,5 giây ở khoảng cách 60–220 px. Sau mỗi lượt
có khoảng nghỉ 12–25 giây. Khi có lời nhắc tương tác, cửa sổ, hội thoại
chính hoặc bản đồ, bong bóng ẩn đi. Không cần nhấn phím để đọc.

### Kiểm tra và dựng lại

F3 trong bản debug hiển thị số người đi bộ, sinh vật và lời thoại. Kiểm tra
ở độ phân giải 640×360 rồi đi qua ranh giới hai khu, vào nhà và quay ra.
Không cần chỉnh scene trong Editor. Ảnh động phía trên được ghi trong
Godot, phóng camera 2×, ẩn HUD và cố định hai môn chơi để dễ đối chiếu.
Khi chơi bình thường các nhóm chọn hoạt động ngẫu nhiên.

Sau khi đổi bản đồ và biên dịch chunk, chạy
`python -B tools/generate_pedestrian_routes.py`. Thêm `--check` để phát
hiện dữ liệu cũ. Hai công cụ `tools/generate_ambient_cast.py` và
`tools/generate_field_insects.py` dựng lại bộ hình và chuông tại máy.

Chạy kiểm tra bằng Godot 4.7.2 với hồ sơ riêng trong PowerShell.

```powershell
$d = Join-Path ([IO.Path]::GetTempPath()) ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_STORY_TEST_ROOT = $d
godot --headless --fixed-fps 60 --path . --script tests/ambient_smoke.gd
```

Kiểm tra Output có `Outdoor world ready.`, `Routes 95 points 1061`,
chín dòng `probe` và `Ambient failures: 0`. Muốn ghi hình, chạy lại
với thư mục mới, thay `--headless` bằng `--resolution 640x360` và thêm
`-- --roll` cuối lệnh. Ảnh được ghi trong thư mục thử.

## Bướm, chuồn chuồn và ếch

Năm kiểu bướm và bốn kiểu chuồn chuồn xuất hiện từ 06:00 đến trước
19:00 ở cả chín khu khi mưa dưới 0,65. Chúng bay tránh khi người chơi
đến gần trong một ô. Ngoài đồng và ngoại ô còn có ếch. Trong phố,
côn trùng có thể đậu trên vỉa hè thoáng. Buổi tối có thêm đom đóm ở trường.

Ở Cánh đồng Bàu Sen và Ngoại ô, quan sát ruộng lúa và bãi cỏ cạnh đàn
trâu bò. Từ 06:00 đến trước 19:00 khi mưa dưới 0,65, tối đa năm con
xuất hiện trong vùng nhìn. Bướm lượn, chuồn chuồn bay nhanh rồi dừng
trên không. Ếch co chân, bật nhảy rồi nghỉ từ một đến ba giây. Đêm
hoặc mưa lớn chỉ còn tối đa hai con ếch sau khi côn trùng mờ đi.

[FieldWildlife](../../scripts/field_wildlife.gd) dùng bộ sinh số ngẫu
nhiên riêng, chọn điểm trên các ô lúa, cỏ hoặc vỉa hè đã nạp, tránh lòng đường,
công trình và đạo cụ cứng. Mỗi con tồn tại 9–17 giây nếu còn gần
camera. Khi rời khu, danh sách được dọn và không ghi vào save. Không
có va chạm, phần thưởng hay tương tác. Bộ đếm chim chạy một lần mỗi
khung đủ điều kiện, độc lập với số sinh vật ở đồng.

[Xem chuyển động phóng lớn](../screenshots/wildlife/motion.gif) ·
[Đối chiếu đồng lúa](../screenshots/wildlife/fields.png) ·
[Đối chiếu đồng cỏ, mưa tối và phố](../screenshots/wildlife/meadow.png)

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
