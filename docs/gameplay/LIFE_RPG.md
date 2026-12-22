# Sinh hoạt ở khu phố

Nhấn **F5** để vào game. Bảng việc làm nằm gần điểm xuất phát ở Khu phố,
chếch về đông nam. Nhấn **E** tại bảng để nhận việc. **L** mở sổ sinh
hoạt, hiện danh tiếng, công việc đang làm và các mốc có thể ghim lên
bản đồ.

## Việc làm và năng lượng

| Công việc | Cách làm | Năng lượng khi nhận | Tiền công | Danh tiếng |
|---|---|---:|---:|---:|
| Giao bưu phẩm | Nhận ở bảng, giao tại Chợ khu phố. | 25 | 18.000 đ | +2 |
| Dọn công viên | Cần 5 danh tiếng. Thu dọn lối dạo, đưa rác đến điểm tập kết. | 35 | 26.000 đ | +3 |

Mỗi việc trả công một lần mỗi ngày. Việc đang làm có thể tiếp tục vào
ngày sau hoặc sau khi lưu game. Phần thưởng 5 danh tiếng của nhiệm vụ
tìm mèo được tính từ trạng thái hoàn thành, kể cả với lần chơi đã lưu
trước Phase 10.

Năng lượng tối đa là 100. Giữ **Shift** để chạy nhanh và tiêu hao
năng lượng theo quãng đường. Khi hết năng lượng, nhân vật vẫn đi bộ
và làm các nhiệm vụ cũ. Chọn thức ăn trong túi đồ hoặc thanh nhanh rồi
nhấn **F**. Trà đá hồi 12, nước mía hồi 26, bánh bao hồi 34 và bánh Trung
thu hồi 45. Bánh mì của Cô Lan và nước mắm của Bà Sáu dùng cho nhiệm vụ.

## Nhà và quan hệ hàng xóm

- Nhấn **E** cạnh giường để chọn ngủ đến 07:00 ngày tiếp theo. Ngủ hồi
  đầy năng lượng.
- Nhấn **E** cạnh tủ để cất hoặc lấy trà đá, nước mía, bánh bao và
  bánh Trung thu. Số bên trái mỗi hàng là lượng trong túi, bên phải là
  lượng trong tủ.
- Đi đến điểm **Trang trí nhà** để mua bộ bàn nhỏ, đèn và chậu cây với
  giá 22.000 đ. Bộ nội thất xuất hiện trong phòng sau khi mua.
- Đứng gần hàng xóm và mở **L** để tặng một ly trà đá. Mỗi người nhận
  một món quà mỗi ngày. Tặng quà tăng tối đa 3 điểm thân thiết mỗi lần.
  Từ 3 điểm, Cô Hoa giảm 20% giá trà đá và nước mía. Sau khi hoàn thành
  việc tìm mèo, Bác Tư có thêm lời thoại từ 6 điểm thân thiết.

## Chợ phiên và Trung thu

Từ Phase 6, [Đêm Rằm](../festival/MID_AUTUMN_FESTIVAL_MASTER_PLAN.md) ở sân chung theo cốt truyện. Chỉ Chợ phiên còn chạy theo tuần. Save cũ giữ bánh, danh tiếng và ngày đã nhận.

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
tủ đồ, nội thất, lượt việc và phần bánh đã nhận. Save thiếu trường này
khởi tạo ngày 1 và 100 năng lượng. [Định dạng save](../technical/SAVE_MIGRATION.md)

## File thay đổi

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
