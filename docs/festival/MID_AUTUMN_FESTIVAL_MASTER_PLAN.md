# Đêm Rằm ở sân chung · Một Góc Phố Nhỏ

## Danh tiếng và chương trình Đêm Rằm

Từ 27/12/2026, chương trình phụ thuộc vào **danh tiếng tổng** lúc người chơi
chọn giờ khai hội ở sân chung. Năm mục chuẩn bị, 15 nhiệm vụ và tiền thưởng
giữ nguyên. Các ghi chép F1–F6 dưới đây mô tả phiên bản trước thay đổi này.

| Điểm | Chương trình | Ảnh trong game |
|---|---|---|
| 0–19 | Trung thu ấm cúng. Thắp đèn, ăn cỗ, gửi điều ước và chụp ảnh. | [Mâm cỗ](../screenshots/mid_autumn/rep_19_banquet.png) · [Ngắm trăng](../screenshots/mid_autumn/rep_19_moonlight.png) |
| 20–49 | Trung thu rộn ràng. Ba em nhỏ cầm pháo bông chạy quanh sân sau bữa ăn, rồi đến rước đèn, múa lân và gõ trống. | [Bảng chuẩn bị](../screenshots/mid_autumn/rep_20_board.png) · [Pháo bông trong sân](../screenshots/mid_autumn/rep_20_sparkler_run.png) · [Múa lân](../screenshots/mid_autumn/rep_20_lion_dance.png) |
| Từ 50 | Trung thu đáng nhớ. Giữ các tiết mục mức 2, thêm pháo hoa, thả đèn trời và lời cảm ơn của Tuấn. | [Pháo hoa](../screenshots/mid_autumn/rep_50_fireworks.png) · [Thả đèn trời](../screenshots/mid_autumn/rep_50_watch_sky.png) |

Hai hoạt cảnh nằm trong đoạn mâm cỗ và đoạn gửi điều ước. Khi bật
`--reduced-fx`, mỗi que pháo bông có ít tia sáng hơn và bầu trời có ít đèn hơn.

Trong cảnh **Mâm cỗ chung**, ba bàn ăn đặt trước bàn trà và quầy bánh.
Mức 1 có [chín khách ngồi ăn](../screenshots/mid_autumn/rep_19_banquet.png).
Từ mức 2, bàn giữa đón thêm một người. Bà Sáu mời trà, các bàn lần lượt
[nâng chén chúc nhau](../screenshots/mid_autumn/rep_50_toast.png).
Các bàn chỉ xuất hiện trong cảnh ăn cỗ, dành lại khoảng sân cho trẻ em và đội lân.

Nhấn **J** mở Bảng Chuẩn bị. Thanh tiến độ chỉ số điểm tới mốc kế tiếp.
Chọn **Chuẩn bị thêm** để ra ngoài làm việc. Nếu bị chủ vườn bắt khi hái quả,
điểm phạt có thể làm giảm quy mô hội. Cả hai lựa chọn giờ đều chốt chương trình.
Tiếp tục từ giữa phim sẽ chiếu lại từ đầu theo mức đã chốt. Xem lại sau khi
hoàn thành vẫn giữ mức này. Điểm Rực rỡ quyết định trang trí độc lập với chương trình.

Trên Godot 4.7.2, chạy `tests/festival_party_smoke.gd` với `--headless --fixed-fps 60`
trong hồ sơ trống có tên bắt đầu bằng `story-test-`. Đặt `APPDATA` và
`MYHOMETOWN_STORY_TEST_ROOT` cùng trỏ tới thư mục đó. Kiểm tra 0, 19, 20, 49,
50 và 80 điểm, hoãn khai hội, phạt sát ngưỡng, tải giữa phim và xem lại.
Kết quả mong đợi là `F5 party smoke failures: 0`. Để chụp lại ảnh minh họa,
chạy có cửa sổ trong hồ sơ trống mới và thêm `-- --reputation` cuối lệnh.

## EXECUTION STATE

| Trường | Kết quả ngày 22/12/2026 |
|---|---|
| Current Phase | F6 · Visual Polish, QA & Screenshot Report |
| Last Completed | F6 · Đã xuất ảnh, đo renderer và kiểm thử tự động |
| Status | Đã giao [báo cáo offline](../FESTIVAL_VISUAL_REPORT.html). Còn nghiệm thu chơi tay. |
| Next Task | Chơi tay 1×/2×/3×, kiểm tra HUD khi xem lại, đo dài hạn. |
| Blockers | Chưa có xác nhận chơi tay. Còn đo dài hạn. Cảnh báo công cụ ghi ở [trạng thái chung](../MASTER_STATUS.md). |
| Last Test | 22/12/2026 · Godot 4.7.2 D3D12 Forward+ trên AMD Radeon · 99 script biên dịch đạt. Lượt trước có preview 17 góc, main_story, festival_story, atmosphere, save_v3, chunk_streaming, festival_party đạt. Chrome headless tải 22/22 ảnh cục bộ. |
| Latest Screenshots | [Maximum](../screenshots/mid_autumn/maximum.png) · [Before và After](../screenshots/mid_autumn/before_after.png) · [Basic và Maximum](../screenshots/mid_autumn/basic_vs_maximum.png) · [Múa lân](../screenshots/mid_autumn/f5_lion_dance.png) · [Pháo hoa](../screenshots/mid_autumn/f5_fireworks.png) · [Ảnh nhóm](../screenshots/mid_autumn/f5_group_photo.png) |
| Updated Files | scripts/festival_{layout,lighting,performance,cinematic}.gd, tests/festival_visual_preview.gd và .py, ảnh, HTML và kế hoạch. |

## F0 — Reference Analysis & Visual Audit

**Phạm vi.** Đọc [AGENTS](../../AGENTS.md), [kế hoạch 120 phút](../planning/MYHOMETOWN_120_MIN_PLAN.md), [kế hoạch đồ họa](../graphics/GRAPHICS_OVERHAUL_MASTER_PLAN.md), [festival.json](../../data/quests/festival.json) và [main_story.json](../../data/quests/main_story.json). Kiểm tra mã thực thi khi trạng thái ghi trong tài liệu khác nhau.

- [x] Mở trực tiếp năm ảnh trong [art_reference](../../art_reference). Dùng bảng dưới cho các phase sau.
- [x] Đối chiếu nhánh truyện, trụ cột, điểm, phiên bản lưu và tọa độ sau khi hiệu chỉnh va chạm.
- [x] Chụp cảnh cũ bằng renderer thật trước khi nối bố cục mới.

