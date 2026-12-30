# Lộ trình hợp nhất cho Vertical Slice

## Phạm vi và tiến độ

Vertical Slice đặt trọng tâm vào một vòng chơi hoàn chỉnh giữa **Khu phố** và
**Chợ khu phố**. Người chơi gặp hàng xóm, hoàn thành việc, tăng danh tiếng và mức
thân thiết, gặp sự kiện trên đường, rồi quay lại xem khu vực đã thay đổi. Mục tiêu
phát hành gồm ba nhiệm vụ hiện có và **15 nhiệm vụ mới Q01–Q15**. Công viên là điểm
đến của nhiệm vụ mèo lạc. Các điểm quan sát mới nằm ở Khu phố và Chợ.
**Vertical Slice đã triển khai đủ Q01–Q15.**

| Lộ trình | Tiến độ đối chiếu với mã nguồn |
|---|---|
| Open World Phase 0–3 | Đã có scene gameplay chung, dữ liệu Region và công cụ biên dịch, 15 chunk được tải theo vị trí. |
| Open World Phase 4–7 | Đã có vòng đời NPC theo khoảng cách, save v3 đọc được v1/v2, hai nội thất, minimap, bản đồ lớn, khám phá vùng và mốc nhiệm vụ. |
| Open World Phase 8–10 | Đã có lịch NPC, mưa gió, xe và động vật, 9 Region và 12 lối nối hai chiều. `LifeRpg` xử lý hai việc làm, quà tặng, năng lượng, nhà ở, Chợ phiên và Đêm Trung thu. |
| Quest System Phase 0 | Đã đối chiếu kiến trúc, dependency, rủi ro, cách kiểm thử và cách phân kỳ trong tài liệu này. |
| Quest System Phase 1 | Danh mục cho ba nhiệm vụ gốc và 15 nhiệm vụ mới có kiểm tra dữ liệu. Mục tiêu tuần tự và song song, giao dịch túi đồ và ví, và lưu theo từng lượt đã vào game. |
| Quest System Phase 2–8 | Đã triển khai Q01–Q15, danh tiếng theo khu, thân thiết, nhật ký, ghim bản đồ, sự kiện mưa và ví, khám phá, ca phụ bán, cửa hẻm và phiên chợ. |
| Quest System Phase 9–12 | Lộ trình mở rộng sau Vertical Slice gồm truyện chính, huy hiệu, sinh hoạt mở rộng và hoàn thiện. |

Tài liệu dự án mở thế giới là `docs/world/OPEN_WORLD_MASTER_PLAN.md.txt` trong repo.
Nguồn của Quest System Master Plan là bản đính kèm có tiêu đề
**Master Plan — Open World Quest & Living World System**. Workspace hiện thiếu
tệp riêng mang tên `QUEST_SYSTEM_MASTER_PLAN.md`.

## Kiến trúc đã kiểm tra

- `project.godot` dùng Godot 4.7 và viewport 640×360. `MainMenu.tscn` gọi
  `SaveManager` rồi mở `scenes/neighborhood_gameplay.tscn`. Các autoload hiện
  có là `QuestManager`, `InventoryManager`, `WalletManager`, `SaveManager`,
  `AudioManager`. `AreaManager` và `LifeRpg` thuộc scene gameplay.
- `AreaManager`, `OutdoorLayout`, `ChunkStreamer` và `NpcStreamer` quản lý
  vị trí thế giới và vùng nạp. `data/world/world.json` giữ gốc Khu phố
  `[0, 0]`, Chợ `[48, -3]` theo ô 32 px. Cạnh nối ở cột 48, hàng 6–9.
  Có 8 NPC ở hai khu này. Mèo nhiệm vụ chạy trong `cong_vien`, dùng một node
  qua quá trình đuổi, bắt và theo người chơi.
