# 4.2 · Giảm các lượt đi giao và báo lại

## Điều người chơi có thể làm

1. Ghé thẳng Cô Lan hoặc Bà Sáu theo bất kỳ thứ tự nào. Lời chào gần nhân vật không tự nhận việc. Khi xác nhận cuộc gặp, trò chơi ghi lại chuyện Đêm Rằm đã nghe.
2. Giao bánh cho khách và nhận 20.000 đồng tại chỗ. Bản lưu cũ đã giao bánh nhưng chưa lấy tiền vẫn cho nhận tại Cô Lan.
3. Theo Tuấn từ sân chung đến Công viên hoặc tự đi. Ở đài phun, chọn nhận lời tìm mèo ngay hoặc gặp Bác Tư trước. Bác bước ra đón khi mèo đi theo người chơi. Nói chuyện với bác để nhận thưởng.
4. Đưa nước mắm cho Bà Sáu để lấy danh sách. Nếu có sẵn chai trong túi, bà vẫn chỉ đường ra chợ.
5. Chọn hai trong ba sạp. Chia sáu bó rau, đặt ba khay cá chừa lối giữa hoặc ghép ba bảng giá. Có thể quay lại chọn nhanh. Sai thì sửa ngay. Cô Mai và Cô Hạnh kể chuyện nguyên liệu tại sạp. Vẫn phải ghé người có lời kể còn thiếu. Khi chọn đúng công thức, một người giúp mang lá hoặc xửng.
6. Trước khi có ảnh cũ, tương tác ở sân Hoa Sen, chòi Bàu Sen hoặc cầu gỗ và chọn **Ghi lại cảnh này**. Sau khi có ảnh, có thể dùng một ghi chép ngay hoặc trong **J → Cốt truyện**. Luôn cần tự ghé ít nhất một nơi. Gặp Tuấn tại chỗ nếu có chỗ đứng hoặc đến Bến xe. Rời xa hay tải lại vẫn gặp Tuấn ở Bến xe.
7. Cùng Tuấn kê bàn về phía bồn cây hoặc chọn vị trí trực tiếp. Bà Sáu ghé sân. Vẫn cần chọn hai trong ba lời mời và hai trong ba quầy.
8. Nói chuyện tại các điểm chuẩn bị hội để nhận việc hoặc để sau. Lời kể đầu game và bí quyết Bà Sáu kể ở sạp chè được đối chiếu lúc nhận nhiệm vụ tương ứng. Mỗi phần thưởng lễ hội vẫn cần xác nhận trên bảng. Nhật ký cốt truyện gợi ý tối đa ba việc phụ hoặc việc hội đang làm trong khu hiện tại. Chọn một dòng mới đặt mốc.

[Chia rau](../screenshots/quest_flow/greens.png) · [Gặp Tuấn bên cầu](../screenshots/quest_flow/photo.png) · [Kê bàn](../screenshots/quest_flow/table.png) · [Sân chung](../screenshots/quest_flow/stations.png)

## Kiểm tra

Trong Godot 4.7.2, mở dự án và nhấn F5. Chọn chơi mới với hồ sơ thử riêng. Dùng E để tương tác và J để xem nhật ký. Thử đóng giữa lúc chia rau, chọn sai ô kê bàn, lưu sau khi ghi cảnh và mở lại. Không cần sửa scene trong trình biên tập.

Kiểm thử tự động từ thư mục dự án trong PowerShell với Godot có trong PATH.

```powershell
$profileRoot = Join-Path $env:TEMP ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $profileRoot | Out-Null
$env:APPDATA = $profileRoot
$env:MYHOMETOWN_STORY_TEST_ROOT = $profileRoot
godot --headless --fixed-fps 60 --path . --script tests/flow_smoke.gd
```

Tìm dòng `Quest flow failures: 0` và kiểm tra không có `SCRIPT ERROR`. Dùng một hồ sơ trống mới cho mỗi lượt. `tests/main_story_smoke.gd` kiểm tra lộ trình qua Bến xe, lưu cũ và các kết thúc. Các ghi chép được lưu ở `quests.main_story.notes` dưới dạng danh sách tùy chọn. Lưu cũ thiếu trường này được xem là chưa có ghi chép.

## Quãng đường thử

Đo bằng `tests/story_walk.gd` ở chế độ headless với `--fixed-fps 60`. Đặt cả `APPDATA` và `MYHOMETOWN_WALK_ROOT` tới cùng thư mục trống có tiền tố `pacing-test-`. Chọn tuyến bằng `MYHOMETOWN_ROUTE`. Xem `metrics.txt` trong thư mục đó.

| Tuyến | Quãng đường | Kết quả |
| --- | ---: | --- |
| main trước 4.2 | 59.110 px | 0 lỗi |
| main sau 4.2 | 47.050 px | 0 lỗi |
| market sau 4.2 | 52.576 px | 0 lỗi |
| resume sau 4.2 | 53.713 px | 0 lỗi |

Tuyến main mới nhận tìm mèo tại đài phun, dùng lời kể đã nghe và vẫn tới Bến xe xác nhận ảnh. Quãng đường giảm 12.060 px, khoảng 20,4%. Mèo và hướng tiếp cận NPC có thể làm số đo dao động. Cần chơi thử với người mới để đánh giá thời lượng, mức dễ hiểu và cảm giác lặp lại.