**Tài nguyên và tệp.** Dùng cảnh `scenes/neighborhood_gameplay.tscn`, `scripts/{festival_state,main_story_state,main_story_activity,main_story_point,quest_scene_point}.gd` và atlas hiện hành. F0 chỉ tạo ảnh đối chứng và hồ sơ mỹ thuật này.

**Nghiệm thu và kiểm thử.** Mỗi quan sát dẫn đến một quyết định kiểm tra được ở 640×360. Ảnh đối chứng [Before](../screenshots/mid_autumn/before.png) tái hiện tiệc cũ lúc 19:00, Cô Lan và Bà Sáu, hai trạm Bếp và Trang trí, không có giỏ phụ. Máy đặt tại (464,551), người chơi tại (464,613). So với Basic và Maximum cùng giờ, cùng máy. Xe, chim và nhịp chớp mắt có thể khác hình.

### Đọc hình MELAN

| Ảnh | Quan sát trực tiếp | Áp dụng ở sân chung |
|---|---|---|
| [1 · Ngõ phố](../../art_reference/1.jpg) | Lối bê tông sáng tạo chữ T giữa sân đất và nhà ngói lam. Mỗi hàng ngói có gờ sáng, bụng dịu và chân tối. Mảng gỉ ở cửa tôn, hộp điện, sọt chai và xe dồn sát mép. Bóng mái xiên cắt ngõ, bánh xe và chân người có bóng sát nền. Người đi ngang đọc được nhờ tay, gối và gót tách nhau. Dãy ô vật phẩm chiếm chân màn hình. | Giữ nền gạch giữa sân ít tương phản. Dồn giỏ, ấm, ghế vào mép quầy. Cho người đi cắt qua vùng sáng, tránh xếp chân khách dưới hotbar. |
| [2 · Sân tối](../../art_reference/2.jpg) | Ô gạch lớn dẫn mắt ngang qua hàng cửa xanh, ghế sắt và lan can đỏ. Hai vùng sáng đỏ chồng nhau làm đổi màu nền lẫn nhân vật. Rìa tối gần đen, đài nước lùi về góc. Thanh trạng thái, biểu tượng và ô đồ giữ độ sáng riêng. | Dùng vùng vàng hẹp xen trăng tím để tách người khỏi nền. Giảm cường độ phần giao, bảo toàn màu da và vật cầm. Giữ HUD ngoài CanvasModulate. |
| [3 · Mặt tiền nắng](../../art_reference/3.jpg) | Mảng gạch hoa gió đỏ cam, cửa chớp vòm xanh và bậc thềm đặt nhịp trên tường vàng. Vữa tróc thành cụm ở góc và chân dầm. Lối đất nhạt giữa cỏ ô liu hướng tới hai người, trong khi vệt cỏ và đá nhỏ phá sự lặp. Giao diện rút về góc. | Tận dụng ba mặt tiền và bảng trà đá. Dây bám mép mái, giữ cửa nhìn thấy. Tạo độ cũ ở đốt tre, nếp vải, chân bàn và viền gạch. |
| [4 · Phòng đọc](../../art_reference/4.jpg) | Nền gạch bông dày nhưng đồng sắc. Mặt bàn sáng, yếm dày, chân và bóng tối dần. Sách, lon, ghế thay đổi giữa bốn bàn. Tủ sát tường, người nói đứng ở khoảng trống. Khung thoại giấy ấm nằm dưới cảnh, tên người có dải riêng. | Chia vật liệu thành mặt trên, cạnh trước và bóng. Thay hướng khay, chén và hoa văn theo bàn. Chừa dải dưới cho tên và hai dòng thoại. |
| [5 · Đám đông](../../art_reference/5.jpg) | Tôn có vệt ô-xít dọc, lan can đổ bóng thành sọc, ghế xếp theo tường. Trẻ đứng lệch nửa thân, nhận ra từng người qua tóc, cổ áo và vai dù bị che chân. Nhắc phím sát người. Hộp thoại sáng, tên nâu đỏ, dấu tiếng Việt và mũi tên tiếp tục rõ trên nền tối. | Xếp hàng so le theo chân, chừa khoảng cho dấu nhiệm vụ và mặt trẻ. Giữ phông tiếng Việt của dự án, thử dòng có nhiều dấu. Bỏ qua mọi chữ nhận diện và watermark trong mẫu. |

**Mật độ và tỷ lệ.** Quan sát theo cụm pixel, không suy ngược độ phân giải nội bộ từ JPEG. Người đứng trong ảnh 1–3 cao khoảng 1/8 chiều cao hình, đầu và tóc chiếm khoảng một phần ba người. Ảnh 4–5 cho thấy vai và mặt vẫn đọc được khi chồng lớp. Viền ngoài đậm liền ở tóc, giày, mái và gầm đồ. Mép hứng sáng dùng viền màu mềm hơn. Mảng vải phẳng rộng, gỗ có vân đứt, kim loại dùng điểm lóe ngắn. Các chi tiết dày tập trung quanh chức năng sử dụng, khoảng đi tương đối trống.

### Art Direction · Detailed Vietnamese Nostalgic Pixel Art

Góc nhìn 3/4 từ trên xuống. Giữ lưới 32×32, khung người 40×40, chân quanh hàng 34, điểm neo dưới giữa. Một pixel hình tương ứng một pixel viewport. Dùng nearest và phóng nguyên lần. Vẽ viền chọn lọc 1 px, ba đến năm cấp sáng và cụm thủ công. Người xem cần nhận ra lân, đèn và mâm ngay ở 1×. Tất cả hình tạo mới phải nguyên bản. Chỉ tham khảo chất lượng, không cắt sprite, sao nhân vật hay dựng lại bố cục mẫu.

