# Chín chuyện vui trong phố

**Đã triển khai trên Godot 4.7.2** · Chỉ gồm H11, H13–H18, H20 và H23. Tần suất là mốc để chơi thử.

[H11](../screenshots/humor/H11.png) · [H13](../screenshots/humor/H13.png) · [H14](../screenshots/humor/H14.png) · [H15](../screenshots/humor/H15.png) · [H16](../screenshots/humor/H16.png) · [H17](../screenshots/humor/H17.png) · [H18](../screenshots/humor/H18.png) · [H20](../screenshots/humor/H20.png) · [H23](../screenshots/humor/H23.png)

### Kiểm tra lại

Chạy `tests/humor_smoke.gd` bằng Godot với hồ sơ cách ly `story-test-*` như `tests/pho_smoke.gd`. Đặt APPDATA và MYHOMETOWN_STORY_TEST_ROOT cùng trỏ tới thư mục thử trống. Dùng cửa sổ 640×360 để ghi chín ảnh vào hồ sơ thử. Bài test dựng sẵn vị trí thực khách, shipper, chó và xe, đặt lại thời gian chờ giữa các ca và thử cả cỡ chữ lớn. Kết quả mong đợi là `Humor failures: 0`. Khi chơi thường còn phụ thuộc thời điểm, vị trí, thời tiết và xác suất.

## Một cảnh, một bong bóng

Mỗi lần diễn chỉ một nhân vật hiện một câu trọn vẹn trong một bong bóng nhỏ, khoảng 2,5–3,5 giây. Không đổi chữ, không hiện bong bóng phản hồi hay dấu ba chấm riêng. Các nhân vật còn lại chỉ phản ứng bằng cử chỉ. Không cần nhấn phím, không mở hội thoại hoặc lựa chọn, không dừng di chuyển. Nếu người chơi mở giao diện hay rời cảnh, ẩn bong bóng và không phát lại trong cùng lượt diễn.

## Kịch bản

| Mã | Người nói | Câu duy nhất | Hành động và thời điểm hiện |
|---|---|---|---|
| H11 | Bà Sáu | “Thế có người yêu chưa cháu?” | Thấy người chơi đi ngang, bà ngừng tay, nghiêng đầu hỏi rồi làm tiếp. |
| H13 | Khách gọi phở | “Bác bỏ giùm cháu cả họ nhà hành nhé!” | Khách xua tay khi thấy bác sắp rắc hành. Bác rụt tay lại. |
| H14 | Bác Năm | “Vẫn như cũ hả cháu?” | Lần đầu người chơi đến gần quầy, bác với tay lấy bát rồi khựng lại. |
| H15 | Bác Năm | “Hai bác giành nhau từ lúc phở còn nóng đấy!” | Hai khách cùng bàn vừa ăn xong, cùng chìa ví rồi đẩy tay nhau. Bác khoanh tay chờ. |
| H16 | Khách vừa được phục vụ | “Ủa, bát cuối của mình có anh em sinh đôi à?” | Bác vừa đặt bát xuống đã bưng thêm một bát sang bàn khác. Khách nhìn theo, đũa khựng giữa chừng. |
| H17 | Khách ăn kiêng | “Cháu ăn kiêng, lấy đúng hai cái quẩy thôi!” | Khách xoa bụng, giơ hai ngón tay rồi kéo đĩa quẩy về phía mình. |
| H18 | Shipper | “Em tới rồi, mỗi tội nhầm bên đường!” | Shipper nhìn sang người chơi ở lề đối diện, tiếp tục chạy theo tuyến giao hàng. |
| H20 | Chó ở hiên nhà | “Gâu! Gâu!” | Chó đuổi theo xe máy đang chạy rồi trở về đúng chỗ cũ. |
| H23 | Người đi xe máy | “Ủa, quay lại đón ai nữa vậy?” | Xe đã dừng nhường đàn gà. Câu hiện đúng lúc con cuối cùng quay đầu. Gà mẹ ngoảnh lại, gà con chạy theo. |

## Điều kiện riêng

- **H11**. Từ ngày sau khi nhận thưởng nước mắm, chỉ hiện lúc Bà Sáu rảnh và người chơi ở gần. Mỗi lượt chơi một lần, đánh dấu khi bong bóng đã hiện. Không ghi tình trạng tình cảm hay thay đổi thân thiết.
- **H14**. Trước lần mua đầu tiên và trước khi P7 hé lộ chuyện cũ. Mỗi lượt chơi một lần, đánh dấu khi câu đã hiện. Không thêm manh mối, không chặn mua nhanh.
- **H13, H15, H16, H17**. Hoạt cảnh 5–8 giây kể cả cử chỉ. H16 cần có hai bàn được phục vụ gần nhau. Không thay đổi tồn kho, tiền, công thức hay suất ăn của người chơi.

Giữ nguyên bảy vị trí sự kiện trong `scripts/pho_encounters.gd` và giới hạn 127 của `life.pho.scenes`. Các cảnh mới dùng `life.humor` để ghi nhớ theo ngày hoặc theo lượt chơi. `pho_dining_room.gd` và `pho_diner_art.gd` vẽ cử chỉ theo trạng thái phục vụ. Xem [dữ liệu lưu](../technical/SAVE_MIGRATION.md).

