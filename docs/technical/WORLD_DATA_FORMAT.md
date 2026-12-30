# Dữ liệu thế giới MyHomeTown

## Nguồn chỉnh sửa

- [world.json](../../data/world/world.json) khai báo phiên bản schema, ID thế giới, kích thước tile và chunk, Region xuất phát, gốc và tên hiển thị của từng Region, các đoạn nối ngoài trời và cấu hình streaming.
- [exploration.json](../../data/world/exploration.json) khai báo điểm khám phá. Mỗi điểm dùng ID ổn định, Region, vị trí pixel cục bộ, loại tương tác (`sign`, `lookout`, `rest` hoặc `shop`), tên và ghi chép.
- [atmosphere.json](../../data/world/atmosphere.json) đặt chi tiết theo Region
  bằng pixel cục bộ. `fixtures` dùng `[loại, x, y]` với `porch`,
  `lantern`, `kitchen`, `post` hoặc `globe`. Có thể thêm số thứ tư
  để treo bóng đèn cao hơn tâm vùng sáng theo pixel. Ví dụ
  `["porch", 1344, 557, 33]` vẽ bóng ở y = 524 và chiếu xuống bàn
  ở y = 557. `steam`, `drips` và `puddles` dùng
  `[x, y]`. `shadows` thêm nửa chiều rộng vào cuối cặp tọa độ.
  `visitors` dùng `hours` tính bằng phút từ 00:00, `path` gồm các điểm
  lối đi và `look` chọn một trong ba mẫu nhân vật từ 0 đến 2.
- [data/areas/](../../data/areas) chứa bản đồ cục bộ, NPC, marker, lối vào và trang trí của từng Region. ID trong manifest trỏ tới file `data/areas/<id>.json`. Mỗi Region có thể phủ nhiều chunk và một chunk có thể chứa nhiều Region.
- [data/world/chunks/](../../data/world/chunks) chứa dữ liệu sinh tự động. Chỉnh manifest hoặc JSON của Region rồi sinh lại thư mục này.

Gameplay đọc bảng tra và các chunk đã biên dịch. Công cụ biên dịch gọi phần chuẩn bị bản đồ của `AreaManager`, dùng các `TileMapLayer` và TileSet thật để lấy kết quả sau khi đặt tile. Cách này giữ đúng thứ tự ghi đè của các placement `rect` và `cells`, metadata atlas, hình va chạm trong TileSet và phần nền dùng để lấp góc camera.

Source 8 bổ sung nền, mặt tiền, mái bạt và đạo cụ. Chọn ô đầu của mỗi
nhóm nền ba biến thể khi đặt tile. Khi biên dịch, `townscape_art.gd`
chọn biến thể theo tọa độ thế giới và chọn hướng tile chuyển từ nhựa
sang lối lát ở cạnh nối. Chunk lưu trực tiếp tọa độ atlas đã chọn.
Các mảng lát cục bộ của bảy khu mở rộng được tạo cùng dữ liệu Region
bằng `tools/generate_expansion_regions.py`.

## Hệ tọa độ

Tile hiện rộng **32 pixel**. Một chunk hiện có **32×32 tile**. Giá trị `chunk_size` trong manifest quyết định cách chia dữ liệu khi sinh lại.

- Gốc Region, gốc chunk và `bounds` dùng đơn vị **tile thế giới**. `world_tile = region_origin + region_local_tile`.
- Tọa độ chunk dùng phép lấy sàn theo từng trục. `chunk_coord = floor(world_tile / chunk_size)`. Ô thế giới có `y = -1` thuộc chunk hàng `-1`. Trừ gốc chunk để suy ra tọa độ tile trong chunk.
- NPC, marker, lối vào, tuyến di chuyển và đồ trang trí dùng **pixel thế giới** trong dữ liệu sinh. `world_pixel = region_local_pixel + region_origin * tile_size`.
- `seams[].edge` gồm hai đầu một đoạn trên lưới tile. Đoạn nối lấy các ô từ đầu thấp đến trước đầu cao. Cổng giữa khu phố và chợ là cạnh cột 48, ở các hàng 6–9.
- Đoạn nối có `charted: false` vẫn mở và được kiểm tra nền lát, va chạm. Lối tắt Hẻm Hoa Giấy dùng trường này để dấu xuất hiện sau khi người chơi đọc biển.

