# Chó đuổi trong khu phố

[Xem GIF quay từ Godot](../screenshots/dog_chase/pursuit.gif) · [Cảnh sủa](../screenshots/dog_chase/bark.png)

## Cách chơi

- Ngày đầu chỉ có người đi đường bị đuổi. Từ ngày thứ hai, giữ Shift và chạy trong phạm vi 58 px gần chó đang nghỉ. Mỗi lần tiếp cận đủ điều kiện có 50% khả năng kích hoạt. Chó ở hiên gần tiệm bánh là một điểm dễ thử.
- D01 và D02 dùng các pha phát hiện 0,42 giây, cảnh báo 0,52 giây, chạy 3–5 giây, phanh và quay về. Khi đang chạy, chó chọn đường thẳng nếu thông thoáng, nếu gặp góc khuất thì lần theo các điểm mục tiêu đã đi qua. Nếu bị chắn hoặc cách nhà khoảng 390 px, chó dừng rồi quay về. Điều khiển người chơi vẫn hoạt động.
- R01 trừ một lần 8 NL theo hạn mức sự cố. Mỗi ngày tối đa một lần đuổi người chơi, ba lần đuổi người đi bộ, hai lần đuổi xe tính cả shipper. Các cảnh cách nhau 90–150 giây chơi tự do. Giới hạn H20 riêng vẫn áp dụng. Continue giữ giới hạn và thay đổi năng lượng, đưa thú về sinh hoạt thường ngày.
- Mỗi cảnh có tối đa một bong bóng ngắn tùy thiết lập. Tiếng sủa theo nhịp và các hiệu ứng báo động, bước chân, trượt, nước bắn dùng âm thanh SFX sẵn có. Chưa có bộ thu âm riêng cho bảy âm thanh trong đề xuất. GIF không có âm thanh.

## Mục tiêu và biến thể

D03, D04 và D07 sử dụng tuyến người đi bộ, người chạy và trẻ đang chạy chơi tại công viên. Trẻ chơi đuổi bắt có trái tim và không chọn biến thể giận dữ. D05 dùng xe máy nền H20, vẫn kiểm tra nhường đường. D06 theo xe giao hàng đang di chuyển, kết thúc khi xe tới nơi. Không sửa thời hạn hoặc hàng đã đặt.

Mỗi lần chọn tối đa một biến thể, theo xác suất cơ sở trước khi kiểm tra điều kiện.

| Mã | Xác suất | Điều kiện và kết quả |
| --- | ---: | --- |
| D08 | 8% | Chuyển hướng khi có mèo cảnh trong tầm nhìn và đường trống. Không chọn mèo nhiệm vụ. |
| D09 | 5% | Trượt khi đi sát một vũng nước còn ướt. |
| D10 | 3% | Thêm chó thứ hai nếu có lối thông ở gần. Chó này chỉ hiện trong cảnh. |
| D11 | 10% | Có tín hiệu gọi từ nhà, chó dừng sớm và trở về. |
| D12 | 10% | Khi người chơi quay lại nhìn chó và đứng yên ít nhất nửa giây trong phạm vi 85 px, chó lùi lại. |
| D13 | 8% | Chó đến chơi. Miễn trừ R01, hồi tối đa 5 NL khi chó đến đủ gần và còn hạn mức lộc. |
| D15 | 8% | Mệt sớm, nằm nghỉ rồi quay về. |

## Kiểm tra

Godot 4.7.2 không cần thiết lập thêm trong Editor. Dùng thư mục tạm mới cho mỗi lần chạy.

```powershell
$profileDir = Join-Path $env:TEMP ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $profileDir | Out-Null
$env:APPDATA = $profileDir
$env:MYHOMETOWN_STORY_TEST_ROOT = $profileDir
godot --headless --path . --fixed-fps 60 --script tests/dog_chase_smoke.gd
```

Log mong đợi gồm `Outdoor world ready.`, `Dog chase failures: 0`, `Pho smoke failures: 0`. Để ghi hình, bỏ `--headless`, thêm `-- --preview` cuối lệnh. Chế độ này chọn trước D12 để kiểm tra chuyển hướng và ghi 106 khung hình trong thư mục tạm. Kết quả là `Dog preview failures: 0`.

Bộ sprite 48×32 px gồm 8 bước chạy và 6 tư thế trên mỗi hàng. Tạo lại bằng `python -B tools/generate_dog_chase.py`. Hàng ngang lật đối xứng, hai hàng còn lại dùng cho hướng lên và xuống.
