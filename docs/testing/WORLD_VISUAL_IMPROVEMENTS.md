# Báo cáo nâng cấp hình ảnh thế giới

## Từ bản chạy cũ đến bản chạy mới

Ảnh ban đầu cho thấy vết tối trên nhựa lặp theo ô, sân lát dùng hoa văn đồng đều, nhiều dãy nhà chung nhịp mái và nội thất dùng mảng gạch xen kẽ tương phản mạnh. Mặt nước ít phân biệt giữa dòng, mép kè và vùng gần cầu.

Đoạn từ tiệm bánh Cô Lan đến ngã rẽ đầu khu phố là khu mẫu. Mặt đường được làm dịu, bậc chân cửa và rãnh vỉa hè dẫn mắt qua dãy cửa hàng, lá và cỏ tụ sát mép. Qua lần duyệt bản chạy đầu, các cụm cây chạm lòng đường đã được dời về bờ và hai dấu lát chồng nhau ở bờ kè đã được tách.

- **Giai đoạn 1–2.** Rà soát asset, chụp 13 góc ngoài trời và hai nội thất, đặt quy tắc màu, vật liệu và phân cấp. [Chỉ đạo mỹ thuật](../graphics/ART_DIRECTION.md) · [Kiểm kê asset](../graphics/ASSET_AUDIT.md)
- **Giai đoạn 3–5.** Hoàn thiện khu mẫu, chỉnh tám atlas đang dùng và hai backdrop nội thất. Tạo 27 hình trang trí tĩnh, ba bộ khung hình môi trường, một texture biến thiên nền và năm icon vật phẩm. Đặt 179 chi tiết tại các cụm có chủ đích trên cả chín khu ngoài trời.
- **Giai đoạn 6.** 18 vị trí cờ, cụm lá nổi và gợn nước dùng ba bộ khung hình với pha và tốc độ theo tọa độ. Vẽ bóng chạm nền trong các sprite, chỉnh ánh sáng buổi sáng và giữa chiều. Mưa, khói, đèn, động vật và hoạt cảnh NPC tiếp tục dùng hệ thống hiện có.
- **Giai đoạn 7–8.** Dùng một shader vật liệu chung và một atlas trang trí. Các chi tiết tĩnh của mỗi khu dùng một CanvasItem với lệnh vẽ lưu lại. Đã chụp lại cùng vị trí, kiểm tra đường đi, cầu, nội thất, cửa hàng, nhặt vật phẩm và bản lưu.

## Ảnh đối chiếu

Mỗi hàng là một cặp ảnh ở cùng vị trí và mức zoom, bên trái là trước nâng cấp và bên phải là sau. NPC và hiệu ứng thời tiết lấy theo khung hình thực lúc chụp.

| Khu vực | Góc nhìn | Ảnh trong game |
|---|---|---|
| Khu phố | Điểm xuất phát và tiệm bánh Cô Lan | [Khu phố](../images/world-polish/khu-pho.png) |
| Chợ | Ngã rẽ vào chợ và khu ăn tối | [Chợ](../images/world-polish/cho.png) |
| Trường học và Công viên | Sân Hoa Sen và đài phun | [Trường và công viên](../images/world-polish/truong-cong-vien.png) |
| Trung tâm và Bến xe | Quảng trường Bưu điện và ô đón khách | [Trung tâm và bến xe](../images/world-polish/trung-tam-ben-xe.png) |
| Cánh đồng và Ngoại ô | Chòi nông cụ và bãi trâu bò | [Cánh đồng và ngoại ô](../images/world-polish/canh-dong-ngoai-o.png) |
| Cầu xóm vườn và Bờ sông | Cây đa, cầu gỗ, bờ kè và mặt nước | [Cầu và bờ sông](../images/world-polish/cau-bo-song.png) |
| Nội thất | Nhà của người chơi và tạp hóa Cô Hoa | [Nội thất](../images/world-polish/noi-that.png) |
| Khu phố khi mưa tối | Sân quán phở và vỉa hè ẩm | [Mưa tối](../images/world-polish/mua-dem.png) |
| Vật phẩm | Năm icon mới trong túi đồ đang chạy | [Túi đồ](../images/world-polish/vat-pham.png) |

## Kiểm tra kỹ thuật và hiệu năng

Godot 4.7.2 Forward+ trên Windows, D3D12 và AMD Radeon. Cửa sổ 1280×720, viewport 640×360, giới hạn 120 FPS và tắt VSync. Đo 32 khung hình ở mỗi vị trí đã ổn định camera. Bộ đếm lệnh vẽ và bộ nhớ texture lấy từ RenderingServer, gồm cả cảnh và HUD. Các số dưới đây mô tả phiên đo ngắn trên máy kiểm tra.

| Chỉ số ở 13 vị trí ngoài trời | Trước | Sau |
|---|---:|---:|
| Trung vị của thời gian khung tại các điểm đo | 8,35 ms | 8,28 ms |
| Khoảng P95 theo vị trí | 9,12–11,45 ms | 9,22–11,60 ms |
| Khoảng lệnh vẽ theo vị trí | 1.206–1.406 | 1.207–1.410 |
| Texture ở điểm xuất phát | 16,80 MiB | 17,56 MiB |
| Texture cao nhất trong các điểm ngoài trời | 16,92 MiB | 17,69 MiB |
| Số node ở điểm xuất phát | 800 | 828 |

Đã chạy 14 bộ kiểm thử hồi quy, gồm nhiệm vụ, bản đồ, lối nối, streaming, nhà, tiệm, thời tiết, quest slice, lưu dự phòng và chuyển bản lưu cũ. Dữ liệu Region, gói chunk, TileSet collision, tuyến di chuyển, kích thước map và ID vật phẩm tiếp tục dùng cùng tệp và cùng hệ quy chiếu. Kiểm tra asset xác nhận kích thước và alpha của atlas trang trí cùng năm icon PNG. Kiểm tra dự án xác nhận các tài nguyên tải được.

Công cụ Godot xác minh khớp 15 chunk và biên dịch được 77 script. Các lần chạy dòng lệnh ngắn trên Windows vẫn có thông báo chứng chỉ hệ thống và cảnh báo giải phóng luồng nhạc Ogg khi thoát. Bộ kiểm thử và lượt chụp đã chạy đến hết.

## Phạm vi xác minh

- Đã xem 15 góc trước/sau, gồm đủ chín khu ngoài trời, hai nội thất và một lượt mưa tối. Ảnh túi đồ xác nhận cả năm icon mới thực sự xuất hiện.
- Hành lang chính và các mốc nhiệm vụ đã qua kiểm thử hồi quy. Đánh giá hình ảnh từng tile ngoài các tuyến khảo sát, chơi dài trên máy cấu hình thấp và thời gian tải lạnh trên thiết bị khác vẫn chưa có số đo.
- Khung 640×360, nearest, giao diện và bố cục chơi của các khu được giữ theo dự án hiện tại. Đợt này ưu tiên vật liệu và bố trí hình ảnh, với điểm nhấn ở các vị trí trong bảng ảnh.

Để tái tạo phần mới, chạy `python -B tools/generate_world_visuals.py`, `python -B tools/generate_interiors.py` và `python -B tools/generate_life_items.py`. Các atlas cập nhật có hàm sinh tương ứng trong manifest. [Hồ sơ nguồn và trạng thái asset](../world-visual-assets.json)