Điểm khám phá đăng ký tương tác khi người chơi đến đủ gần và đứng ngoài
trời. Save lưu ID đã khám phá ở `life.discovered_places` và ngày nghỉ gần
nhất ở `life.last_outdoor_rest_day`. Dùng lại ID khi đổi vị trí hoặc lời
ghi chép để tiến độ trước đó vẫn khớp.

Khu phố có gốc `[0, 0]` và chợ có gốc `[48, -3]`. Chunk `[1, 0]`
chứa cả khu phố, chợ và một phần bến xe. Góc tây bắc trên Cánh đồng
và góc tây nam dưới Công viên có ô nền lấp góc camera, nằm ngoài vùng
đi được. [Các khu mới và vị trí điểm nối](../world/WORLD_EXPANSION.md)

## File sinh tự động

| Trường | Ý nghĩa |
|---|---|
| `index.json` | Bảng tra chunk của thế giới. Chứa `schema_version` (hiện là 1), `pack_version` (hiện là 2), `world_id`, kích thước lưới, các Region, đoạn nối, tường biên và tuyến di chuyển dùng chung. Mỗi mục trong `chunks` có tọa độ, tên file và SHA-256 của nội dung file. |
| `index.json.entities` | Danh mục NPC, marker, lối vào và trang trí trên toàn thế giới. Gameplay đăng ký NPC theo ID lúc vào scene và nạp node của tiểu thương theo khoảng cách. |
| `index.json.minimap` | Chuỗi base64 chứa một byte mã địa hình (0–6) cho mỗi ô trong `bounds`, từ trái sang phải rồi từ trên xuống dưới. Mã 6 là mặt nước. Minimap dùng dữ liệu này cho cả khu vực ở xa. |
| `chunk_<x>_<y>.json` | Một chunk. `coord` và `origin_tile` định vị chunk. `regions` liệt kê các Region có phần diện tích giao với chunk. |
| `layers` | Năm lớp `Ground`, `Roads`, `Buildings`, `Foreground`, `Props`. Mỗi hàng là `[local_x, local_y, source_id, atlas_x, atlas_y, alternative_tile]`. Tile cây lớn thuộc chunk chứa ô gốc của cây. |
| `markers`, `entrances`, `decorations` | Các điểm neo theo pixel thế giới. ID marker và lối vào có phạm vi trong Region. `decorations` chứa biển, đèn, lá, điểm đậu chim và vũng nước. |
| `npcs` | Thông tin NPC và scene tương ứng. `anchor` xác định chunk sở hữu. `position` đặt node thực. Hai giá trị khác nhau nếu nguồn dùng marker kèm offset, như Cô Lan. |
| `route_ids` | ID tham chiếu vào `index.json.routes`. Tuyến thú hoặc xe có thể được tham chiếu bởi nhiều chunk. Toàn bộ tuyến di chuyển giữ tọa độ thế giới. |

Vị trí xuất phát của thú nằm trong Region. Tuyến xe có thể bắt đầu ngoài mép bản đồ để xe đi vào từ bên ngoài. Công cụ lập chỉ mục tuyến qua các chunk mà các đoạn đường chạm tới.

Mỗi mục `decorations.lanes` là một chuỗi từ hai điểm pixel trở lên,
tính từ gốc của Region khai báo. Xe đi theo thứ tự các đoạn, đổi hướng
sprite và giảm tốc theo hướng đang chạy. Tuyến từ Khu phố qua cổng
Chợ dùng cùng hệ tọa độ thế giới và bẻ hướng ở ngã ba. Vạch đường, vỉa hè
và bãi gửi xe dùng Source 6 để bản đồ lớn và minimap lấy đúng loại nền.

Tuyến mèo nhiệm vụ dùng `LostCatSpawn` và các marker `LostCatPath01`,
`LostCatPath02`, v.v. trong Region `cong_vien`. Sửa marker qua hàm
`park()` trong `tools/generate_expansion_regions.py`, tạo lại JSON rồi
biên dịch lại chunk. Game kiểm tra toàn tuyến theo kích thước va chạm của mèo.

