# Mở rộng bản đồ thị trấn

Phase 9 thêm bảy khu vào cùng bản đồ với Khu phố và Chợ khu phố.
Bản đồ hiện có 13 điểm nối hai chiều, bao phủ 130×86 ô và chia thành
15 chunk kích thước 32×32 ô.

| Phía tây | Ở giữa | Phía đông |
|---|---|---|
| Cánh đồng · ruộng lúa, bờ thửa và chòi | Ngoại ô · xóm vườn, sân trước và hẻm | Bờ sông · bờ kè, mặt nước động và cầu gỗ |
| Trường học · dãy lớp và sân thể dục | Khu phố · điểm xuất phát | Chợ khu phố · lối ra bờ sông và bến xe |
| Công viên · lối dạo, bồn hoa và đài phun nước | Trung tâm · quảng trường, quán cà phê và dãy phố | Bến xe · nhà chờ, biển đón khách và xe đỗ |

Từ Khu phố có thể đi về phía tây qua Trường học, xuống Công viên rồi
qua Trung tâm để trở về. Vòng phía bắc đi qua Ngoại ô, Bờ sông và Chợ.
Lối từ chợ xuống Bến xe nối trở lại Trung tâm.
Lối tắt lát gạch từ Hẻm Hoa Giấy dẫn thẳng xuống Trung tâm. Đọc biển
trong hẻm để hiện dấu lối tắt trên bản đồ.

## Các đoạn đường đổi hướng

- Từ sân chung Khu phố sang Chợ, đường nhựa rẽ xuống phía nam, chạy
  quanh Tiệm Hoa Đầu Ngõ rồi trở lại trục cũ ở ngã tư. Hai làn xe
  theo từng góc rẽ. Vỉa hè lát gạch nối các mặt tiền hai bên.
- Từ Trung tâm đi Bến xe, đường vòng qua Hiệu Sách và cửa hàng Sửa
  Điện. Có vạch qua đường nối vỉa hè mới với quảng trường.
- Từ Chợ xuống Bến xe, đi theo dải lát về phía tây của tạp hóa để
  tới quầy gửi hàng. Bụi cây và cột điện đặt sát mép lối đi.

