# Kiểm kê asset và tình trạng tích hợp

Đợt rà soát dùng atlas PNG, sprite sheet, tài nguyên TileSet và ảnh chụp từ scene chơi chính. Ký hiệu trong bảng lần lượt là **A** giữ, **B** cải tiến, **C** thiết kế lại, **D** thay hình giữ chỗ, **E** bổ sung, **F** cần đồng nhất phong cách.

| Nhóm | Đánh giá | Quyết định và tình trạng |
|---|---|---|
| Người chơi và NPC | A | Giữ dáng, quần áo, hướng nhìn và hoạt cảnh làm việc hiện có. Độ sáng ban ngày tách nhân vật khỏi nền rõ hơn. |
| Chó, mèo, trâu bò, chim và xe | A | Giữ sheet và logic di chuyển. Đã thấy người, NPC và các động vật đường phố trong lượt chụp. |
| Kẻ địch | — | Vòng chơi đời sống hiện tại chưa có đối tượng thuộc nhóm này. |
| Nền nhựa, vỉa hè, đất, cỏ, nền chợ | B, C | Đã giảm vết asphalt lặp, vẽ lại đãi gạch sân và chi tiết mặt cỏ. Thêm texture sắc độ theo tọa độ thế giới cho Ground và Roads. |
| Kết cấu mái và mặt đứng | B, C | Redraw tiệm bánh, tạp hóa, nhà ở, gian may và cửa cuốn. Có thêm chân tường, ống, cửa thông gió, bậc, khay bánh và các nhịp mái riêng. |
| Nhà trường, mái chờ, đài phun | B, C | Đã sửa atlas vùng mở rộng với bậc sảnh, biển dưới mái, mảng kính, máng và viền đài phun tách lớp. |
| Cây và đồng ruộng | B, C, E | Vẽ lại tán bàng, cây ăn quả, đa và lúa. Thêm sáu cụm cỏ/cây thấp khác hình và ba mảng chuyển tiếp mép cỏ. |
| Đá và chi tiết mặt đất | E | Bốn cụm đá thấp, lá khô/lá xanh, dấu bánh, rãnh nước, khe nứt đã trám, gạch chân cửa và vạch sơn. |
| Sông, kè và cầu | B, E | Vẽ lại nước, chân kè và ván. Thêm cụm lá nổi và gợn cục bộ. |
| Đạo cụ tương tác | A, B | Giữ biển và tín hiệu tương tác đang dùng. Đài phun, cửa hàng, sân trường và điểm đón xe được làm rõ qua bối cảnh xung quanh. |
| Vật phẩm | A, D, F | Giữ bảy icon đồ ăn và đồ uống 24×24. Thay bốn SVG đang dùng bằng pixel art cùng cỡ và thêm sprite riêng cho kiện giao gấp. |
| Nội thất | B, C | Làm lại mạch nền, chiếu, khay trà, quạt bàn và hàng hóa trên kệ. Hai backdrop giữ nguyên kích thước và vị trí đồ đạc. |
| Bóng, vải và lớp trước/sau | A, B, E | Giữ Y-sort, vùng che, đèn, mưa, khói, lao động NPC và đom đóm. Bổ sung bóng tiếp xúc trong sprite, nước và cờ với nhịp riêng. |
| Background và giao diện | A | Sử dụng giao diện và nền menu hiện hành. Ngoài trời là TileMapLayer, nội thất là backdrop, dự án hiện chưa dùng model 3D. |
| Hình mẫu cũ trong kho | D | Một số SVG/PNG có tên placeholder còn trong kho để phục vụ tệp nguồn cũ. Danh mục đang chạy trỏ tới icon PNG mới cho năm vật phẩm được chỉnh ở đợt này. |

## Atlas và vật phẩm tạo mới

| Tệp | Nội dung | Điểm tích hợp |
|---|---|---|
| `assets/tilesets/vietnam_world_dressing.png` | 27 hình tĩnh và 3 hoạt cảnh ba frame, mỗi ô 80×56 | `OutdoorDressing` dưới công trình, dùng bố trí trong `data/world/outdoor_dressing.json` |
| `assets/tilesets/world_terrain_tone.png` | Texture 128×128 tuần hoàn với ba mức kích thước mảng | Shader dùng chung cho lớp Ground và Roads |
| `assets/items/{rau_thom,rau_canh,kien_cho,goi_giao_gap,vi_that_lac}.png` | Năm sprite RGBA 24×24. Kiện giao gấp có dáng gói mềm và dây đỏ riêng | Đường dẫn icon trong `ItemDatabase`, giữ ID và thông số vật phẩm |

Các atlas chỉnh sửa gồm `vietnam_neighborhood_ground`, `vietnam_neighborhood_objects`, `vietnam_connected_streets`, `vietnam_block_details`, `vietnam_shade_trees`, `vietnam_street_details`, `vietnam_townscape` và `vietnam_town_expansion`. Các background chỉnh sửa là `player_house.png` và `co_hoa_shop.png`.

Nguồn asset của đợt này là mã vẽ pixel bằng Pillow trong thư mục `tools/`. Hồ sơ theo từng tệp ghi nguồn, quy cách và mức xác minh. [Manifest asset](../world-visual-assets.json)

Các hình có thể thấy trực tiếp và phạm vi đã kiểm tra được ghi cùng cặp ảnh trước/sau. Một số chi tiết rải ở cạnh ngoài các khu chưa có ảnh chụp riêng. [Báo cáo hình ảnh](../testing/WORLD_VISUAL_IMPROVEMENTS.md)
