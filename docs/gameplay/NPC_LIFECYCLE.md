# Vòng đời NPC và thực thể ngoài trời

`AreaManager` mở danh mục thế giới đã biên dịch. `NpcStreamer` đăng ký NPC
theo ID ổn định từ `data/areas/` và dùng `anchor` làm tọa độ hiển thị.
`position` là vị trí gốc của node. Cô Lan có hai vị trí khác nhau vì sprite
và vùng tương tác được đặt lệch so với node gốc. Minimap nhận vị trí NPC
theo ID để dấu trên bản đồ tồn tại khi node ở xa đã được giải phóng.

| Khoảng cách | NPC | Xe, chim và thú cảnh |
|---|---|---|
| Gần khung nhìn | Khi chunk ở điểm neo sẵn sàng, NPC chạy hoạt cảnh, đi theo lịch và xử lý vùng tương tác. | Tạo sprite và cập nhật chuyển động mỗi khung hình. |
| Vùng đệm 240 pixel quanh vùng gần | Tải trước scene của tiểu thương. Tạm dừng hoạt cảnh và tương tác cho tới khi đến gần. | Bỏ sprite và cập nhật tuyến mỗi 0,2 giây. |
| Xa | Giải phóng node tiểu thương. Các NPC nhiệm vụ có sẵn trong scene chuyển sang chế độ ngủ. | Giữ chó/mèo ở vị trí và bước tuyến hiện tại. Xe và chim tiếp tục cập nhật tuyến mỗi 0,5 giây. |

Vùng gần gồm khung nhìn hiện tại và khung nhìn quanh người chơi, mở rộng
64 pixel. NPC và sprite đang hoạt động được giữ thêm 48 pixel ngoài ngưỡng
để giảm bật/tắt khi đi sát ranh giới. `AreaManager` xét lại NPC mỗi 0,12
giây và ngay khi dịch chuyển. Hội thoại hoặc cửa hàng đang mở giữ các NPC
đang hoạt động và tạm dừng đi bộ để tránh mất người đối thoại.

NPC trong tầm tương tác hiện bong bóng ba chấm nhấp nháy trên đầu. Bong
bóng ẩn khi người chơi rời tầm, bắt đầu hội thoại hoặc mở giao diện khóa
điều khiển. Vòng tròn vùng tương tác được ẩn trong scene.

## Trạng thái trong phiên chơi

- Tiểu thương lưu vị trí, hướng qua tên hoạt cảnh, khung hình, tiến độ hoạt
  cảnh và bộ đếm chờ hoạt động. Quay lại sẽ khôi phục node theo cùng ID
  với dữ liệu trong bộ nhớ của phiên.
- Cô Lan, Khách hàng, Bác Tư, Cô Hoa và Bà Sáu giữ node gốc và trạng thái
  trong scene. Khi ngủ, các node này tắt xử lý và va chạm. Tiến độ và
  phần thưởng nhiệm vụ do `QuestManager` quản lý.
- Mèo nhiệm vụ chỉ có một node. Trước khi bị bắt, mèo đi quanh các lối dạo
  ở Công viên. Khi người chơi tới gần, mèo chọn hướng chạy né, sau đó
  dừng chốc lát. Áp sát rồi nhấn **E** để bắt. Mèo tạm ngủ ngoài vùng
  gần và trở lại khi chunk có va chạm. Khi đã bắt, dẫn mèo về vùng trả
  của Bác Tư.
- Chó, mèo cảnh dùng ID tuyến trong dữ liệu biên dịch. Xe máy dùng tuyến
  toàn cục với tối đa tám xe, tùy giờ và mưa. Xe giữ tiến độ tuyến khi đổi chunk hoặc gỡ
  sprite, giữ khoảng cách với xe phía trước và giảm tốc khi gặp người chơi.
  Chim cất cánh theo cụm quanh người chơi vào ban ngày, khi trời không mưa lớn.

Save v3 lưu riêng vị trí và trạng thái theo người của mèo nhiệm vụ, cùng
vị trí, hoạt cảnh và tiến độ theo tuyến của NPC theo ID. Tuyến đang chạy
của xe và thú cảnh có phạm vi trong phiên chơi.
[Định dạng save](../technical/SAVE_MIGRATION.md) · [Lịch sinh hoạt](LIVING_WORLD.md)

Đặt NPC và tuyến trong JSON của Region, rồi sinh lại gói chunk theo
[định dạng dữ liệu thế giới](../technical/WORLD_DATA_FORMAT.md). Bật **F3** trong build
debug để xem NPC gần, đệm và xa, xe hiện hình trên tổng xe đang chạy, cùng
số thú và chim được hiển thị. [Lệnh và kết quả kiểm thử](../../AGENTS.md#phase-4-verification)
