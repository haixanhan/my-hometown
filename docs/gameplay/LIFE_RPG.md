# Sinh hoạt ở khu phố

Nhấn **F5** để vào game. Bảng việc làm nằm gần điểm xuất phát ở Khu phố,
chếch về đông nam. Nhấn **E** tại bảng để nhận việc. **L** mở sổ sinh
hoạt, hiện danh tiếng, công việc đang làm và các mốc có thể ghim lên
bản đồ.

## Lưu bút khu phố

Nhấn **K** hoặc **RB**, chọn **Lưu bút khu phố**. Ảnh đầu tiên được chụp khi đọc bảng chào. Khi có từ hai ảnh, sổ tự cuộn lên sau khoảng 1,6 giây. **Space / A** dừng hoặc tiếp tục, **↑ / ↓** hoặc D-pad chuyển ảnh, con lăn tua, **Home / X** xem từ đầu. **Esc / B** trở về Sổ tay. Đóng Sổ tay để tiếp tục di chuyển.

Ngoài tối đa 11 mốc hành trình, game chọn tối đa ba ảnh trong những lần ghé thăm Cô Lan hoặc Bác Tư sau khi giúp họ, mua bánh bao ở quầy Cô Hoa, tặng trà đá hoặc bán cá cho Chú Bảy. Các ảnh đời thường đã đưa vào sổ được giữ lại. Cùng người và hoạt động chỉ được xét một lần mỗi ngày. Không có phần thưởng, điểm số hay yêu cầu sưu tầm.