- `QuestManager` giữ bốn trạng thái `0–3` và tín hiệu `quest_updated`.
  Mục tiêu mèo và nước mắm tiến một bước qua `progress_order`. Bánh mì sử
  dụng các lần chuyển trạng thái trực tiếp. Cách này phù hợp với ba nhiệm vụ
  hiện có, còn nhiệm vụ song song hoặc theo thời hạn cần dữ liệu tiến độ riêng
  theo ID mục tiêu.
- NPC gọi `complete_quest()` rồi cộng tiền vào ví theo giá trị trả về.
  `SaveManager` trì hoãn lần lưu từ `quest_updated` tới sau lượt xử lý đó.
  Năm ô mang theo và 14 ô ở nhà được lưu riêng. Vật giao nhiệm vụ không
  chiếm ô. Bà Sáu tặng thêm phiếu giao hàng sau khi nhận nước mắm.
  Cửa hàng và sinh hoạt dùng khoản ứng 25.000 đ cho nước mắm qua
  `get_fish_sauce_reserve()`.
- `DialogueManager` có gõ chữ từng ký tự, tín hiệu mở/đóng và nhập bằng **E**.
  `InteractionManager` quản lý vùng tương tác, bong bóng và khóa điều khiển.
  HUD ưu tiên nhiệm vụ cập nhật gần nhất. `WorldMapData` và sidebar bản đồ đang
  dùng danh sách ba ID cố định. Minimap và bản đồ dùng chung tọa độ mục tiêu.
- `WorldClock` có ngày và phút. `StreetWeather` cho biết mức mưa và giữ mưa,
  gió, độ ướt qua save. `StreetLife` quản lý thú, chim và xe theo khoảng cách.
  Bộ lập lịch sự kiện có điều kiện và cooldown, nhật ký sưu tầm, lựa chọn hội
  thoại và biến thể thế giới theo nhiệm vụ là những dependency bổ sung.

## Kiến trúc triển khai

Giữ `QuestManager` là nơi duy nhất quyết định tiến độ, trạng thái và lần nhận
thưởng. Danh mục JSON là dữ liệu tĩnh. Trạng thái phiên chơi gồm số đếm từng mục
tiêu, các mục đã xong và ID lượt nếu nhiệm vụ có thể lặp. Snapshot chỉ chứa ID
và giá trị serialize được.

```mermaid
flowchart LR
    A["NPC, vật thể, mua hàng hoặc khám phá"] --> B["Hành động được xác nhận kèm ID ổn định"]
    D["Danh mục JSON đã kiểm tra"] --> Q["QuestManager"]
    B --> Q
    Q --> P["Cập nhật các mục tiêu liên quan"]
    P --> H["HUD và mốc bản đồ"]
    P --> R["Sẵn sàng nhận thưởng"]
    R --> T["Kiểm tra sức chứa, vật phẩm và quyền nhận"]
    T --> S["Ghi một lần qua SaveManager sau giao dịch"]
```

```mermaid
flowchart TB
    W["AreaManager và danh mục Region"] --> A["Bộ nối sự kiện của scene"]
    C["Đồng hồ và thời tiết"] --> A
    I["DialogueManager và InteractionManager"] --> A
    A --> Q["QuestManager"]
    M["InventoryManager và WalletManager"] <--> Q
    L["LifeRpg và LifeState"] <--> Q
    Q --> U["Quest HUD, WorldMapData và Nhật ký"]
    Q <--> S["SaveManager / SaveFormat"]
    M --> S
    L --> S
```

- `QuestActivities` chuyển tương tác đã xác nhận thành hành động theo ID.
  Kho đồ cập nhật các mục tiêu sở hữu. Mua hàng chỉ tiến bước sau giao dịch
  thành công. Trò chuyện chỉ được tính khi đọc hết lời NPC.
- `QuestSlice` nằm trong `QuestManager`. Các nhóm `stages` mở theo thứ tự.
  Người chơi được chọn thứ tự các bước trong cùng nhóm. Trường `after` nối
  các nhiệm vụ với nhau và chỉ tham chiếu ID đã khai báo trước.