| Chức năng | Tối → trung → sáng | Quy tắc |
|---|---|---|
| Viền, gỗ và tre | `#291E2C` · `#68423F` · `#A46849` · `#F3D391` | Mận thay đen đặc, ngắt sáng tại đốt và dây buộc |
| Sân và vôi | `#B19877` · `#EFD8AC` · `#FFF0CB` | Nền dịu, đáy chân ghế có bóng tiếp xúc |
| Tôn và trăng | `#383D55` · `#4E5686` · `#846F9C` · `#B9C9ED` | Tách mái xa với tóc, viền lạnh trên đồ sứ |
| Giấy kiếng, lân | `#792E42` · `#C44838` · `#FF9056` · `#FFDF91` · `#FFF0C2` | Giữ nan tối quanh lõi sáng, dành trắng cho điểm nhỏ |
| Lá và ngọc | `#31544D` · `#536B40` · `#929F55` · `#DEE576` | Lá chuối, bưởi và men ấm trà tách khỏi nền đỏ |

Nắng xế từ trên trái, bóng kéo xuống phải. Đêm giữ bóng sát nền, bóng phụ lệch theo đèn. Hạn chế blur và bloom, để lõi đèn, mặt người và dấu tương tác có độ tương phản riêng. Kiểm tra cả trời mưa, đổ sáng trên gạch và mức giảm hiệu ứng.

### Kiểm kê truyện và save

| Mốc | Trạng thái kiểm chứng |
|---|---|
| `story_01–03` | Làm quen, Tuấn, sân chung và đường ra chợ. Các nhiệm vụ giao bánh và mèo đi qua cơ chế legacy. |
| `story_04–06` | Giúp sạp, ghép công thức, quầy thử và ảnh. Giữ việc nước mắm và ba phiếu chia xôi. |
| `story_07–09` | Ảnh, thư, hai đường tìm người nhận, dọn và kê bàn qua `clear_yard`, `restore_yard`. |
| `story_10–11` | Phân công `serve/self_serve`, hai khách trong ba, hai trạm trong ba. F1 bày trạm còn lại khi mở hội, không ghi đáp án thay người chơi. |
| `story_12` | Mã vẫn chạy `start_festival → join_festival → closing`, chia xôi hoặc chơi ô ăn quan, bảng kết và xem lại ảnh. F1 dùng cờ đầu để bày sân. |
| `fest_01–03` | Chuyện sân, đèn sao và bọn trẻ. Có lựa chọn chi phí hoặc giúp làm đèn. |
| `fest_04–06` | Hòa giải hai sạp, ghép công thức, thử chè và bánh. Kiểm thử bao gồm nhánh và nhận thưởng một lần. |
| `fest_07–10` | Trống, điện, hòa giải và lựa chọn nhịp của cậu bé đã có bước và kiểm thử trạng thái. Hoạt cảnh biểu diễn còn ở F4–F5. |
| `fest_11–15` | Bảng J duyệt cả năm việc. Có bước giấy phép, tập lân, góp món, khai hội và treo đèn. Các mục này chưa khai báo điều kiện `after_*` hoặc `unlock_any`. `fest_12` đang chọn phương án. `fest_14` có `check_board/open_party` và hai cặp lựa chọn. Chưa thấy kiểm tra `party_open()` khi khai hội hay thay chuỗi `story_12` bằng sáu cảnh. |
| Hậu tiệc | Chưa có `party_done` trong mã lưu hoặc runtime. `closing` cho phép xem lại. Mẫu After party chỉ thử bố cục. Giữ save v3, `quests.main_story` v5 và `quests.festival` v2. Không sửa dữ liệu hoặc công nhận thêm Phase truyện. |

Năm trụ trong `party_open()` cần các việc đã nhận thưởng. Món ăn cần 04 và 05, đèn cần 08, lân cần 07 và 12, pháo hoa cần 11, đoàn kết cần 01 và 09. Sáu việc P là 02, 03, 06, 10, 13, 15. `sparkle()` đếm mỗi việc đã nhận thưởng đúng một lần, tối đa 6. Dù có 0 điểm, cả sáu đoạn kết vẫn thuộc tiêu chí F5. Giữ các đóng góp Q14, Q15, thân tình Cô Lan và lựa chọn của người chơi.

## F1 — Festival Layout & Preview System

**Phạm vi.** Dàn cảnh trong sân hiện hữu, dùng `WorldClock`, lớp nhà, đạo cụ, NPC và nhóm tối đa chín đèn đường của gameplay. Toàn bộ tọa độ dưới đây là pixel cục bộ của Khu phố. Xem [sơ đồ trong preview](../screenshots/mid_autumn/layout.png).

- [x] Phân tám khu, giữ lối giữa, giao lộ phía nam và toàn bộ hình va chạm.
- [x] Nối `FestivalLayout` vào `MainStory.refresh()`. Dừng hiển thị khi vào nhà hoặc chunk rời vùng hoạt động. Dùng đúng khách mời, trạm và giỏ đóng góp.
- [x] Dựng scene preview riêng, 12 mẫu và ba mức điểm, có sơ đồ và chụp ảnh.
- [x] Chạy renderer, mở ảnh, sửa dây treo rời mái, khách sau mái quầy, ghế che bàn cờ và cây che món. Chụp lại cảnh ở 1× và xem chi tiết ở 2×.

| Khu | Neo hình ảnh | Cách sử dụng |
|---|---|---|
| Cổng chào | (321,524) | Biển phía tây, dây cờ dọc mép bồn hoa |
| Lân và trống | (427,591) | Dùng sân trống trước bàn trà sau khi đoàn trẻ đi qua |
| Mâm cỗ | (491,568) | Mặt bàn trước bồn cây, kê sát bếp, dành chỗ cho khay |
| Chè và bánh | (595,573) | Quầy phía đông, Cô Mận đứng trước mái, Bà Sáu theo danh sách mời hiện tại |
| Ô ăn quan | (405,562) | Ghế thấp bên trái, ngay dưới cờ |
| Trà và chuyện trò | (432,565) | Tận dụng quán, bàn đỏ và ghế có sẵn |
| Rước đèn | (370,602) → (405,602) → (447,606) → (489,606) → (539,607) | Tuyến ngang phía nam sân, không xuống làn xe |
| Ảnh chung | (464,594) | Tái sử dụng lòng sân, xếp hàng so le quanh người chơi |

**Tương tác.** Tốc độ đi/chạy 140/196 px/s. Thân va chạm 16×12 lệch xuống 6 px, bán kính điểm truyện 21 px. Trong dữ liệu, `festival` là (456,535) và `flags` là (442,554). Cả hai được `nearest_walkable_position()` đưa về (464,560). Đây là lý do cần tách vị trí hình ảnh và vùng E. Giữ `game` (405,562), `food` (497,560), `shared_yard` (477,595), `tuan` (447,606). Điểm chuẩn bị ở Công viên, trường và chợ vẫn ở Region gốc. Kiểm tra lại khả năng chọn khi hai việc cùng hoạt động ở F5.