Ảnh thực chụp từ thế giới trong game, không có HUD. Các mốc truyện cũ hoặc mất ảnh dùng hình có ghi **Minh họa**. Muốn chuyển sang máy khác, sao chép cả thư mục [ảnh lưu bút](../technical/SAVE_MIGRATION.md#ảnh-lưu-bút) cùng bản lưu.

[Ảnh trong Godot](../screenshots/memory_roll/scroll.png) · [Kế hoạch và kiểm thử](../planning/ALBUM_KY_UC_KHU_PHO.md)

## Việc làm và năng lượng

| Công việc | Cách làm | Năng lượng khi nhận | Tiền công | Danh tiếng |
|---|---|---:|---:|---:|
| Giao bưu phẩm | Nhận ở bảng, giao tại Chợ khu phố. | 25 | 18.000 đ | +2 |
| Dọn công viên | Cần 5 danh tiếng. Thu dọn lối dạo, đưa rác đến điểm tập kết. | 35 | 26.000 đ | +3 |

Mỗi việc trả công một lần mỗi ngày. Việc đang làm có thể tiếp tục vào
ngày sau hoặc sau khi lưu game. Phần thưởng 5 danh tiếng của nhiệm vụ
tìm mèo được tính từ trạng thái hoàn thành, kể cả với lần chơi đã lưu
trước Phase 10.

Đi bộ luôn đạt 98 px/giây và không tốn năng lượng. Khi còn sức, giữ **Shift**
để chạy 137,2 px/giây. Mỗi 192 px chạy thực tế (6 ô) mất 1 điểm. Các đoạn
chạy ngắn được cộng dồn cả khi lưu và tiếp tục. Đứng yên hoặc chạy tại chỗ
khi bị tường chặn đều không tốn sức. Với 100 điểm, bạn có thể chạy liên tục
khoảng 140 giây trước khi tự chuyển về đi bộ.

Thanh năng lượng màu xanh khi còn 51–100 điểm, vàng khi còn 21–50,
cam khi còn 1–20. Khi hết sức, số điểm và viền thanh chuyển đỏ. Ăn uống
hoặc ngồi nghỉ để có thể chạy lại.

Nhấn **1–5** hoặc bấm vào ô tương ứng để dùng ngay. Nhân vật dừng lại
trong lúc ăn uống. Khi hoạt ảnh kết thúc mới trừ một món và hồi năng lượng.
Trà đá hồi 12, nước mía hồi 26, bánh bao hồi 34, bánh Trung thu hồi 45,
trái cây hồi 5. Khi đầy sức, người chơi giữ nguyên món. Bánh mì của Cô Lan,
nước mắm và các vật giao nhiệm vụ có chỗ riêng.

## Phở Gia Truyền Bác Năm

Sân quán có bốn bàn, mỗi bàn ba ghế. Đi theo lối giữa hai dãy bàn tới
quầy. Bàn phía dưới bên trái dành cho bạn và khách đi cùng. Bác Năm ưu
tiên bưng món cho bạn ngay cả vào giờ đông. Bữa ăn kéo dài 5 giây.

Ghé lúc 06:00–09:00 để gặp đông khách nhất. Bảy cảnh nhỏ quanh bàn ăn
diễn ra tự nhiên, mỗi cảnh tối đa một lần trong ngày. Chúng không khóa
điều khiển hay chiếm chỗ trong Lưu bút. Tiếng bếp, khách trò chuyện,
chén đũa và mưa trên mái bạt đi theo mức âm lượng SFX.

Từ Khu phố đi về phía chợ, rẽ xuống theo biển **Hẻm Quán Phở**. Nhấn **E**
bên đầu quầy để gọi món. Sau khi hoàn thành giao bánh mì cho Cô Lan,
bác mời một tô phở chín. Đang đầy sức thì ghé lại sau. Từ tô thứ ba có
thể gọi **Như mọi khi**, kể cả trên phiếu. Bác nhớ tô gần nhất, mức hành,
chanh, ớt và món kèm. Tô thứ 5 được tặng quẩy, từ tô thứ 7 có chuyện cũ.
Cứ đến lượt thứ 10, 20,… có thể chọn một tô chín miễn phí tại quán.

| Món | Giá | Hồi |
|---|---:|---:|
| Phở chín | 15.000 đ | 55 |
| Phở tái | 18.000 đ | 65 |
| Phở đặc biệt | 25.000 đ | 85 |
| Quẩy | 2.000 đ | 6 |
| Trà đá | 3.000 đ | 12 |

Sau khi phụ hai sạp bất kỳ trong **Buổi sáng ở chợ**, gặp bác nhận việc
**Nồi nước dùng buổi sớm**. Nhấn **J** để ghim từng điểm. Lấy quế và
hoa hồi ở giỏ của Cô Hạnh, gừng và hành tây ở giỏ của Cô Mai. Hai túi đã
trả tiền. Qua Xóm Vườn sang Cánh đồng, tìm hai luống buộc dây đỏ ở hai
bên chòi Bàu Sen. Nhấn **E** để hái, chờ 2 giây. Di chuyển hoặc Esc để
hủy. Bốn phần vào giỏ riêng theo thứ tự bất kỳ. Về quán giúp bác nấu ba
bước và nhận một bữa. Chọn sai chỉ cần thử lại bước đó.

Có thể đưa bác xem ảnh sau khi gặp chị Lụa. Giúp nấu xong trước khi chốt
giờ khai hội thì bác mang quầy ra sân và chụp ảnh chung. Sau kết truyện
còn có chuyện với Tuấn nếu đã dùng ít nhất hai tô. Ảnh trú mưa ở quán
và giao phở ngoài đồng dùng chung giới hạn ba cuộc gặp trong Lưu bút.

## Đặt món từ tiệm Cô Hoa hoặc quán phở

Sau khi trả nước mắm, Bà Sáu tặng 10.000 đ và một phiếu giao hàng.
Phiếu về nhà nếu cả năm ô đã đầy. Mang phiếu theo, nhấn phím số của
phiếu và chọn trà đá, nước mía hoặc bánh bao ở tiệm Cô Hoa. Chọn
**Chọn quán phở Bác Năm** để đặt một tô kèm quẩy, trà đá hoặc gọi riêng
quẩy hay trà. Một suất chiếm một ô khi cất. Hai nơi dùng chung một lượt
mỗi ngày, kể cả ngoài giờ mở cửa. Đóng phiếu hoặc thiếu tiền không mất lượt.

Phí tính theo giá niêm yết, gồm 20% cơ bản, thêm 5 điểm phần trăm sau mỗi
500 px khoảng cách thẳng đến nơi bán đã chọn (tối đa thêm 20 điểm). Từ 18:00
đến trước 22:00 cộng 10 điểm, từ 22:00 đến trước 06:00 cộng 20 điểm.
Tổng phí tối đa 60%. Giá chốt khi đặt, không trừ tiền lần hai khi nhận.
Trong nhà, khoảng cách tính từ điểm trở ra đường.

Chờ khoảng 10–30 giây chơi. Gần giờ giao, shipper chạy từ đường gần đó
đến chỗ bạn và chờ ngoài cửa nếu bạn đang ở trong nhà. Nhấn **E** để
ăn ngay hoặc cất vào thanh nhanh. Nếu túi đầy và năng lượng đầy, shipper
chờ đến khi bạn có thể nhận. Đơn đã trả tiền tồn tại qua lần tải game.

## Ghế nghỉ và trái cây

Mỗi khu ngoài trời có một ghế nghỉ trên hai bản đồ. Ghế sân chung vẫn
mở ghi chép trong sổ K. Nhấn **E** để ngồi, mỗi nửa giây thực hồi 1 điểm.
Chín khu dùng chung 20 điểm mỗi ngày, đủ hồi trong 10 giây. Nhấn **E**,
**Esc** hoặc di chuyển để dừng. Nếu đã hồi 5 điểm, bạn vẫn có thể hồi
15 điểm tại bất kỳ ghế nào trong ngày, kể cả sau khi lưu và vào lại.
Khi đầy sức, nhân vật vẫn ngồi và giữ lại phần chưa dùng. Biểu tượng ghế
chuyển xám khi dùng đủ 20 điểm. Vẫn có thể ngồi ngắm cảnh. Hạn mức
được làm mới lúc 00:00. Đứng lên rồi ngồi lại để dùng hạn mức ngày mới.

[Xem các khoảnh khắc nghỉ ngơi](REST_MOMENTS.md) để biết cách uống nước,
vuốt mèo và tìm những chỗ ngồi gần bờ sông.

Tìm quả chín trên cây và nhấn **E**. Thanh dưới gốc cây chạy 7 giây.
Di chuyển hoặc **Esc** hủy hái. Mỗi ngày, mỗi cây có 45% cơ hội ra 1–3 quả.
Xoài, ổi, mận, khế và cóc dùng chung ô Trái cây. Hái thành công có 20%
cơ hội gặp chủ vườn. Các mức phạt 0/2.000/5.000/10.000/20.000 đ có xác suất
lần lượt 25/25/25/15/10% trong số lần bị bắt, kèm trừ 1/1/2/3/5 danh tiếng.
Tiền ứng của Bà Sáu luôn được giữ lại. Danh tiếng sinh hoạt tối thiểu là 0.

## Chiếc cần câu cũ

Sau khi giúp hai sạp bất kỳ trong `story_04`, mở **J** để xem nhiệm vụ phụ
hoặc **L** để ghim Chú Bảy. Nói chuyện với chú ở chợ bằng **E** và chừa
một ô mang theo để nhận cần tre. Có thể cất cần vào tủ ở nhà.

1. Ghim đầu cầu gỗ ở Bờ sông. Nhấn **1–5** theo ô cần tre. Mỗi lần thả
   thành công tiêu hao 2 năng lượng, kể cả khi thu cần sớm bằng **Esc**.
2. Chờ 3–10 giây. Khi phao chìm và dấu **!** xuất hiện, nhấn **Space**
   trong 1,65 giây. Cá đầu tiên là cá rô đồng. Khi câu cá lóc hoặc cá chép,
   giữ để tăng lực, nhả để giảm. Tích lũy 1,35 giây trong vùng xanh
   trước khi hết 7 giây và tránh chạm hai đầu thanh.
3. Mang cá về khoe Chú Bảy để nhận 2 danh tiếng, vẫn giữ cá. Mở **L** xem
   số cá từng loài trong giỏ và tổng số từng câu. Giỏ chứa 10 con.
   Chú mua tối đa 5 con mỗi ngày, tính chung ba loài và đặt lại lúc 00:00.

| Loài | Giá bán | Nơi câu |
|---|---:|---|
| Cá rô đồng | 2.000 đ | Bờ sông, Xóm Vườn và mương Bàu Sen |
| Cá lóc | 5.000 đ | Dễ gặp ở mương và sau 18 giờ đến trước 6 giờ |
| Cá chép | 8.000 đ | Dễ gặp ở Bờ sông, nhất là khi mưa |

Từ lúc khôi phục góc sân đến trước khi chọn giờ khai hội, ghé sạp Chú Bảy
để góp cá một lần. Chọn 3 con bất kỳ (+2, dùng cá rẻ trước), 2 cá lóc (+3)
hoặc 1 cá chép (+4). Món cá chiên, bếp của Chú Bảy và lời thoại riêng
xuất hiện ở cả ba mức tiệc. Tổng thưởng tối đa là 6 danh tiếng.

[Thả cần](../screenshots/fishing/pier.png) · [Phao chìm](../screenshots/fishing/bite.png) ·
[Thanh lực](../screenshots/fishing/channel.png) · [Khoe cá](../screenshots/fishing/catch.png) ·
[Sổ cá](../screenshots/fishing/book.png) · [Bán cá](../screenshots/fishing/vendor.png) ·
[Góp cá](../screenshots/fishing/gift.png) · [Mâm cỗ](../screenshots/fishing/banquet.png)

Tạo lại đồ họa bằng `python -B tools/generate_fishing.py`. Chạy kiểm thử
trên Godot 4.7.2 trong PowerShell với hồ sơ riêng.

```powershell
$d = Join-Path $env:TEMP ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_STORY_TEST_ROOT = $d
godot --headless --fixed-fps 60 --path . --script tests/fishing_smoke.gd
```

Dòng cuối khi đạt là `Fishing smoke failures: 0`. Để chụp ảnh, chạy với
hồ sơ mới, bỏ `--headless` và thêm `-- --capture` ở cuối lệnh.

## Nhà và quan hệ hàng xóm

- Nhấn **E** cạnh giường để chọn ngủ đến 07:00 ngày tiếp theo. Ngủ hồi
  đầy năng lượng.
- Trong nhà mình, nhấn **I**, **Y** trên tay cầm hoặc **E** cạnh tủ.
  Kéo giữa 14 ô ở nhà và 5 ô mang theo. Kéo lên món cùng loại để gộp,
  lên món khác để đổi chỗ. Chuột phải tách nửa chồng, chọn ô đích
  để đặt. Dùng phím mũi tên hoặc D-pad và xác nhận hai lần để di chuyển.
  Đồ nhặt hay mua bên ngoài chỉ vào thanh nhanh.
- Nhà có sẵn bàn đèn, chậu cây, giá truyện tranh, bàn máy tính và TV.
  Các món này dùng để trang trí. Khi chơi tiếp, game giữ nguyên số tiền đã lưu.
- Đứng gần hàng xóm và mở **L** để tặng một ly trà đá. Mỗi người nhận
  một món quà mỗi ngày. Tặng quà tăng tối đa 3 điểm thân thiết mỗi lần.
  Từ 3 điểm, Cô Hoa giảm 20% giá trà đá và nước mía. Sau khi hoàn thành
  việc tìm mèo, Bác Tư có thêm lời thoại từ 6 điểm thân thiết.

## Chợ phiên và Trung thu

Từ Phase 6, [Đêm Rằm](../festival/MID_AUTUMN_FESTIVAL_MASTER_PLAN.md) ở sân chung theo cốt truyện. Chỉ Chợ phiên còn chạy theo tuần. Save cũ giữ bánh, danh tiếng và ngày đã nhận.

Nhấn **L** xem danh tiếng tổng, gồm điểm nhiệm vụ và công việc trừ điểm phạt,
tối thiểu là 0. Nhấn **J** rồi mở **Trung thu · Bảng Chuẩn bị** để xem chương trình.
Từ 20 điểm có rước đèn và múa lân, từ 50 điểm có thêm pháo hoa.
Chọn **Chuẩn bị thêm** để làm tiếp nhiệm vụ trước khi chốt giờ khai hội.
Điểm Rực rỡ 0–6 vẫn quyết định phần trang trí.

Lịch lặp lại theo chu kỳ bảy ngày trong game. Đồng hồ bắt đầu ở ngày 1
lúc 07:00. Mở sổ để ghim địa điểm, nghỉ tại nhà để qua ngày, hoặc chơi
đến nửa đêm để đồng hồ chuyển ngày.
Đến quầy sớm trong đúng ngày, bấm nút **Chờ đến** có ghi giờ mở để
chuyển tới khung giờ sự kiện trong ngày đó.

| Sự kiện | Giờ trong chu kỳ | Hoạt động |
|---|---|---|
| Chợ phiên tại Chợ khu phố | Ngày 2, 08:00–11:30 | Mua bánh bao 6.500 đ hoặc bán trà đá 1.000 đ một ly. |
| Đêm Trung thu tại Công viên (lịch sử, đã gỡ) | Ngày 3, 18:00–22:00 | Xem đèn lồng và nhận một bánh Trung thu cùng 2 danh tiếng mỗi kỳ. |

Việc mua sắm giữ lại khoản ứng trước nếu nhiệm vụ Bà Sáu đang chờ mua
nước mắm. Tiệm và chợ dùng chung túi đồ, ví tiền và danh mục vật phẩm.
Quầy Chợ phiên và mức giảm theo thân thiết áp dụng giá đã hiển thị
trên nút mua.

## Mã nguồn và lưu game

`LifeRpg` là node của scene gameplay. Node dùng `WorldClock` cho giờ
và ngày, `InteractionManager` cho điểm tương tác, `QuestManager` cho
danh tiếng từ nhiệm vụ, và bản đồ hiện có để ghim đường đi.
Các thao tác hoàn thành được ghi qua `SaveManager`. Trường `life`
tùy chọn của v3 lưu ngày, năng lượng, mức tiêu hao khi chạy, quan hệ,
tủ đồ, lượt việc và phần bánh đã nhận. Save thiếu trường này
khởi tạo ngày 1 và 100 năng lượng. [Định dạng save](../technical/SAVE_MIGRATION.md)

## File thay đổi

### Kiểm thử đồ mang theo và hồi sức

Chạy với Godot 4.7.2 trong PowerShell tại thư mục dự án.

```powershell
$d = Join-Path $env:TEMP ('errands-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_ERRANDS_TEST_ROOT = $d
godot --headless --path . --fixed-fps 60 --script tests/errands_smoke.gd
```

Dòng cuối mong đợi là `Errands smoke complete. Failures: 0`. Để chụp ảnh,
bỏ `--headless` và thêm `-- --capture` vào cuối lệnh. Ảnh lưu tại
`.godot/errands-*.png`. Dùng `python -B tools/generate_errands.py` sau
khi thay đổi bản đồ và biên dịch lại chunk để cập nhật điểm ghế và cây.

### Các thành phần

- `scripts/food_delivery.gd` tính tiền và điều khiển shipper.
- `scripts/player_activity.gd` điều khiển động tác dùng đồ, ngồi và hái.
- `scripts/orchard.gd` và `scripts/rest_site.gd` đặt ghế, tạo quả và xử lý sự kiện.
- `scripts/inventory_manager.gd` ghi thứ tự ô, tách đồ nhiệm vụ và chuyển đồ từ tủ cũ.

- File mới gồm `scripts/life_state.gd`, `scripts/life_rpg.gd`,
  `scripts/life_point.gd`, `scripts/ui/life_panel.gd`,
  `tests/life_rpg_smoke.gd`, tài liệu này và hai icon món ăn sinh bằng
  `tools/generate_life_items.py`.
- Scene nhà và các script gameplay, đồng hồ, nhân vật, tương tác,
  nội thất, bản đồ, nhiệm vụ, túi đồ, cửa hàng và save nối vào vòng sinh
  hoạt mới. Điểm quầy và bảng việc được tạo theo hệ tọa độ của các khu.
- Tài liệu tiến độ và hướng dẫn được cập nhật trong `AGENTS.md`,
  `docs/world/OPEN_WORLD_MASTER_PLAN.md.txt`, `docs/world/INTERIORS.md` và
  `docs/technical/SAVE_MIGRATION.md`.

[Lệnh kiểm thử Phase 10](../../AGENTS.md#phase-10-verification)