## Nạp địa hình trong gameplay

Ở điểm xuất phát hoặc điểm khôi phục save, game nạp các chunk che phủ khung nhìn. Nếu mèo nhiệm vụ đang đi theo, game cũng nạp vùng va chạm quanh mèo. Sau đó, hàng đợi ưu tiên các chunk cần cho camera và nhân vật. Tile trên năm lớp được đặt theo tọa độ thế giới để giữ Y-sort xuyên biên. Chuỗi hình ảnh của cây lớn vẫn thuộc ô gốc của cây, và phần đệm camera 64 pixel giúp nạp ô gốc trước khi tán cây lọt vào khung hình.

| Trường trong `world.json.streaming` | Giá trị hiện tại | Tác dụng |
|---|---:|---|
| `load_radius` | 1 | Bán kính nạp trước tính theo chunk quanh người chơi và mèo khi đang theo. |
| `retain_radius` | 1 | Bán kính giữ chunk. Giá trị phải ít nhất bằng `load_radius`. |
| `unload_delay_seconds` | 0,6 | Thời gian giữ thêm sau khi chunk rời vùng cần dùng và khung nhìn. |
| `cells_per_tick` | 512 | Số thao tác đặt hoặc gỡ ô tối đa mỗi tick vật lý, sau khi đã vào gameplay. |

Chunk sẵn sàng cho di chuyển sau khi lớp tile cập nhật va chạm. Chunk thiếu hoặc sai SHA-256 được đánh dấu lỗi cho phiên hiện tại. Nếu lỗi nằm trong vùng xuất phát, game quay về menu và giữ file save. Nếu lỗi xuất hiện khi đang chơi, hệ thống chặn bước di chuyển cần vùng đó. Sau khi khôi phục dữ liệu sinh, vào lại gameplay để nạp lại.

`AreaManager.teleport_player(destination)` dùng điểm đến theo pixel thế giới, đợi chunk đích có va chạm và cập nhật thực thể ở điểm đến. Điểm đến bị chặn khiến hàm trả về `false`. Save v3 dùng cùng hệ tọa độ thế giới và đọc được v1/v2. [Vòng đời NPC và thực thể](../gameplay/NPC_LIFECYCLE.md) · [Định dạng save và chuyển đổi](SAVE_MIGRATION.md)

## Sinh và kiểm tra

Chạy từ thư mục dự án với Godot 4.7.2. Nếu vừa mở checkout mới, nhập tài nguyên bằng Godot Editor hoặc chạy `godot --headless --editor --path . --import`.

```powershell
godot --headless --path . --script tools/build_world_chunks.gd
godot --headless --path . --script tools/build_world_chunks.gd -- --check
godot --headless --path . --script tests/world_chunks_smoke.gd
```

- Lệnh đầu sinh các chunk, sau đó ghi bảng tra `index.json`. Log hiện tại là `World chunks generated: 15 chunks for vietnam_town`.
- `--check` sinh kết quả trong bộ nhớ và đối chiếu với file trên đĩa. File trong bảng tra bị thiếu, hỏng hoặc khác dữ liệu nguồn làm lệnh trả mã 1. Lượt đạt in `World chunks verified: 15 chunks for vietnam_town`.
- Dùng `--output=<thư_mục>` sau dấu `--` để sinh hoặc kiểm tra một bản tách biệt. Trình đọc chunk nên dùng danh sách trong `index.json` để tìm file.
- Smoke test đối chiếu từng cell với lớp tile của gameplay, kiểm tra tọa độ âm, Region chia sẻ chunk, ID NPC, tuyến qua biên và các khai báo world sai. Log cuối là `World chunk smoke complete. Failures: 0`.

Sau khi sửa dữ liệu, chạy smoke test Phase 1 để kiểm tra đường nối, nhiệm vụ và save, Phase 3 để kiểm tra streaming và va chạm, và Phase 4 nếu sửa dữ liệu NPC hoặc tuyến đường. [Kiểm thử Phase 1](../../AGENTS.md#phase-1-verification) · [Kiểm thử Phase 3](../../AGENTS.md#phase-3-verification) · [Kiểm thử Phase 4](../../AGENTS.md#phase-4-verification)