**Tài nguyên và tệp.** [Bố cục](../../scripts/festival_layout.gd), [điểm truyện](../../scripts/main_story_point.gd), [điều phối truyện](../../scripts/main_story_activity.gd), [dấu tương tác](../../scripts/quest_scene_point.gd), [quản lý vùng](../../scripts/area_manager.gd), [đèn đường](../../scripts/area_street_details.gd). F1 ghép lại `assets/block/{districts,street_props}.png`, `assets/characters/residents/`, bảng `plaque.png` và đèn hiện có. Bàn cờ, món và cờ nhỏ đang dùng nét vẽ cũ của trạm trong lúc chờ F2. Chưa sản xuất atlas riêng.

**Mức rực rỡ.** Quy ước mỹ thuật theo điểm hiện tại. Basic 0 có cổng, bàn, khách đã mời và đèn cơ bản. Enhanced 1–5 thêm một dây, đèn và khay. Maximum 6 thêm dây phía mái, đèn và giỏ. Mẫu giữa dùng 3 điểm. Số khách bổ sung và thời lượng pháo hoa dành cho F4–F5. Mọi mức đều giữ sân diễn và đường rước.

### Chạy preview

[Scene](../../tests/festival_visual_preview.tscn) · [GDScript](../../tests/festival_visual_preview.gd) · [Trình khởi chạy](../../tests/festival_visual_preview.py). Trên Windows, mở PowerShell tại thư mục dự án. Có thể bỏ `--godot $godot` khi Godot đã có trong PATH.

```powershell
$godot = "$HOME\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
python -B tests/festival_visual_preview.py --godot $godot
python -B tests/festival_visual_preview.py --godot $godot --check
python -B tests/festival_visual_preview.py --godot $godot --capture
```

Lệnh đầu cho phép xem tương tác. Hai lệnh sau kiểm tra headless và cập nhật bộ PNG. Mỗi lần chạy mở tiến trình trong thư mục tạm `festival-test-*`, tự dọn khi kết thúc. Scene kiểm tra đường dẫn `user://` và từ chối hồ sơ đã có save trước khi tạo gameplay. F6 trực tiếp trong editor với hồ sơ thường sẽ bị chặn. Không cần đặt node trong editor. Không gọi nhận việc, hoàn tất, cấp thưởng hoặc ghi cờ truyện. Thay đổi giờ chỉ cập nhật ánh sáng, đã chặn tín hiệu thời gian gây thay đổi nhiệm vụ theo lịch.

| Phím | Hành động |
|---|---|
| ← / → | Lùi hoặc tiến một mẫu, quay vòng ở hai đầu |
| G / H | Bật sơ đồ tám khu ở 1× / ẩn hoặc hiện bảng preview |
| P / Z | Tạm dừng, tiếp tục / chuyển 1× và 2× |
| S / Esc | Lưu PNG sạch có mốc thời gian / thoát |

**Ảnh yêu cầu và kết quả F1.** Ảnh thật từ viewport, các mẫu dàn vị trí còn thiếu chuyển động và VFX.

| Hiện trạng và thời điểm | Điểm và hoạt động | Khung hình kết |
|---|---|---|
| [Before](../screenshots/mid_autumn/before.png) | [Basic](../screenshots/mid_autumn/basic.png) | [Lion dance](../screenshots/mid_autumn/lion_dance.png) |
| [Preparation](../screenshots/mid_autumn/preparation.png) | [Enhanced](../screenshots/mid_autumn/enhanced.png) | [Fireworks](../screenshots/mid_autumn/fireworks.png) |
| [Sunset](../screenshots/mid_autumn/sunset.png) | [Maximum](../screenshots/mid_autumn/maximum.png) | [Group photo](../screenshots/mid_autumn/group_photo.png) |
| [Night](../screenshots/mid_autumn/night.png) | [Lantern parade](../screenshots/mid_autumn/lantern_parade.png) | [After party](../screenshots/mid_autumn/after_party.png) |

**Nghiệm thu và kiểm thử.** Kết quả `Outdoor world ready.` rồi `Festival preview OK. 12 views, unchanged anchors and progress, walkable parade.` Kiểm tra từng pixel dọc các đoạn rước bằng truy vấn địa hình của AreaManager, so vị trí sáu điểm, ví, kho đồ và trạng thái quest qua các mẫu. Kiểm tra đổi cảnh lúc dừng, quay vòng, HUD, sơ đồ và zoom. Đây là kiểm tra hình học, chưa đo thời gian đi của đoàn NPC. Trong game đi đến sân ở story_11, hoàn tất hai trạm, mở hội, ra khỏi vùng rồi quay lại. Khách đúng lời mời, nút E và đường đi vẫn dùng cơ chế cũ.

- `main_story_smoke.gd`, `festival_story_smoke.gd`, `atmosphere_smoke.gd` đều in `Failures: 0`. Chạy trong hồ sơ thử theo AGENTS. Bài festival kiểm tra đến fest_10 và migration, chưa phủ toàn bộ fest_11–15.
- Kiểm tra biên dịch 94 script, 0 lỗi. Kiểm tra tham chiếu dự án đạt 0 lỗi và 0 cảnh báo. Một số lượt headless báo kho chứng chỉ Windows và tài nguyên còn giữ lúc thoát. Lượt chụp D3D12 kết thúc sạch. Chưa đo FPS dài hạn.
- Giới hạn F1 gồm chỗ đứng đội lân, hướng nhìn pháo hoa, ảnh nhóm và bố cục hậu tiệc được đặt riêng để xem. Chưa có đầu lân, pháo hoa, nhịp bấm, cảnh chuyển liên tục hoặc trạng thái hậu tiệc lưu được.

## Quy trình duyệt hình F2–F6

Ở từng phase có thay đổi hình ảnh, chạy Godot 4.7.2 với renderer thật. Chụp gameplay hoặc preview vào [thư mục ảnh](../screenshots/mid_autumn), mở ở 1×, soi 2× nearest, đánh giá đường đi, nét, che khuất và tương phản. Sửa rồi chụp lại. Ghi thời điểm, mức điểm, renderer và kết quả vào EXECUTION STATE. Nếu không render được, ghi nguyên nhân và để trống phần xác nhận hình. Dùng ảnh game làm bằng chứng và giữ riêng Before.

