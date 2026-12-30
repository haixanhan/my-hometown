# P9 · Những khoảnh khắc nghỉ ngơi

## Cách chơi

Nhấn **E** hoặc **A** bên ghế. Tại sân trà đá, chọn **Ngồi nghỉ** trong bảng khám phá. Nhân vật vẫn có thể ngồi khi đầy sức hoặc khi đã hồi đủ 20 điểm trong ngày. Mỗi 0,5 giây hồi 1 điểm cho đến khi chạm giới hạn. Thời gian trong game vẫn trôi bình thường.

- Sau 2 giây, HUD mờ dần. Sau 4 giây còn đồng hồ và gợi ý thao tác. Sau 8 giây game chọn tối đa một cảnh. Đôi khi cả buổi chỉ có tiếng phố.
- **E/A** để đứng dậy. Khi mèo đến gần và hiện gợi ý, phím này chuyển sang vuốt mèo. Di chuyển hoặc **Esc/B** luôn cho phép rời ghế.
- Khi còn thiếu năng lượng, nhấn phím **1–5** của ô chứa trà đá hoặc nước mía. **X** trên tay cầm chọn ly đầu tiên. Đến ngụm đầu mới trừ vật phẩm và cộng đúng giá trị trong cơ sở dữ liệu. Hủy sớm không mất nước.
- Tắt hội thoại đời thường để ẩn lời nói và suy nghĩ. Dùng `-- --reduced-fx` khi chạy Godot để giảm một số chuyển động và tắt chuyển cảnh mờ của HUD.

## Các địa điểm

| Khu | Gợi ý |
| --- | --- |
| Khu phố | Ghé sân trà đá tìm Tuấn, nghỉ gần Bác Tư sau khi đưa mèo về, hoặc ghé quán phở. |
| Chợ | Xem người bán dọn hàng và nghỉ trưa. |
| Công viên | Thử đến sáng sớm để gặp người chơi cờ hoặc ngồi cạnh một vị khách lạ. |
| Trường học | Ghé sân Hoa Sen từ 16:30 đến trước 16:45. Có thể thấy cảnh tan học cả khi đi bộ. |
| Trung tâm | Nghỉ giữa phố và quan sát những người đi làm. |
| Bến xe | Xem cảnh chờ xe, tiễn người thân hoặc đón người về. |
| Cánh đồng | Ghé từ 16:30 đến 18:30 để ngắm chiều xuống. Tối quang trời có thể gặp đom đóm. |
| Ngoại ô | Để ý diều lúc chiều có gió. |
| Bờ sông | Tìm hai ghế sát mép nước phía đông. Sau khi thả thuyền giấy ở P6, có thể gặp lại một chiếc cùng màu. |

[Người ngồi cạnh](../screenshots/rest/stranger.png) · [Vuốt mèo](../screenshots/rest/cat.png) · [Tuấn](../screenshots/rest/tuan.png) · [Tan trường](../screenshots/rest/school.png) · [Bến xe](../screenshots/rest/mother.png) · [Đom đóm](../screenshots/rest/fireflies.png) · [Thuyền](../screenshots/rest/skiff.png) · [Đèn lồng](../screenshots/rest/lantern.png)

## Tần suất và bản lưu

Khi đủ điều kiện, lượt chọn chia thành 40% yên tĩnh, 30% đời thường, 15% suy nghĩ, 10% gặp người hoặc mèo và 5% cảnh hiếm. Nếu nhóm đã hết cảnh phù hợp, giữ yên tĩnh. Các số 3–10 trong bảng cảnh hiếm là trọng số tương đối trong nhóm 5%. Một số cảnh theo lịch hoặc khi đứng trú mưa có điều kiện riêng.

Mười hai cảnh hiếm gồm mèo ngủ, chó đuổi xe giao hàng, hai người chơi cờ, trẻ làm rơi kem, hàng rong ngủ gật, đom đóm, diều tuột dây, che ô cho người lạ, bạn cũ gặp lại, mẹ đón con, Tuấn ngủ gật và đèn lồng sau Đêm Rằm. Cảnh đèn lồng chỉ xuất hiện một lần trong bản lưu.

Sau mỗi lượt chọn, kể cả lượt yên tĩnh, chờ 60 giây chơi trước lượt kế tiếp. Mỗi lần ngồi chỉ chọn một lượt. Lịch sử theo ngày, ba suy nghĩ gần nhất, dấu thuyền, dấu đèn lồng và thời gian chờ nằm trong `life.rest_book` tùy chọn của save v3. Tiếp tục game không khôi phục tư thế ngồi. Không có phần thưởng, nhiệm vụ, ảnh lưu bút hay thao tác tua giờ mới.

## Kiểm thử Godot 4.7.2

Từ thư mục dự án, mở PowerShell có Godot trong PATH. Dùng một hồ sơ riêng mới cho mỗi lượt.

```powershell
$d = Join-Path $env:TEMP ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_STORY_TEST_ROOT = $d
godot --headless --fixed-fps 60 --path . --script tests/rest_moments_smoke.gd
```

Tìm `Rest moments failures: 0` và kiểm tra không có `SCRIPT ERROR`. Bộ thử dùng chung trình nạp với kiểm thử phở. Đổi `--headless` thành `--resolution 640x360` để xuất ảnh trong thư mục thử. Bộ thử gọi trực tiếp các cảnh để rà soát đồ họa, không dùng số ảnh làm thước đo xác suất khi chơi.