Bài kiểm thử mở rộng dùng các phím di chuyển để kiểm tra tường chặn
hướng cũ, đi qua từng đoạn rẽ và xác nhận tuyến xe nằm trên nền đường
trong gói chunk. [Cách chạy kiểm thử](../../AGENTS.md#phase-9-verification)

Đã kiểm tra ba đường vòng trong cửa sổ Godot ở 640×360. Mười một bộ
kiểm thử đạt, gồm Q01–Q15, lưu và tải bản cũ, 13 điểm nối và nạp chunk.
[Tiệm Hoa Đầu Ngõ](../images/duong-vong-tiem-hoa.png) ·
[Đường vòng ở Trung tâm](../images/duong-vong-trung-tam.png) ·
[Lối đi bộ Bến xe](../images/loi-di-bo-ben-xe.png).

## Xóm Vườn Ngoại ô

Đi lên Ngoại ô từ trục phía bắc của Khu phố. Khúc sông uốn quanh
xóm nhà và có cầu gỗ qua vùng nước sâu. Lối bờ ruộng dẫn qua ruộng
lúa non, lúa chín, đồng cỏ, hoa dại và các gốc đa cổ thụ. Trâu và bò
đi giữa bờ ruộng và bãi cỏ, dừng ăn cỏ ở đầu tuyến. Các tuyến này
dùng danh mục thực thể theo chunk.

Nền, đường và thân nhà vẽ dưới nhân vật ở cả tọa độ Y âm của bản
đồ. Mái hiên tiếp tục nằm ở lớp tiền cảnh. Bài kiểm thử mở rộng đi
bộ từ Khu phố sang Ngoại ô, kiểm tra thứ tự vẽ, qua cầu hai chiều,
thử va chạm nước và kiểm tra cả hai loài gia súc.
Mười hai bộ kiểm thử đạt trên Godot 4.7.2. Công cụ biên dịch xác nhận
gói 15 chunk khớp dữ liệu nguồn.

Ảnh chụp trong Godot ở 640×360 gồm [cầu gỗ và gốc đa](../images/ngoai-o-cau-go.png),
[bãi cỏ có bò](../images/ngoai-o-bai-co.png) và [bờ ruộng có trâu](../images/ngoai-o-bo-ruong.png).

## Cách chơi và kiểm tra

- Nhấn **F5** trong Godot và đi về phía tây theo đường chính để tới Trường học.
- Nhấn **M** để mở bản đồ lớn. Cuộn danh sách **Khu vực**, bấm tên vùng để
  đưa bản đồ tới đó, hoặc bấm trên địa hình để đặt mốc.
- Ở Bờ sông, có thể đi lên cầu gỗ. Mép ván và bờ kè có va chạm với mặt nước.
- **F3** trong bản debug hiển thị Region và số chunk đang hoạt động.
  [Lệnh kiểm thử Phase 9](../../AGENTS.md#phase-9-verification)

## Dữ liệu và tài nguyên

Gốc vùng và điểm nối nằm trong `data/world/world.json`. Gốc Khu phố
và Chợ khu phố lần lượt là `[0, 0]` và `[48, -3]`. Save tiếp tục dùng
ID `vietnam_town`, phiên bản 3 và hệ tọa độ pixel thế giới. Save từ các
phase trước dùng đúng điểm cũ, hoặc điểm đi được gần nhất nếu tile đã có
vật cản. [Định dạng save](../technical/SAVE_MIGRATION.md)

- Sửa bố cục bảy vùng mới trong `tools/generate_expansion_regions.py`,
  rồi chạy `python -B tools/generate_expansion_regions.py`. Bảy JSON
  trong `data/areas/` là kết quả, dùng cùng schema với hai khu cũ.
- Các mặt đường, điểm cảnh quan và đường dạo tái sử dụng TileSet hiện có.
  `tools/generate_expansion_tiles.py` vẽ atlas pixel art mới và được gọi từ
  `tools/generate_vietnam_tileset.py`. Nước đặt trên lớp `Ground` có polygon
  va chạm. Ván cầu thay đúng các ô nước cần đi được.
- Khai báo đoạn nối trên cạnh hai Region trong manifest. Hai phía phải
  lát đường hoặc vỉa hè ở lớp `Roads`. Trình biên dịch kiểm tra độ thông
  thoáng của các ô giáp ranh. Đặt `entrances.landmark` ở điểm đi được
  nếu Region cần có dấu địa điểm trên bản đồ lớn.
- Nếu vừa đổi hình atlas, dùng Godot Editor để nhập tài nguyên. Sau đó
  chạy `godot --headless --path . --script tools/build_world_chunks.gd`
  để tạo lại gói chunk. [Định dạng dữ liệu](../technical/WORLD_DATA_FORMAT.md)

## File thay đổi trong Phase 9

- File mới gồm bảy JSON địa hình, chín file chunk, atlas
  `vietnam_town_expansion.png` cùng metadata import, hai script tạo dữ liệu
  và atlas, `tests/world_expansion_smoke.gd` và tài liệu này.
- Dữ liệu cập nhật gồm manifest, hai JSON khu cũ, bảng tra và sáu file
  chunk cũ, TileSet dùng chung và tài liệu tọa độ atlas.
- Luồng nạp và va chạm địa hình cập nhật ở `neighborhood_gameplay.tscn`,
  `area_manager.gd` và `chunk_catalog.gd`. Dữ liệu bản đồ và giao diện
  cập nhật ở `world_chunk_compiler.gd`, `world_map_data.gd`,
  `ui/world_map.gd` và `ui/world_map_canvas.gd`.
- `generate_vietnam_tileset.py` gọi atlas mới. Bốn bài kiểm thử cũ
  cập nhật các kỳ vọng về biên, tọa độ và số vùng theo bản đồ mở rộng.
  Tiến độ và hướng dẫn cập nhật trong `AGENTS.md`,
  `docs/world/OPEN_WORLD_MASTER_PLAN.md.txt`, `docs/technical/WORLD_DATA_FORMAT.md`,
  `docs/ui/WORLD_MAP.md` và `docs/technical/SAVE_MIGRATION.md`.