## F2 — Pixel Art Asset Production

**Phạm vi.** Vẽ bộ Trung thu gốc. Đề xuất đèn tay 12–16 px, đèn treo 16–24 px, bàn 32–48 px, cổng ghép nhiều phần theo khoảng trống 112 px, chân người theo khung 40×40. Đo lại ở đúng tỷ lệ trước khi chốt.

- [x] Vẽ đèn ông sao, tròn đỏ và vàng, cá chép, thỏ, kéo quân, dây cờ, dây đèn, cổng tre và bảng tiếng Việt tách chữ.
- [x] Vẽ bàn ghế, khăn, khay bánh nướng, bánh dẻo, chè, xôi, mâm ngũ quả, chó bưởi, chén đĩa, bình trà và quầy phục vụ.
- [x] Tách đầu, thân lân, trống và dùi. Vẽ mặt nạ giấy bồi Ông Địa, chong chóng, giỏ đồ chơi, hai tư thế trẻ, hạt sáng, đom đóm và hai hình pháo hoa.
- [x] Thay tranh dùng tạm của F1 trong sân hội, giữ neo tương tác và ghi chỉ mục atlas.

**Tài nguyên.** [Công cụ vẽ](../../tools/generate_festival_art.py) tạo [atlas](../../assets/festival/festival.png), [chỉ mục](../../assets/festival/festival.json) và bảng kiểm ảnh. Mã vẽ nguyên bản có hỗ trợ AI, dùng Pillow sẵn có của dự án. Không đọc bitmap nguồn hoặc ảnh MELAN. Chạy `python -B tools/generate_festival_art.py` rồi để Godot nhập lại PNG. Không có bước đặt node thủ công.

**Chỉ mục.** PNG RGBA 512×256, 30 giá trị RGBA gồm trong suốt và bóng, 512 KiB khi giải nén ở RGBA8. Mỗi mục `sprites` ghi [x, y, rộng, cao, neo X, neo Y] bằng pixel, cách mép 2 px, lọc nearest, không mipmap, nén lossless. Dùng tên thay tọa độ cố định để có thể đóng gói lại. Ví dụ cổng 112×84, biển 108×22, bàn chính 48×28, khung trẻ 40×40 neo (20,34). Va chạm thuộc gameplay.

**Tích hợp.** `FestivalLayout` đọc cấu hình trạm, giỏ Q15 và bánh Cô Lan khi cập nhật. `MainStoryPoint` giữ dấu E cùng hình cũ cho Before. Đèn dùng nguồn sáng hiện có, bỏ hình bóng đèn chung ở vị trí đã có sprite hội. Giữ ghi nhận thưởng, điểm, tọa độ, JSON nhiệm vụ và phiên bản save. Trong preview bấm **T** để đổi xôi/cờ nắng và trà/cờ lá. Lệnh chạy, thư mục tạm và các phím khác ở F1 giữ nguyên.

**Nghiệm thu.** Đã xem hình 1× ở 640×360, soi 2× và 4×. Đã tách chữ khỏi hình cổng, sửa thứ tự vẽ và khoảng thở hai bên dấu tiếng Việt, đặt giá dưới khay, tách mâm khỏi cây và sửa nhãn chồng nhau trong bảng sprite. Dùng mặt sáng, trung sắc, viền và chân tối cho đồ vật. Các mẫu lân, đoàn trẻ và pháo hoa chỉ thể hiện tư thế và hình dáng ở F2. Pháo hoa đang chồng trên phần đường phía trên để duyệt sprite. Chuyển cảnh, lớp trời, chuyển động và nhịp biểu diễn còn ở F3–F5.

**Kiểm thử.** Tái sinh hai lần cho cùng hash PNG, JSON và bảng ảnh. Kiểm tra kích thước, alpha và màu bằng `asset_report.py` đạt. Godot đọc lại mép trong suốt, neo và mipmap của cả 43 mục. `--check` và `--capture` báo `Festival atlas OK. 43 regions, both station variants.` Kiểm tra tham chiếu 378 tệp không có lỗi hoặc cảnh báo. `main_story_smoke`, `festival_story_smoke`, `atmosphere_smoke` đều có 0 ca thất bại. Một số lượt headless báo kho chứng chỉ Windows và tài nguyên còn giữ lúc thoát. Lượt chụp bằng D3D12 kết thúc sạch.

**Ảnh F2.** [Bảng 43 sprite trên hai nền](../screenshots/mid_autumn/asset_contact_sheet.png) · [Chuẩn bị](../screenshots/mid_autumn/preparation.png) · [Cổng và quầy ở 1×](../screenshots/mid_autumn/maximum.png) · [Cổng 2×](../screenshots/mid_autumn/layout_detail.png) · [Quầy 2×](../screenshots/mid_autumn/stall_detail.png) · [Xôi và chè](../screenshots/mid_autumn/food_table.png) · [Ấm trà](../screenshots/mid_autumn/food_tea.png) · [Cờ lá](../screenshots/mid_autumn/leaf_flags.png) · [Đội lân](../screenshots/mid_autumn/lion_dance.png) · [Rước đèn](../screenshots/mid_autumn/lantern_parade.png) · [Pháo hoa](../screenshots/mid_autumn/fireworks.png). Các liên kết ảnh preview ở F1 dùng chung bộ PNG mới nhất.

## F3 — Lighting & Environment Composition

**Phạm vi.** Dựng chuyển sắc chiều sang đêm, đèn bật theo nhịp và bề mặt nhận sáng.

- [x] Chuyển hoàng hôn sang nền trăng xanh tím theo đồng hồ. Bật dây theo thứ tự từ cổng đến quầy.
- [x] Tách lõi, vùng hắt, bóng chân và bóng xiên. Tái dùng nhóm đèn gần máy, kiểm tra phản chiếu mưa và mặt bàn.
- [x] Điều chỉnh mức giảm hiệu ứng, bảo vệ mặt người, dấu E, chữ và vật phẩm.

