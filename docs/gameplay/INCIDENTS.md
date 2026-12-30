# Chuyện xui đầu ngõ

Từ ngày 2, người chơi có thể gặp các tình huống sau trong lúc tự do đi ngoài phố. Đi bộ giúp tránh phần lớn sự cố. Mỗi lần chỉ có một câu ngắn nếu bật tiếng chuyện trò, kèm số tiền hoặc năng lượng thay đổi. Không cần bấm nút để đóng.

| Mã | Khi nào gặp | Kết quả |
| --- | --- | --- |
| [R01](DOG_CHASE.md) | Chạy trong phạm vi 58 px gần chó nghỉ, 50% mỗi lần tiếp cận đủ điều kiện | Chó đuổi 3–5 giây, −8 NL một lần. D13 miễn trừ và hồi tối đa 5 NL khi tới gần |
| [R02](../screenshots/incidents/R02.png) | Chạy lên vỏ chuối ở khu phố, chợ hoặc công viên | Loạng choạng, −5 NL |
| R03 | Đi dưới mưa lớn đủ 20 giây. Sau 14 giây có nhắc tìm mái che | −8 NL. Trú dưới mái để đặt lại thời gian |
| R05 | Giẫm phân bò ở cánh đồng hoặc ngoại ô | Ruồi bay và dấu dép, −4 NL |
| R07 | Chạy sát trâu. Lùi quá 68 px trong 1,4 giây cảnh báo để tránh | Trâu đuổi, −10 NL |
| [R09](../screenshots/incidents/R09.png) | Mỗi 620 px chạy liên tục có 20% khả năng rơi tiền nếu đường chạy đủ dài để quay lại | Rơi 2.000–5.000 đ. Quay lại trong 12 giây để tự nhặt đủ |
| R11 | Chạy va ly trà đá gần sân chung | Đá văng, đền 3.000 đ |
| [R12](../screenshots/incidents/R12.png) | Chạy qua rổ rau ở chợ | Rau văng, đền 3.000 đ |
| R19 | Đứng 1,2 giây trên đĩa ăn thử cạnh Cô Lan | 60% +15 NL, 30% +5 NL, 10% cay −5 NL |
| [R25](../screenshots/incidents/R25.png) | Lại gần Ông Địa ở sân chung khi đủ điều kiện khai hội và chưa kết thúc hội | 30% quạt −3 NL, 70% ăn kẹo ngay +5 NL |

Bốn đạo cụ R02, R05, R11, R12 được chọn riêng theo ngày và hạt giống của lượt chơi, mỗi loại có 70% cơ hội xuất hiện. Khi người chơi đến quá gần trước lúc đạo cụ xuất hiện, họ phải lùi ra rồi tiến lại mới có thể bị tính va chạm.

## Giới hạn

- Mỗi mã tối đa một lần mỗi ngày. Hai sự kiện cách nhau ít nhất 180 giây chơi tự do ngoài trời. Tối đa hai lần thiệt hại mỗi ngày, tổng không vượt 15 NL hoặc 8.000 đ. Tiền đã nhặt lại vẫn tính vào giới hạn.
- Xét trước khi trừ. Dưới 20 NL thì miễn trừ năng lượng. Dưới 15.000 đ sau khi dành riêng khoản ứng của Bà Sáu thì miễn trừ tiền. Khi bị chặn, kết quả xấu của R19 và R25 chuyển thành +5 NL. Hồi tối đa tới 100 NL.
- Tạm ngưng trong lúc nghỉ, hội thoại, mở bảng, vào nhà, xem phim và khi có gợi ý P7. Không dùng ô túi, thay đổi đơn giao hoặc cập nhật tiến độ truyện.
- Tỉ lệ gặp thực tế phụ thuộc đường đi và thói quen chạy. Cần đo qua các lượt chơi dài trước khi kết luận về phân bổ giữa hành động, môi trường và bất ngờ.

## Kiểm tra trên Godot 4.7.2

Chạy scene chính tới ngày 2, đi bộ và chạy qua cùng đạo cụ, thử quay lại nhặt một tờ tiền sau khi Continue. Không cần chỉnh scene trong Editor. Dùng hồ sơ tạm cho kiểm thử tự động.

```powershell
$profileDir = Join-Path $env:TEMP ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $profileDir | Out-Null
$env:APPDATA = $profileDir
$env:MYHOMETOWN_STORY_TEST_ROOT = $profileDir
godot --headless --path . --fixed-fps 60 --script tests/incident_smoke.gd
```

Kết quả mong đợi gồm `Outdoor world ready.`, `Incident failures: 0` và `Pho smoke failures: 0` từ bộ kiểm thử dùng chung. Bỏ `--headless` để ghi ảnh vào thư mục tạm.
