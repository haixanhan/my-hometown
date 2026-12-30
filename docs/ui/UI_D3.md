# D3 · Sổ khu phố và bản đồ

Phương án A dùng các bảng có sẵn. [Mở mẫu so sánh A/B](journal_ab.html) trong trình duyệt để thử thêm phương án bốn thẻ bằng dữ liệu minh họa. Mẫu chạy cục bộ, không ghi bản lưu. Chưa chọn thay đổi kiến trúc.

| Nhật ký | Bản đồ |
|---|---|
| [Trước D3](../screenshots/ui_d1/after-journal.png) | [Trước D3](../screenshots/ui_d1/after-map.png) |
| ![Nhật ký](../screenshots/ui_d3/journal.png) | ![Toàn cảnh](../screenshots/ui_d3/map.png) |

## Kiểm tra trong Godot 4.7.2

1. Mở game và đứng trước cửa nhà. Nhấn J, L, K để chuyển giữa Nhiệm vụ, [Sinh hoạt](../screenshots/ui_d3/life.png) và [Sổ tay](../screenshots/ui_d3/notebook.png). Tay cầm dùng LB, R3, RB tương ứng. Sổ tay chưa có ghi chép vẫn phải hiện nút Lưu bút.
2. Mở M và đặt mốc riêng. Trong J chọn Cốt truyện rồi Xem bản đồ. Tên và vòng vàng đánh dấu đích. Dùng chuột kéo và thu phóng. Nhấp trái/phải trong bản xem trước không sửa mốc. Esc hoặc B trở về sổ, giữ nút vừa chọn và độ cuộn. Mở M sau khi đóng sổ để sửa mốc như cũ.
3. Lặp lại [ngoài phố](../screenshots/ui_d3/destination-street.png) và [trong nhà](../screenshots/ui_d3/destination-house.png). Kiểm tra nhiệm vụ phụ chưa nhận, đang làm và chờ thưởng. Xem bản đồ chỉ xuất hiện khi có điểm đến hợp lệ. Theo dõi và đặt mốc vẫn là các thao tác riêng.
4. Thu về toàn cảnh để xem tên vùng, cửa, nhiệm vụ và mốc cá nhân. Từ mức phóng 1,65×, bản đồ hiện thêm giao lộ, địa danh và ghế nghỉ. Không cần đặt node trong Editor.

## Bằng chứng

Dùng [lệnh chạy HUD với hồ sơ tạm](UI_D1_D2.md#kiểm-thử-lại). Các bài khác dùng thư mục mới cùng biến môi trường ghi ở đầu mỗi script. Trong đợt D3 các bài world_map, quest_slice, life_rpg, main_story và memory_roll đã in tổng kết 0 lỗi. Bài HUD có cửa sổ kiểm tra điều hướng bằng bàn phím, chuột và tay cầm mô phỏng. Kiểm tra bổ sung vùng nhìn thấy của nút Lưu bút vì có focus chưa đảm bảo nút được hiển thị.

**Cần nghiệm thu tiếp** — Đối chiếu đủ chín khu ở nhiều tỷ lệ, thử tay cầm vật lý và ghi phiên người mới. Đảo thứ tự A/B giữa các lượt. Ghi thời gian, số lần mở nhầm và số lần chuyển màn hình cho cùng nhiệm vụ. Bộ đếm trong mẫu chỉ đếm chuyển màn hình. Chưa có kết quả so sánh từ người chơi.