**Ánh sáng.** [WorldClock](../../scripts/world_clock.gd) điều chỉnh màu trời ngoài trời ở 19:00 và 21:00 cho tất cả Region. [Sân hội](../../scripts/festival_lighting.gd) dùng giờ có phần lẻ để tăng sáng mỗi nhóm trong 7 phút. Cổng bắt đầu lúc 18:00, dây cao lúc 18:04, ba mái lúc 18:08, 18:16 và 18:24, bàn lúc 18:18, quầy lúc 18:32. Tính trực tiếp theo giờ giúp dựng lại đúng cường độ khi quay về. Đây là ánh sáng của sân đã bày, chưa có đoạn phim khai hội.

**Bố cục.** [Nhóm PointLight2D](../../scripts/area_street_details.gd) dùng mặt nạ theo tọa độ thế giới. Ánh trăng qua khoảng trống giữa mái và trên mép gạch, ánh hắt vàng cam ở hai trụ, hiên, bàn và dưới mái quầy. Giữ nan tối quanh lõi đèn. Bóng xiên từ trên trái đổ xuống phải, bóng ngắn đổi hướng theo nguồn gần bàn, bóng tiếp xúc nằm dưới chân đồ. Bóng dựng theo hình học của sân. Sáu vị trí gạch ướt lấy mẫu nguồn sáng theo độ ướt thực tế. Không thêm lớp phủ màn hình. HUD ở CanvasLayer riêng.

**Duyệt ảnh.** Đã mở ảnh 1×, [cổng 2×](../screenshots/mid_autumn/layout_detail.png), [quầy 2×](../screenshots/mid_autumn/stall_detail.png) và [mâm 4×](../screenshots/mid_autumn/food_table.png). Lượt đầu mất nét bánh và chén, mặt khách ở bàn trà tối. Đã hạ vùng sáng trùng nhau, kéo ánh hắt về hai chỗ ngồi, giảm đèn cạnh miệng cống và chỉnh ánh trăng ở gờ mái. Ảnh tổng dùng máy (464,551), người chơi (464,613), 640×360, mức 6/6, trời khô trừ ảnh mưa. Xe và chim có thể khác khung. [Ảnh HUD](../screenshots/mid_autumn/f3_hud.png) dùng camera bám người chơi và bật thử điểm Sân chung. Góc nâng của ảnh tổng sẽ đặt mặt người chơi dưới bảng E nếu bật HUD.

| Thời điểm | Ảnh từ viewport |
|---|---|
| 17:30–18:39 | [Hoàng hôn](../screenshots/mid_autumn/sunset.png) · [Cổng 18:07](../screenshots/mid_autumn/lantern_start.png) · [Mái 18:23](../screenshots/mid_autumn/lantern_middle.png) · [Quầy 18:39](../screenshots/mid_autumn/lantern_lighting.png) |
| 19:00 | [Basic 0](../screenshots/mid_autumn/basic.png) · [Enhanced 3](../screenshots/mid_autumn/enhanced.png) · [Maximum 6](../screenshots/mid_autumn/maximum.png) · [Giảm hiệu ứng](../screenshots/mid_autumn/reduced.png) |
| 19:00 đối chứng | [Maximum F2 gốc](../screenshots/mid_autumn/f3_before.png) · [F2 phía trên, F3 phía dưới](../screenshots/mid_autumn/f3_before_after.png). Ảnh Before F0 vẫn lưu riêng. |
| 21:00 | [Đêm khô](../screenshots/mid_autumn/night.png) · [Mưa 88%](../screenshots/mid_autumn/rain_night.png) |

**Chạy lại.** Dùng ba lệnh preview ở F1. Phím **R** bật hoặc tắt mức giảm hiệu ứng trong preview, mẫu cuối luôn dùng mức giảm. Để thử trong game, truyền `-- --reduced-fx` cho Godot. Chế độ này bỏ quầng, hai nguồn hắt mái phụ và bóng xiên, giữ bóng chân và ánh sáng chính. Tạo lại mặt nạ bằng `python -B tools/generate_lighting.py` rồi để Godot nhập PNG. Không cần đặt node thủ công.

**Kiểm thử.** `--check` in `Festival dusk OK. 211 minutes and mid-fade reload.` khi quét mỗi phút 17:30–21:00 và dựng lại sân lúc 18:19. Cả hai chế độ tự động in `Outdoor world ready.`, `Festival preview OK. 17 views, unchanged anchors and progress, walkable parade.` và `Festival atlas OK. 43 regions, both station variants.` Đã kiểm tra màu nguồn, số đèn, phản chiếu mưa, dấu E, ví, kho và tiến độ. `atmosphere_smoke` kiểm tra vào nhà, ra ngoài và Continue. `main_story_smoke` kiểm tra sân dỡ và nạp lại theo chunk, khách cùng phần đóng góp. Hai bài này, `festival_story_smoke` và `chunk_streaming_smoke` đều có `Failures: 0`. Bài chunk ban đầu thiếu quãng đi chéo 63 px ở tốc độ 140 px/s. Tăng thời gian giữ phím từ 0,63 lên 0,70 giây, giữ nguyên hai điều kiện vượt biên.

**Tải khung.** Trong lượt chụp D3D12, mỗi mẫu đo 30 khung với `--fixed-fps 60`. Maximum trung bình 17,41 ms/khung, tối đa 1.414 lệnh vẽ và 9 đèn. Mưa đêm 15,18 ms, 1.419 lệnh vẽ và 9 đèn. Mức giảm 15,14 ms, 1.350 lệnh vẽ và 7 đèn. Đây là thời gian thực giữa các khung preview, chưa đo FPS dài hạn. Kiểm tra tham chiếu 394 tệp không có lỗi hoặc cảnh báo. Một số lượt headless báo kho chứng chỉ Windows và tài nguyên còn giữ lúc thoát. Lượt chụp D3D12 kết thúc sạch.

## F4 — NPC, Animation & World Life

**Phạm vi.** Tạo sinh khí bằng động tác có nhịp nghỉ và phản ứng giữa các nhóm.

- [x] Chia cặp ngồi trà, trò chuyện, vỗ tay theo trống. Tách người cùng vai trò khỏi NPC đang hoạt động để tránh xuất hiện hai lần.
- [x] Cho trẻ rước đèn theo tuyến F1, tay giữ cán, đèn lắc nhẹ. Thêm gió, hơi chè và đom đóm.
- [x] Đồng bộ chân hai người múa với đầu, thân lân, dùi và mặt trống. Dựng pháo hoa pixel ở lớp xa phía trên mái.
- [x] Tạm dừng, cắt giảm hạt và ngừng hoạt động ngoài chunk. Dọn diễn viên khi rời cảnh.