- Bản đồ dùng vị trí mới nhất từ bộ tải NPC và tọa độ đã khai báo của vật thể.
  Trạng thái cửa, ghế, gian chợ và hồ sơ trong sổ K được suy ra từ từng bước
  đã lưu. Địa điểm và tiến độ của ca làm việc tiếp tục có mặt ngoài vùng nạp.
- Điểm theo khu và phần thưởng theo nhánh được tính từ nhiệm vụ đã nhận
  thưởng. `LifeRpg` cộng điểm quan hệ mới vào điểm quà tặng hiện có. Sạp rau
  có giá theo quan hệ với Cô Mai. Gian chợ cuối tuần giảm giá bánh bao từ
  18 danh tiếng ở Chợ. 5 điểm mèo lạc được tính vào Khu phố.

### Định dạng dữ liệu và lưu game

`data/quests/core.json` hiện dùng schema 1 với `reward_money`,
`advance_money`, `reputation_reward`, nội dung HUD và `progress_order`.
Trình đọc kiểm tra phiên bản, ID trùng, dữ liệu số và từng bước. Ba chuỗi
tiến độ cũ được kiểm tra khi khởi động vì các NPC và hệ thống mèo vẫn gọi đúng
các mã đó.

`data/quests/vertical_slice.json` mô tả người giao, nơi trả, loại hành động,
nhóm mục tiêu và phần thưởng. Ví dụ Q05 có một nhóm với ba mục tiêu
`talk` trỏ tới Cô Mai, Chú Bảy và Cô Hạnh. Trình đọc kiểm tra NPC, vật phẩm,
Region, mốc, dependency, lựa chọn và thời gian. Bài kiểm thử kiểm tra tọa độ
ngoài trời với va chạm trong danh mục chunk.

- **Save cũ.** Giữ version 3, bốn giá trị enum, ID và `quests.quests`,
  `update_order`, `objective_progress` cho luồng cũ. Bổ sung trường tùy chọn
  `quests.vertical_slice` gồm các ID mục tiêu đã xong, lựa chọn, số lần nhận,
  thời điểm bắt đầu, mốc kế tiếp của sự kiện và nhiệm vụ đang theo dõi.
  `life`, `world_map`, `cat` và chuyển đổi v1/v2 tiếp tục dùng luồng tải hiện có.
  Khôi phục trạng thái trước khi đăng ký listener của scene để lần nạp túi đồ,
  đồng hồ hoặc Region ban đầu có nghĩa rõ ràng.
- **Thưởng.** Nhiệm vụ mới kiểm tra toàn bộ túi đồ sau tiêu thụ và cấp thưởng
  trên một snapshot dự kiến. Giữ quyền nhận theo ID nhiệm vụ và ID lượt, cập nhật
  ví, túi đồ và trạng thái trong một lượt đồng bộ, phát signal sau khi commit.
  Khi túi đầy, giữ trạng thái sẵn sàng và cho nhận lại khi có chỗ. SaveManager
  ghi toàn bộ snapshot sau giao dịch bằng luồng tệp tạm và backup hiện có.
- **Thời hạn.** Dùng ngày và phút trong game để lưu hạn, thời gian hồi và lịch
  xuất hiện. Luồng chạy dựa trên tick phút hay sự kiện đổi khu, mưa, hội thoại.
  Kiểm tra riêng các lần ngủ tới sáng và chờ đến giờ ở quầy. Lượt hết hạn có
  trạng thái phụ của lượt chơi và dùng lại bốn trạng thái quest cũ để giữ ABI.

## Dependency của 15 nhiệm vụ

