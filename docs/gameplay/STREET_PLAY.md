# Chuyện nhỏ trong xóm

Chạy F5 từ menu. Đi lại để chạm lá, hoa, cây mắc cỡ, bóng, lon hoặc vũng nước. Quay mặt về đồ vật rồi nhấn E hoặc A khi hiện gợi ý. Cửa ra vào và mục tiêu có sẵn được ưu tiên. Không cần chỉnh scene.

- Ở sân thể dục, nhấn E cạnh xích đu, dùng trái/phải theo nhịp rồi E hoặc Esc để xuống. [Xem tư thế ngồi](../screenshots/street_play/seated.png).
- Ở công viên hoặc sân trường, đi bộ để đẩy bóng, chạy để sút mạnh hoặc giữ E tối đa một giây để ngắm lực. Thử chuyền cho nhóm trẻ em.
- Ở Bờ sông, tìm [thuyền giấy](../screenshots/street_play/boat.png) và [chồng đá nhỏ](../screenshots/street_play/stone.png). Thả E ở vạch xanh để ném xa. Kỷ lục được lưu trong trường tùy chọn `life.skip_record` từ 1 đến 8.
- Ghé khu phố để gõ cửa tại thảm đỏ, bấm chuông xe hoặc đá lon vào xe đạp hay thùng rác. Khi mưa, chạy qua vũng nước rồi vào [mái che sọc đỏ](../screenshots/street_play/awning.png).
- Thử đi qua bụi hoa và cây mắc cỡ ngoài đồng. Chạy gần chim hoặc chó, quan sát khi gió cuốn lá và giấy. Cài đặt hội thoại đời thường và hiệu ứng âm thanh vẫn áp dụng.

Các tương tác 01–13 và 17–20 chỉ dùng trạng thái tạm trong phiên, trừ kỷ lục. Không thêm 14–16. Bóng và lon trở lại vị trí ban đầu khi qua ngày. Các điểm tương tác được đặt theo ô trong [dữ liệu](../../data/world/street_play.json). Chạy `python -B tools/generate_street_play.py` sau khi biên dịch lại bản đồ. Kho [phản ứng](../../data/world/street_reactions.json) có 84 câu.

## Kiểm thử Godot 4.7.2

Chạy PowerShell trong thư mục dự án với hồ sơ thử mới.

```powershell
$d = Join-Path ([IO.Path]::GetTempPath()) ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_STORY_TEST_ROOT = $d
godot --headless --fixed-fps 60 --path . --script tests/street_play_smoke.gd
```

Output cần có `Outdoor world ready.`, `Street play failures: 0` và không có lỗi script. Bộ thử dùng lại trình nạp của `pho_smoke` nên cũng in kết quả đó khi kết thúc. Thay `--headless` bằng `--resolution 640x360` để chụp ảnh vào thư mục thử.