**Thực hiện.** Sân đêm chạy vòng minh họa 30 giây, gồm rước đèn, múa lân, pháo hoa và nghỉ. Chưa gắn mốc truyện F5. Hai đến bốn trẻ tùy mức điểm đi trên tuyến F1, lệch nhịp bước và quay đầu, dừng khi gặp người chơi. Hai người ngồi trà luân phiên nâng tách, trò chuyện. Khán giả có độ trễ vỗ tay riêng. Dùi trống luân phiên theo nhịp 0,4 giây. Gió lay đèn, hơi chè tan dần, đom đóm chịu ảnh hưởng của mưa. Mức giảm bỏ đom đóm, giảm hơi và số chùm pháo. Nền trời riêng chỉ dùng cho góc pháo hoa để tránh che đường khi chơi tự do.

**Kiểm thử.** Chạy `python -B tests/festival_visual_preview.py --godot <Godot-console> --check`. Kết quả có `Outdoor world ready.`, `F4 motion OK.` và `Festival preview OK.`. Đã chạy 600 bước ở 60 Hz, kiểm tra điểm quay đầu và trở lại, chặn đường, tạm dừng, ba lần dựng lại và di chuyển sang chợ rồi quay về. Số node con trực tiếp của sân phục hồi. Đã kiểm tra 17 mẫu, 43 vùng atlas, 96 script và `festival_story_smoke.gd` (0 lỗi). Một số lượt headless báo kho chứng chỉ Windows. Lượt quay báo 4 đối tượng và 2 tài nguyên khi thoát, cũng gặp khi chạy kiểm tra biên dịch riêng.

**Ghi hình.** Thay `--check` bằng `--capture --f4` để dựng lại [video Godot](../screenshots/mid_autumn/f4.avi) và ảnh. Không cần chỉnh Editor. Đã xem khung hình D3D12 Forward+ ở 640×360, 24 fps, 360 khung. Ảnh [rước đèn](../screenshots/mid_autumn/f4_lantern_parade.png), [lân thấp](../screenshots/mid_autumn/f4_low.png), [lân cao](../screenshots/mid_autumn/f4_lion_dance.png), [bàn trà và khách](../screenshots/mid_autumn/f4_group_photo.png), [quầy chè](../screenshots/mid_autumn/f4_stall.png), [pháo hoa](../screenshots/mid_autumn/f4_fireworks.png) và [mức giảm](../screenshots/mid_autumn/f4_fireworks_reduced.png).

## F5 — Cinematic & Quest Integration

**Phạm vi.** Liên kết sáu đoạn với điều kiện thực tế, giữ lựa chọn và cho phép tiếp tục tự do. Phải giải quyết điểm chưa khớp trong kiểm kê F0 trước khi công nhận hoàn thành phần truyện.

- [x] Đối chiếu điều kiện mở fest_11–15, thứ tự story_10–12 và năm trụ. Xử lý đợi thêm, mở ngay hoặc muộn hơn, ngăn tự nhận thưởng.
- [x] Nối sáu đoạn theo bảng dưới. Duy trì chia xôi, chơi ô ăn quan, vai trò quầy, danh sách khách và đóng góp phụ.
- [x] Định nghĩa và kiểm thử `party_done`, migration cho save cũ đã kết truyện và trường hợp lưu giữa cảnh. Giữ hậu tiệc sau khi nạp chunk.
- [x] Cho phép xem lại và khôi phục input, đồng hồ, camera, HUD, khóa lưu đúng một lần ở mọi đường ra.

| Đoạn | Hành động chính | Điều kiện kết thúc |
|---|---|---|
| 1 | Hoàng hôn, cổng và dây đèn bật lần lượt | Cả sân đã sáng, khách vào vị trí |
| 2 | Bà Sáu và Cô Mận cùng bày mâm | Phản ánh lựa chọn món và người phục vụ |
| 3 | Trẻ rước đèn ngang sân | Đoàn ra khỏi khoảng biểu diễn |
| 4 | Múa lân và đánh trống | Bấm nhịp tùy chọn, bỏ qua vẫn diễn đủ |
| 5 | Pháo hoa và lời ước | Lựa chọn chỉ thay thoại |
| 6 | Ảnh tập thể, tiêu đề Một Góc Phố Nhỏ | Trả điều khiển, giữ đèn, bảng và bàn ghế |

**Đối chiếu.** Theo [kế hoạch 120 phút](../planning/MYHOMETOWN_120_MIN_PLAN.md) và [dữ liệu nhiệm vụ](../../data/quests/festival.json), story_10 phân công quầy và mời hai người. Story_11 cần hai trong ba trạm. NPC phụ trách trạm còn lại. Sau khi sửa sân, mở 11 và mở 12 nếu đã nhận thưởng 07. Hai lời mời và phân công mở 13, 15. Đã chuyển điều kiện 07 từ 06 sang 05 vì 06 là việc phụ cộng điểm, từng khiến Basic 0 điểm bất khả thi.

**Khai hội.** Story_12 cần hai trạm và toàn bộ năm trụ (04+05, 08, 07+12, 11, 01+09). E tại sân mở bảng hoặc tiếp tục 14 đã nhận từ J. Đợi chút nữa giữ bước kiểm tra. Mở ngay giữ giờ thật. Đợi tối đưa đến 19 giờ, nếu đã qua thì thêm 30 phút. Cảnh dùng ánh sáng riêng, tạm dừng thế giới và giữ nguyên tọa độ. Đồng hồ, camera, HUD và điều khiển được trả khi kết thúc. Phần chia xôi hoặc ô ăn quan và đối thoại kết của Tuấn vẫn chơi được sau ảnh. Ở sân có thể xem lại, luyện ô ăn quan và chia xôi sau khi kết truyện.

**Biến thể.** Điểm 0 / 1–5 / 6 cho 2 / 3 / 4 trẻ rước đèn, tăng số đèn, món và khách, pháo hoa dài 6 / 7,5 / 9 giây. Mọi mức đều có sáu đoạn. Lựa chọn quầy, trà hoặc xôi, góp món, làm đèn, nhịp trống và hòa giải thay đổi người, vật hoặc lời kể. Gõ E/A theo nhịp, Esc/B chỉ xem hoặc để tự diễn. Chọn lời ước bằng trái/phải rồi E/A, hết giờ dùng lựa chọn hiện tại. Không đổi thưởng. Giữ chế độ giảm hiệu ứng.