| ID | Nhiệm vụ và mục tiêu chính | Hệ thống cần trước | Dữ liệu hoặc asset bổ sung |
|---|---|---|---|
| Q01 | Thiếu nguyên liệu · mua nguyên liệu ở Chợ, quay lại Cô Lan | Ghi nhận mua, cấp vật phẩm, trả nhiệm vụ | Rau thơm hoặc nguyên liệu có ID, icon, điểm bán |
| Q02 | Ba ổ bánh mì · giao tại ba điểm | Tiêu thụ từng đơn đúng người, đếm distinct target, chỉ đường | Ba điểm giao hoạt động với cửa/NPC hiện có, vật phẩm đơn hàng |
| Q03 | Bữa cơm chiều · mang rau về Bà Sáu | Kiểm tra sở hữu khi nhận và khi giao, sức chứa, thưởng | Hàng rau ở chợ, icon và lời thoại của Bà Sáu |
| Q04 | Chuyến hàng ra chợ · giao kiện của Cô Hoa | Vật phẩm nhiệm vụ, giao hàng xuyên Region, nhận thưởng một lần | Icon kiện hàng, tiểu thương nhận tại chợ |
| Q05 | Những người bạn ở chợ · gặp Cô Mai, Chú Bảy, Cô Hạnh | Signal hội thoại xác nhận, ba mục tiêu song song, thân thiết | Đoạn làm quen riêng cho mỗi người |
| Q06 | Chiếc ví thất lạc · chọn cách trả | Vòng đời sự kiện, ID lượt, lựa chọn lưu được, cooldown | Ví và các điểm nhận. Hệ quả dài hạn nối vào mốc biến thể |
| Q07 | Những chú mèo trong hẻm · quan sát 3 cá thể | Sổ tay, ID cá thể, tính đúng quan sát; cảnh thú tách mèo nhiệm vụ | Ba điểm và hồ sơ mèo, sprite phân biệt |
| Q08 | Một vòng khu phố · ghé năm địa điểm | Phát hiện theo landmark, tính mỗi địa điểm một lần | Năm mốc đi được ở khu phố và chợ |
| Q09 | Cơn mưa bất chợt · cất bốn ghế | Giao thời tiết, ID ghế, lượt sự kiện, thời gian hoàn thành đủ dài | Bốn ghế có trạng thái đã cất và lời thoại theo mưa |
| Q10 | Một ngày phụ bán · phục vụ một ca | Bộ tiếp nhận kết quả minigame, khóa nhập, thử lại, thưởng theo ca | Quầy tạp hóa và icon đơn hàng |
| Q11 | Chuyến giao hàng khẩn · tới đích trong hạn | Hạn theo ngày/phút, lưu và thử lại, đích đi được | Điểm giao và HUD thời hạn |
| Q12 | Người bạn ban đêm · tìm mèo trắng | Xuất hiện theo giờ, quan sát, gợi ý bí mật, lưu phát hiện | Sprite mèo trắng, điểm nấp có đường tới |
| Q13 | Sạp rau buổi sáng · sắp xếp hàng | Minigame và kết quả ca, cửa sổ giờ bắt đầu, lưu tiến độ | Rau, khay và bố trí sạp |
| Q14 | Bí mật con hẻm · ghép manh mối mở lối | Mục tiêu phụ thuộc, cờ thế giới, kiểm tra va chạm khi mở | Đạo cụ manh mối, biến thể lối hẻm |
| Q15 | Phiên chợ cuối tuần · chuẩn bị và dự phiên chợ | Ba tiểu thương, mục tiêu song song, lịch chợ và biến thể lưu được | Gian hàng và biển hiệu xuất hiện khi mở khóa |

Q01–Q15 có dữ liệu người giao, bước thực hiện và lời kết trong danh mục.
Các đoạn trò chuyện của Q05 và Q15 có lời riêng theo từng tiểu thương.
Kiểm thử chơi từ đầu đến cuối thực hiện qua phím J, E và các nút trong cảnh.

## Thứ tự triển khai

