# Bản đồ thế giới

| Thao tác | Điều khiển |
|---|---|
| Mở bản đồ lớn | **M** hoặc bấm minimap. |
| Đóng bản đồ lớn | **M**, **Esc** hoặc nút **Đóng**. |
| Xem một vùng | Kéo bản đồ, cuộn chuột hoặc dùng **−** và **+**. Cuộn danh sách **Khu vực** rồi bấm tên vùng cần xem. |
| Tìm lại vị trí | **Về vị trí** đưa khung nhìn về người chơi. **Toàn cảnh** thu vừa cả thị trấn. |
| Đặt mốc | Bấm trái vào một điểm trong Region. |
| Tìm lại địa điểm đã ghi | Nhấn **K**, chọn ghi chép rồi nhấn **Đặt mốc**. |
| Xóa mốc | Bấm phải trên bản đồ hoặc chọn **Xóa mốc**. |
| Bật hoặc tắt minimap | **N** hoặc nút **Minimap** trong bản đồ lớn. |

Minimap dùng mũi tên sáng cho người chơi, dấu **!** màu vàng cho nhiệm
vụ, hình thoi màu ngọc cho mốc, hình vuông cho cửa và vạch ngắn cho lối
nối. Nếu mốc ở xa, mũi tên trên viền chỉ hướng tới đó. Khi chưa đặt mốc,
mũi tên vàng chỉ hướng đến mục tiêu hiện hành ngoài tầm. Minimap ẩn
khi mở sổ, túi đồ, hội thoại hoặc bản đồ lớn.

Bản đồ lớn tạm dừng điều khiển nhân vật và đồng hồ. Khi mở từ trong
nhà, vị trí đại diện nằm ở cửa quay về ngoài trời.

## Khu vực và nhiệm vụ

Tên chín khu lấy từ dữ liệu Region. Khu chưa khám phá hiển
thị tối hơn, và đổi trạng thái khi người chơi đến đó. Bấm để xem vùng hoặc
đặt mốc có thể thực hiện trước khi khám phá. Nhà người chơi, tiệm Cô Hoa,
các lối nối ngoài trời và địa danh như cổng chợ đều có dấu trên bản đồ.
Thu phóng để đọc tên từng địa điểm. Ở toàn cảnh, ưu tiên tên khu.
Các tên địa điểm được xếp trong vùng nhìn và tránh trùng nhau.
Mặt sông có màu xanh lam.

Đọc biển Lối tắt Hẻm Hoa Giấy bằng **E** để ghi địa điểm vào sổ **K**
và hiện dấu trên bản đồ. Mốc đặt từ sổ dùng chung vị trí theo dõi với mốc
đặt trực tiếp trên bản đồ.

Dấu **!** cập nhật từ nhiệm vụ bánh mì, mèo lạc, nước mắm và nhiệm vụ
Vertical Slice đang theo dõi.
Bấm tên nhiệm vụ trong cột **Mục tiêu** để đưa bản đồ tới đích hiện tại.
Dấu tự biến mất khi nhiệm vụ hoàn thành.

## Dữ liệu và lưu game

`WorldMapData` tạo một texture dùng chung từ trường `minimap` trong gói
chunk đã biên dịch. Bản đồ đọc tên Region, ranh giới, lối nối và tọa độ NPC
theo ID từ dữ liệu thế giới. Các dấu cửa nội thất dùng tọa độ đã chuyển
từ Region sang thế giới. Mốc `landmark` của Region đặt dấu địa điểm.
Điểm khám phá Q08 tại cổng chợ dùng chung dấu địa danh với Region.
Cả hai bản đồ dùng cùng dữ liệu địa hình.

Save v3 lưu thêm vùng đã khám phá, tọa độ mốc và tùy chọn minimap.
Continue giữ dữ liệu v1, v2 và v3 cũ, và đặt mặc định cho các trường bản
đồ còn thiếu. [Định dạng save](../technical/SAVE_MIGRATION.md) · [Kiểm thử Phase 7](../../AGENTS.md#phase-7-verification)
