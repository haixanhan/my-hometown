# Nội thất khu phố

| Địa điểm | Cửa ngoài trời | Tương tác trong phòng |
|---|---|---|
| Nhà của bạn | Cửa có biển ở phía nam đường chính, gần tọa độ thế giới `(112, 534)`. | Nhấn **E** cạnh giường, tủ đồ hoặc điểm trang trí để dùng. Nhấn **E** cạnh thảm cửa để ra ngoài. |
| Tạp hóa Cô Hoa | Trước biển **TẠP HÓA CÔ HOA**, gần `(432, 176)`. | Nhấn **E** cạnh Cô Hoa để mua hàng hoặc hỏi giờ mở cửa. Ra ngoài bằng thảm ở cửa. |

Khi người chơi đến gần cửa, HUD hiển thị lời nhắc **E**. Game làm tối
màn hình trong lúc đổi phòng và khóa điều khiển cho tới khi va chạm đã
hoạt động. Khi đi ra, game nạp trước địa hình ở điểm đã vào, khôi phục
hướng quay, và chờ một lần nhấn **E** mới để mở cửa.

`AreaManager` giữ scene outdoor cùng người chơi, UI và các hệ thống
nhiệm vụ. `InteriorManager` đặt một scene phòng tại vị trí riêng ngoài
khung bản đồ. Camera dùng giới hạn của phòng và zoom 2×. Trong phòng,
minimap và hiệu ứng mưa ngoài trời được ẩn, ánh sáng ấm hơn, tiếng phố
nhỏ đi, và đồng hồ vẫn chạy theo quy tắc hội thoại và cửa hàng hiện có.
Các node xe và thú cảnh ngoài trời tạm dừng cập nhật trong lúc ở trong nhà.

Tiệm dùng cùng node Cô Hoa, giá, túi đồ, tiền và tiến trình nhiệm vụ.
Quầy trong phòng áp dụng [giờ bán của tạp hóa](../gameplay/LIVING_WORLD.md#tạp-hóa-cô-hoa).
Mèo đang đi theo đi qua cửa cùng người chơi. Mèo đang đứng yên giữ vị trí
ngoài trời. Game lưu điểm vào ngoài trời và vị trí cục bộ trong phòng
để **Tiếp tục** mở lại đúng vị trí. [Định dạng save](../technical/SAVE_MIGRATION.md)

## Thêm một phòng

1. Tạo scene trong `scenes/interiors/` từ một phòng hiện có, kèm ảnh nền
   pixel art. `Backdrop` đặt gốc ảnh tại góc trên trái. Kích thước ảnh
   xác định giới hạn camera.
2. Khai báo `floor_area` cho sàn đi được và các hình chữ nhật `furniture`
   tại chân đồ nội thất. Đặt `Entrance`, `Companion` ở nơi đi được và
   `Exit` sát lối ra, trong tầm tương tác từ sàn.
3. Thêm ID ổn định trong `data/interiors/index.json` với scene, Region,
   điểm `door` tính theo pixel cục bộ của Region và lời nhắc `prompt`.
   `sign` là biển tùy chọn. Phòng có `keeper` trỏ đến NPC có sẵn cần
   thêm marker `Keeper` ở cạnh quầy.
4. Mở cửa bằng **E**, thử va chạm, lưu trong phòng và thử **Tiếp tục**.
   Kiểm tra cả lối quay về ngoài trời. [Kiểm thử Phase 6](../../AGENTS.md#phase-6-verification)

Tạo lại ảnh gốc bằng `python -B tools/generate_interiors.py` rồi nhập
tài nguyên bằng Godot. Đặt phần đứng của đồ nội thất trong ảnh khớp
với các vùng `furniture` trong scene.