| Mốc thống nhất | Nội dung và phần Open World dùng lại | Kết quả hoặc điều kiện qua mốc | Độ phức tạp |
|---|---|---|---|
| 0 · Quest Phase 0 | Audit hiện trạng của cả hai lộ trình, xác nhận luồng Khu phố–Chợ | Báo cáo, dependency và hồi quy đã ghi nhận | Thấp |
| 1 · Quest Phase 1 | Danh mục JSON, kiểm tra tham chiếu, xử lý mục tiêu và nhận thưởng | Ba nhiệm vụ cũ qua hồi quy. Fixture tuần tự/song song, túi đầy, lưu và thử nhận lại đều qua | Trung bình |
| 2 · Quest Phase 2–3 | Danh tiếng theo khu, thân thiết, triển khai Q01–Q05 trên NPC và shop hiện có | 5/15 chơi được ngay sau khi bắt đầu hoặc tiếp tục, một tuyến qua lại giữa Khu phố và Chợ | Trung bình–cao |
| 3 · Quest Phase 4 | Nhật ký **J**, ghim mục tiêu và thông báo. Dùng mốc và khóa nhập hiện có | HUD/bản đồ xử lý nhiệm vụ mới ở 640×360, bao gồm NPC đang ngoài vùng nạp | Trung bình |
| 4 · Quest Phase 5–6 | Q06, Q09, Q07, Q08, Q12. Sự kiện có điều kiện và sổ tay **K** tận dụng clock, thời tiết và StreetLife | 10/15 hoàn chỉnh. Cooldown, tối trời, quay lại khu và tải save giữ đúng dữ liệu | Cao |
| 5 · Quest Phase 7 | Q10, Q11, Q13. Thêm kết quả minigame và tiến độ công việc qua `LifeRpg` | 13/15. Hủy, thử lại, hết hạn hay lưu giữa ca đều cho kết quả nhất quán | Cao |
| 6 · Quest Phase 8 | Q14 và Q15. Gắn cờ thế giới cho lối hẻm và phiên chợ, kiểm tra props khi chunk nạp lại | **15/15** với một thay đổi thấy được ở khu phố và một thay đổi ở chợ, kiểm tra từ Chơi mới và Tiếp tục | Cao |
| Sau Vertical Slice · Quest Phase 9–12 | Bốn chương truyện chính và Tuấn ở Phase 9, huy hiệu ở 10, sinh hoạt mở rộng ở 11, cân bằng và hoàn thiện ở 12 | 9 rất cao, 10 cao, 11 cao, 12 trung bình–cao. Mỗi mốc dựa trên bản slice đã ổn định | Theo mốc |

## Cách chơi và vận hành

- Nhấn **J** để mở danh sách, chọn nhiệm vụ và theo dõi trên bản đồ **M**.
  Đứng gần đúng người giao để nhận và trả nhiệm vụ. Nhấn **E** để nói
  chuyện với NPC hoặc tương tác với địa điểm có dấu vàng. Nhấn **K** để mở
  sổ tay với chín ghi chép thu thập được.
- Chiếc ví có cửa sổ xuất hiện ngẫu nhiên ban ngày tại Chợ. Mưa mở lời nhờ
  cất ghế dưới mái hiên. Sau khi nhận, người chơi có thể tiếp tục cất ghế
  khi mưa tạnh. Đồng hồ trong game tính hạn giao Q11 xuyên ngày và bỏ lượt
  đã quá hạn. Cô Hoa cấp lượt mới khi người chơi quay lại.
- Ca rau nhận trong khoảng 07:00–11:00. Bông xuất hiện 19:00–05:00. Phiên
  cuối tuần mở ngày 6 mỗi tuần, 08:00–12:00. Tại các điểm liên quan có
  nút chờ. Chờ làm thời gian trong game tiến lên và có thể làm Q11 hết hạn.
