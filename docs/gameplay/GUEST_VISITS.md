# Gương mặt thân quen

Sáu khách vãng lai hư cấu dùng chung một vị trí hiển thị. Mỗi lần gặp chỉ có một người nói, một bong bóng trong 3,5 giây. Không mở lựa chọn, không thu giọng, không đăng ký nhiệm vụ hay đánh dấu trên bản đồ.

| Mã và ảnh trong game | Nơi gặp | Cử chỉ |
|---|---|---|
| [T01 · Duy Đèn](../screenshots/guests/T01.png) | Phở Bác Năm, bánh mì Cô Lan, chợ hoặc ghế công viên | Giơ điện thoại, cầm thìa. Bát phở nguội dần. Câu nhận xét thay đổi theo món hoặc chiếc ghế. |
| [T04 · Chú Lộc Lò](../screenshots/guests/T04.png) | Hai điểm bán hàng trong chợ | Tung chảo và đảo rau. |
| [T05 · Chú Tư Review](../screenshots/guests/T05.png) | Bánh mì, trà đá và sân phở | Mang thước và ghi điểm. Chỉ than về không gian mở khi có mưa, chỉ nhận xét quán đông khi có ít nhất bốn khách. |
| [T09 · Thanh niên xuyên không](../screenshots/guests/T09.png) | Khu phố và chợ | Chỉ vào dòng sáng trên không rồi chạy đi. Lời nói về nhiệm vụ không tạo mục tiêu thật. |
| [T10 · Ông chú Cổ Điển](../screenshots/guests/T10.png) | Công viên | Đạp xe, dừng và đưa tay chỉnh kính. |
| [T11 · Hải quay xe](../screenshots/guests/T11.png) | Đường ngang phía nam Khu phố | Hai người đi xe máy, giảm tốc, dừng và [đi về theo làn kia](../screenshots/guests/T11_return.png). |

## Điều kiện chơi

- Bật **Hội thoại đời thường**. Trong khoảng 06:00–21:00, hệ thống xét các điểm ở gần người chơi, trong khung hình. T01 có thêm xác suất 38% mỗi lần xét điểm hợp lệ. T10 và T11 tránh mưa. Tùy hành trình có thể không gặp khách.
- Khách đứng lại trong 16–26 giây nếu người chơi ở gần. T11 chạy theo tuyến, có giới hạn 45 giây nếu bị cản. Đổi khu xa, vào nhà, mở giao diện khóa thao tác hoặc tắt bong bóng sẽ dừng cảnh.
- Tối đa ba khách mỗi ngày, một lần mỗi mã. Khi bong bóng hiện, ghi ngày vào `life.humor` và áp dụng khoảng nghỉ 90 giây chung với hoạt cảnh hài tự động. Không lưu tọa độ khách hoặc trạng thái xe. Save cũ mặc định chưa gặp.
- Vị trí và câu thoại ở `scripts/guest_visits.gd`. Vẽ lại hai atlas bằng `python -B tools/generate_guest_visits.py`, sau đó để Godot nhập ảnh. Công cụ dùng lại hình thể và xe của dự án.

## Kiểm thử

Chạy Godot 4.7.2 với hồ sơ thử trống có tên bắt đầu bằng `story-test-`. Đặt APPDATA và MYHOMETOWN_STORY_TEST_ROOT trỏ cùng thư mục đó. Dùng `--headless --fixed-fps 60 --path . --script tests/guest_visits_smoke.gd` để thử tất cả vị trí. Dùng `--resolution 640x360 --path . --script tests/guest_visits_smoke.gd` để chụp một ảnh cho từng mã và ảnh T11 sau khi quay đầu. Kết quả mong đợi là `Guest visits failures: 0`. Bài thử chủ động dựng từng tình huống, sau đó kiểm tra bộ chọn tự động ở đường phía nam.
