# D4 · Giao diện đời sống

Chạy F5 trong Godot 4.7.2. Trong Cài đặt chọn cỡ chữ đọc Chuẩn hoặc Lớn. Không cần sửa scene trong Editor. Ảnh dưới đây chụp từ game ở 640×360 với dữ liệu thử.

| Trước | Sau |
|---|---|
| ![Phiếu phở cũ](../screenshots/ui_d4/before-large-pho.png) | ![Phiếu phở](../screenshots/ui_d4/large-pho.png) |
| ![Tạp hóa cũ](../screenshots/ui_d4/before-large-shop.png) | ![Tạp hóa](../screenshots/ui_d4/large-shop.png) |
| ![Túi cũ](../screenshots/ui_d4/before-large-home.png) | ![Tủ đồ](../screenshots/ui_d4/large-home.png) |
| ![Phiếu cũ](../screenshots/ui_d4/before-large-delivery.png) | ![Phiếu giao](../screenshots/ui_d4/large-delivery.png) |

## Kiểm tra khi chơi

1. Ghé Phở Bác Năm. So [Chuẩn](../screenshots/ui_d4/standard-dine.png) với [Lớn](../screenshots/ui_d4/large-dine.png). Phở, món ăn kèm và nước uống có giá căn phải. NL chỉ mức hồi của món. Khi chọn món, [bước xác nhận](../screenshots/ui_d4/large-bill.png) tính sức còn thiếu và tổng tiền theo cách gọi món.
2. Đến [tạp hóa](../screenshots/ui_d4/standard-shop.png). Khi thân thiết từ 3 điểm, trà đá còn 2.400 đ, nước mía còn 8.000 đ. Thử [thiếu tiền](../screenshots/ui_d4/large-short.png), [túi đầy](../screenshots/ui_d4/large-full.png) và [tiền dành cho nước mắm](../screenshots/ui_d4/large-reserve.png). Nước mắm là vật phẩm nhiệm vụ nên không chiếm ô mang theo.
3. Về nhà mở [tủ đồ](../screenshots/ui_d4/standard-home.png) bằng I/Y. Xem [mô tả](../screenshots/ui_d4/large-details.png), chọn chồng có ít nhất hai món và nhấn T/X hoặc kéo bằng chuột phải. Khi [tách đồ](../screenshots/ui_d4/large-split.png), ↗ đánh dấu nguồn, × đánh dấu đích không nhận được. Kiểm tra lại số lượng sau Tiếp tục.
4. Xem biểu tượng cần tre ở [phần câu cá](../screenshots/ui_d4/large-fish.png) và bánh Trung thu ở [bảng chuẩn bị](../screenshots/ui_d4/large-festival.png). Bài chụp mở trực tiếp các bảng để so bố cục, không chứng minh điều kiện mở khóa ngoài game.

## Kiểm thử

Chạy trong PowerShell riêng với Godot 4.7.2 trên PATH. Bài chụp cần cửa sổ và hồ sơ mới.

```powershell
$d = Join-Path $env:TEMP ('block-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_BLOCK_TEST_ROOT = $d
rtk proxy godot --max-fps 60 --path . --script tests/lifestyle_ui_smoke.gd
```

Kết quả `Interface captures complete. Failures: 0`. Kiểm tra cạnh trái nhãn giá, nút cuối trong vùng cuộn, giá trừ thực tế, giới hạn tiền, hai nhóm ô và trạng thái chuyển đồ. Các bài `phase1`, `life_rpg`, `errands`, `pho`, `fishing`, `festival_story` và `main_story` đều đã in tổng kết 0 lỗi trong đợt D4. Bài phase1 cố ý nạp bản lưu sai. Các cảnh báo tương ứng là dự kiến.

Chưa kiểm chứng với người chơi mới hoặc tay cầm vật lý. Khi thử, yêu cầu người chơi tìm mức hồi và giá trước khi mua, phân biệt kho và túi, rồi tự chuyển đồ và mở lại bản lưu.