- `scripts/quest_scene_point.gd` vẽ quầy và đạo cụ. Mèo quan sát dùng các
  bảng màu lông riêng. Các vật phẩm có biểu tượng dưới `assets/items/`.
  Cửa hẻm đổi hình và bỏ va chạm khi chọn đúng chốt. Gian chợ đổi mái và
  treo cờ sau khi gặp đủ ba tiểu thương.

Nếu danh mục lỗi, menu tạm khóa Chơi mới và Tiếp tục để bảo vệ slot.
Khi quay về build cũ, dùng bản sao slot được tạo trước mốc do trình ghi
cũ chỉ giữ những trường nó biết.

| Rủi ro | Cách kiểm soát |
|---|---|
| Tiền hoặc vật phẩm được cấp lặp | Giữ hợp đồng tiền thưởng cũ cho ba NPC. Với nhiệm vụ mới, test nhấn E lặp, signal gọi lại, túi đầy và ghi save giữa các lần nhận. |
| Save hợp lệ có thể mất thông tin khi dùng bản cũ | Dùng một bản sao slot trước lúc thử build mới. Quay lui cùng code và dữ liệu của một mốc. Dùng bản sao trước mốc với bản cũ vì trình ghi cũ chỉ biết các trường đương thời. |
| Mục tiêu biến mất khi NPC hoặc chunk ngủ | Dùng ID ổn định, tọa độ danh mục và trạng thái ngoài scene. Kiểm tra unload, reload và Tiếp tục trong lúc có mục tiêu đang hoạt động. |
| Trộn danh tiếng đã kiếm với dữ liệu khu mới | Giữ tiến độ tổng cũ. Chỉ ghi điểm khu từ nguồn có Region xác định và tránh cộng lại điểm mèo mỗi lần Continue. |
| Sự kiện thời tiết hoặc đồng hồ làm nhiệm vụ kẹt | Ghi thời điểm theo ngày/phút. Các điều kiện hiện diện và thời hạn hoàn thành có quy tắc riêng. Kiểm tra qua nửa đêm, lúc ngủ và lúc mưa tạnh. |
| Đồ vật hoặc gian hàng lặp lại sau nạp chunk | Dùng ID vật thể và biến thể có đăng ký. Kiểm tra chỗ đứng, va chạm, hai lượt tải lại và lưu trong phiên. |

## Kiểm thử đã chạy

- Bắt đầu bằng Chơi mới và Continue. Chạy ba nhiệm vụ cũ, bao gồm đủ
  20.000 đ bánh mì, 15.000 đ và 5 điểm mèo, 25.000 đ ứng trước và 10.000 đ
  thưởng nước mắm. Đuổi mèo trong Công viên, dẫn qua vùng nạp và trả Bác Tư.
- Dùng thư mục lưu riêng cho v1, v2, v3 và dữ liệu lỗi. Kiểm tra trước và sau
  khi nhận thưởng, snapshot v3, khôi phục tiền ứng trước, túi đầy, ghi thất
  bại, retry, và New Game. Kiểm tra catalog thiếu ID, ID trùng, tài nguyên
  sai và quan hệ mục tiêu vòng.
- `tests/quest_slice_smoke.gd` kiểm tra đường nối hai chiều, khả năng đi
  tới từng địa điểm, nhiệm vụ Q01–Q15, lựa chọn có lưu, cất ghế sau mưa,
  làm sai đơn, lưu giữa ca, qua nửa đêm, nhận lại sau khi hết hạn, túi đầy,
  Tiếp tục và Chơi mới. Test xác nhận cửa, gian chợ và ghế giữ trạng thái
  sau khi tải lại.
- Godot 4.7.2 chạy 10 bộ hồi quy cũ, kiểm tra danh mục và Vertical Slice.
  Công cụ `build_world_chunks.gd -- --check` xác nhận đủ 15 chunk.
  Các bài thử dùng thư mục lưu riêng.
