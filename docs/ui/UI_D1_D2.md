# Phố Nhà Mình · Đợt đầu D1 và D2

[Kế hoạch](../planning/UI_UX_MASTER_PLAN.md) · Godot 4.7.2, Windows D3D12, AMD Radeon Graphics. Ảnh 640×360 từ bài HUD, hồ sơ mới, không dùng bản lưu người chơi.

| Trước | Khi vừa đến cửa | Sau 12 giây |
|---|---|---|
| ![Trước](../screenshots/ui_d1/before-hud.png) | ![Tại cửa](../screenshots/ui_d1/after-hud.png) | ![Thu gọn](../screenshots/ui_d1/after-quiet.png) |

## Quy tắc đang chạy

- Mục tiêu đầu “Đọc bảng chào khu phố” giữ nguyên khi đổi thiết bị. Phím E/A nằm ở lời nhắc của đối tượng đang tương tác.
- Dải J/K/L hay LB/RB/R3 hiện 12 giây khi vào game hoặc đổi thiết bị. [Cài đặt](../screenshots/ui_d1/after-audio.png) luôn nhắc lại các phím. Chọn hoặc dùng vật phẩm và thay đổi túi đồ đưa thanh nhanh về độ đục 100%, sau 5 giây còn 82%.
- Năng lượng hiện 4 giây sau khi giá trị thay đổi, luôn hiện từ [20 điểm](../screenshots/ui_d1/after-energy-low.png) đến [0 điểm](../screenshots/ui_d1/after-energy-empty.png). [Sổ sinh hoạt](../screenshots/ui_d1/after-life.png) ghi số điểm khi mở. Ví và nút về menu vẫn giữ nguyên.
- [Menu](../screenshots/ui_d1/after-menu.png) dùng nút chính 14 px, viền chọn 2 px, chữ nút bị khóa sáng hơn. Nút nguy hiểm giữ nền đỏ đất khi nhấn. Theme dùng tiêu đề 20 px, chữ chung 14 px, nút thường 13 px, chữ phụ 12 px. Một số HUD dựng bằng script vẫn đặt cỡ riêng.

**Ảnh đối chiếu** · [Nhật ký](../screenshots/ui_d1/after-journal.png) · [Sổ tay](../screenshots/ui_d1/after-notebook.png) · [Bản đồ](../screenshots/ui_d1/after-map.png) · [Túi](../screenshots/ui_d1/after-bag.png) · [Xác nhận](../screenshots/ui_d1/after-return.png)

## Kiểm thử lại

Trong PowerShell tại gốc dự án, dùng Godot 4.7.2 trên PATH. Mở phiên PowerShell riêng cho bài kiểm thử để APPDATA của phiên làm việc chính không thay đổi.

```powershell
$d = Join-Path $env:TEMP ('block-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_BLOCK_TEST_ROOT = $d
rtk proxy godot --headless --path . --script tests/theme_contrast.gd
rtk proxy godot --max-fps 60 --path . --script tests/hud_smoke.gd
```

- `Theme contrast failures: 0` trên 28 phép đo. Lấy màu tâm nền từ texture hoặc StyleBoxFlat và chuyển sRGB sang tuyến tính. Tỷ lệ thấp nhất của chữ là 5,06:1 và viền chọn là 5,15:1 trên nền mẫu. Chưa đo toàn bộ icon, chữ đè cảnh hoặc trạng thái kết hợp.
- `Interface captures complete. Failures: 0` với J/K/L/M, bàn phím, chuột và tay cầm mô phỏng. Kiểm tra viewport ở cửa sổ 1280×720. Mẫu 300 khung trong nhà trước/sau đạt 60,00/60,00 FPS, p95 18,18/18,21 ms. Đây là phép đo ngắn.
- `Phase 10 smoke complete. Failures: 0` trên hồ sơ phase10-test riêng.
- `Main story smoke complete. Failures: 0` qua bốn chương. Hai phép kiểm tra cũ đòi hậu tố A/E trên mục tiêu đầu đã chuyển sang kiểm tra nhãn phím tương tác và nội dung mục tiêu độc lập.

**Còn mở** — Cảnh chợ, mở đầu, cửa hàng và lễ hội cần bộ ảnh cùng phiên bản. Cần đo diện tích HUD, kiểm tra tay cầm thật, thử thời gian thu gọn với người mới và nghiệm thu các tỷ lệ màn hình còn lại. Không cần chỉnh scene trong Editor.