**Lưu và hậu tiệc.** Save ngoài v3 và story v5 giữ nguyên. `quests.festival` v3 lưu `party_done` và `wish`. Trước ảnh, bản lưu giữ quyết định mở tiệc và cho E xem lại từ đầu, không lưu camera, khóa hay bộ đếm khung. Sau ảnh mới cho nhận 20.000đ một lần qua J. Bản cũ đã khai hội được giữ hậu tiệc, không tạo thưởng mới. Bản cũ đã nhận tiền trước khi khai hội giữ cờ đã trả. [Trả điều khiển](../screenshots/mid_autumn/f5_control.png) và [sau Continue](../screenshots/mid_autumn/f5_continue.png) giữ đèn, bảng, bàn ghế. Từ 14 giờ đến trước 22 giờ có trẻ chơi, Bà Hai, Bà Sáu, thầy trò đánh trống và Tuấn tập lân. Dữ liệu tiến độ quyết định cách dựng lại sân khi nạp chunk.

**Kiểm chứng.** Chạy `python -B tests/festival_visual_preview.py --godot <Godot-console> --check` cho 17 mẫu. Thêm `--f5` để chạy hồ sơ story-test riêng. Thay `--check` bằng `--capture` và giữ `--f5` để chụp 640×360 D3D12 qua gameplay. Không cần sửa Editor. Bài F5 dựng điều kiện truyện bằng API, làm và nhận thưởng các việc tiền đề qua FestivalState, dịch chuyển tới sân, nhấn E và dùng nút nhiệm vụ thật. Ảnh lấy từ lượt 6 điểm. Kết quả `F5 party smoke failures: 0` cho ma trận 0, 1, 3, 5, 6. Đã thử bỏ từng trụ, hoãn, hai giờ mở, bỏ nhịp, bấm nhịp, ba điều ước, sự kiện phím và tay cầm giả lập, Continue trước/giữa/sau, xem lại, đổi chunk, kiểm tra tiền và đồ sau khi nhận lặp. Bộ truyện chính kiểm tra nhánh chơi, chia xôi, khách và đóng góp Q14/Q15. Đã chạy kiểm thử chuyển phiên bản save, story và festival. Một số lượt headless báo chứng chỉ và tài nguyên khi thoát.

## F6 — Visual Polish, QA & Screenshot Report

**Phạm vi.** Đóng lỗi mỹ thuật, đo renderer thật và lập báo cáo có thể mở không cần mạng.

- [x] Duyệt đường đi, bố cục khi bật HUD, thoại nhiều dấu, độ nét, màu da, bóng, độ sáng và trật tự lớp.
- [x] So sánh Before vs After và Basic vs Maximum ở cùng vị trí, thời gian, thời tiết và tỷ lệ. Đo FPS, khung chậm, draw calls và bộ nhớ trên thiết bị mục tiêu.
- [x] Kiểm tra hồi quy, chốt ảnh và liên kết. Tạo `docs/FESTIVAL_VISUAL_REPORT.html` với gallery, chú thích, cặp so sánh, môi trường, kết quả test và lỗi còn lại.

**Tài nguyên và tệp dự kiến.** PNG trong `docs/screenshots/mid_autumn/`, contact sheet từ atlas gốc, báo cáo HTML dùng liên kết tương đối, CSS và JS cục bộ. Cập nhật EXECUTION STATE ngay trong kế hoạch này.

**Nghiệm thu.** Báo cáo mở bằng file cục bộ khi ngắt mạng, không mất ảnh. Mỗi ảnh ghi rõ trạng thái, điểm, nguồn và renderer. Không dùng ảnh tham khảo hoặc concept thay khung game. Ghi rõ giới hạn chưa xác minh.

**Kiểm thử.** Chạy compile, preview, main_story, festival_story, atmosphere, save_v3 và chunk_streaming trong hồ sơ thử. Chạy tay ở 640×360, 1280×720 và 1920×1080, đối chiếu hai mức hiệu ứng, mưa, xem lại và hậu tiệc.

**Bộ ảnh bắt buộc.** Before · Preparation · Sunset · Lantern lighting · Festival overview · Food table close-up · Lantern parade · Lion dance · Fireworks · Group photo · After party · Basic vs Maximum · Asset contact sheet · Before vs After. Ảnh dàn cảnh F1 chưa phải bằng chứng nghiệm thu hiệu ứng cuối.

**Kết quả F6 · 22/12/2026.** Giảm quầng đèn, tách hai hàng chụp ảnh, thêm trăng và hai lớp mái nhà. Chụp lại bằng preview và gameplay 6 điểm. So sánh 19:00 khô ráo, giữ Before F0. Đã xem bảng 42 PNG và năm ảnh MELAN, kiểm tra chi tiết các cảnh chính ở 1× và vùng cắt 2× nearest. Chưa soi tất cả ảnh ở cả hai tỷ lệ.

**Đo tự động.** Chạy launcher với `--benchmark` trên ba kích thước, mỗi kích thước gồm Maximum, mưa, giảm hiệu ứng và hậu tiệc. 59,3–60,1 FPS, 5/1.080 khung trên 33,33 ms, đỉnh 57,39 ms, 1.449 draw calls và 122,2 MiB bộ nhớ tĩnh. Chưa chơi tay ở ba kích thước hoặc thử tải dài hạn. Xem [bảng đo, giới hạn và bộ ảnh](../FESTIVAL_VISUAL_REPORT.html).

### Kiểm tra lại F6 ngày 22/12/2026

- [x] Chạy lại festival_story, festival_party và main_story. Kiểm tra năm mức điểm, xem lại, Tiếp tục và nạp sân sau hội.
- [x] Chạy lại `tests/festival_visual_preview.py --benchmark` trên D3D12 AMD Radeon. Mỗi tỷ lệ có bốn cảnh × 90 khung. FPS trung bình từng cảnh 59,1–60,1. Số khung trên 33,33 ms lần lượt 1, 2, 1 ở 1×, 2×, 3×. Đỉnh 64,04 ms, 1.451 draw calls, 122,2 MiB tĩnh. Báo cáo HTML giữ số liệu lần đo trước.
- [ ] Chơi tay ba tỷ lệ, kiểm tra HUD ở lần xem lại và đo phiên dài.