## H18 · Em đến rồi

Chỉ xét đơn Phở Bác Năm khi người chơi ở ngoài trời, nhìn thấy shipper đang tiếp cận phía bên kia đường và còn đủ thời gian đọc. Mỗi đơn chỉ thử một lần. Nếu người chơi vào nhà hoặc xe đến sớm thì ẩn câu đang hiện. Thông báo nhận món và nút tương tác chỉ xuất hiện khi xe thực sự tới. Dùng đường đi, thời gian và trạng thái đã thanh toán trong `scripts/food_delivery.gd`. Không áp dụng cho đơn tạp hóa.

## H20 và H23 · Hoạt cảnh ngoài đường

- **H20** dùng [bộ điều khiển chó đuổi](../gameplay/DOG_CHASE.md). Xe máy được tăng tốc 12% trước khi áp dụng quy tắc nhường đường. H20 chỉ đuổi xe nền. Shipper có cảnh D06 riêng.
- **H23, 7–9 giây**. Chọn một đoạn đường bê tông Xóm Vườn có hai lề thông thoáng. Gà mẹ và hai gà con sang đường, xe dừng từ trước. Con cuối chạy ngược lại vài bước rồi chạy theo đàn. Xe chỉ chạy tiếp khi đường trống.
- Dữ liệu biên dịch chỉ có bốn làn xe ở Khu phố và một ở Trung tâm. Đề xuất một lượt xe máy riêng cho H23, đi vào và ra ngoài khung hình. Không mở tuyến giao thông thường xuyên ở Ngoại ô. Dùng tài nguyên hiện có trong `street_life.gd` và `garden_flocks.gd`, kiểm tra đường đi trước khi bắt đầu. Giữ quy tắc đàn gà thường tránh lòng đường. Không tạo va chạm mới, không chọn điểm sát cầu, cửa hay ranh khu.
- Khi đổi khu, dỡ vùng, vào nhà hoặc hết thời gian, giải phóng trạng thái chờ xe và trả vật nuôi về lịch thường. Không để xe xuyên qua gà hay chó dịch chuyển trước mắt người chơi.

## Nhịp xuất hiện

- H11 và H14 tự hiện khi đến gần, không yêu cầu tương tác. Ưu tiên hội thoại chính, P7 và giao dịch. Các cảnh tự chạy không khóa phím, kéo camera hay bật hộp thoại lớn.
- H13/H15/H16/H17 tối đa một cảnh mới mỗi lượt ghé, hai cảnh mới mỗi ngày, mỗi mã một lần/ngày. Bảy cảnh cũ vẫn chạy theo lịch. H18 thử ở 30% đơn hợp lệ, tối đa một lần/ngày.
- H20/H23 thử ở 25% lượt đi vào vùng đủ điều kiện, tối đa một lần mỗi mã/ngày. Không quay số lại mỗi khung hình. Giãn cách 90 giây chơi giữa hai cảnh tự chạy mới. Không phát đồng thời hai cảnh.
- Tôn trọng tùy chọn bong bóng thoại và hai cỡ chữ. Không chạy màn gây cười phụ thuộc lời khi người chơi tắt bong bóng. H20/H23 vẫn có thể diễn bằng hình ảnh. Tránh mưa lớn với cảnh ngoài đường. Không thêm giọng thu, thành tích hay mục album.

## Triển khai và nghiệm thu

1. H11 và H14. Kiểm tra quyền ưu tiên trong `npc_ba_sau.gd`, `pho_point.gd` và bộ điều phối tương tác. Thử đi ngang, đứng lâu, quay lại, save cũ, Tiếp tục và Chơi mới. Xác nhận P7 không tăng tiến độ.
2. H13/H15/H16/H17. Mở rộng `tests/pho_dining_smoke.gd` để ép từng cảnh, cả bảy cảnh cũ, thiếu khách, đóng quán, đổi ngày. Kiểm tra chữ ở 640×360 và cỡ lớn.
3. H18. Kiểm tra giao phở, tạp hóa, đổi hướng, vào nhà, túi đầy, tải lại đơn đã trả. Đối chiếu tiền, món, thời điểm cho nhận với lúc không có cảnh.
4. H20 rồi H23. Ghi hình từng cảnh. Thử đứng giữa đường, chạy khỏi camera, chuyển khu, quay lại và gặp mưa. Kiểm tra không kẹt xe, không nhân đôi đàn, không chắn mục tiêu nhiệm vụ.
5. Đếm số lần hiện trong mỗi cảnh. Với bong bóng bật và đủ điều kiện phải đúng một lần, kể cả khi nhân vật đổi hướng. Kiểm tra không bật lại sau khi bị ngắt, không có lượt đáp và không khóa điều khiển. Khi tắt bong bóng phải có 0 lần hiện.
6. Chơi thử một ngày có quán, giao hàng, đi phố và ra đồng. Ghi số lần gặp, thời gian đọc, cảnh bị bỏ lỡ và điều chỉnh xác suất trước khi nghiệm thu.
