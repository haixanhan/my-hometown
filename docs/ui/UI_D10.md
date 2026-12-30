# D10 · Thử nghiệm kín Phố Nhà Mình

30/12/2026 · Windows x86-64 · Godot 4.7.2 stable · D3D12 Forward+ · AMD Radeon(TM) Graphics.

**Có thể thử nội bộ. Chưa duyệt 1.0.** Chưa có lượt người mới nào được ghi nhận, Godot phát hiện 0 tay cầm. Còn phải đo thời lượng bốn chương, rà soát P1 và xác minh khựng hình trên thiết bị đích. Xem [quyết định phát hành](../../RELEASE_READINESS.md).

## Gói bàn giao

Thư mục cục bộ `build/d10-d93dcb2c5c1d4216a72bae1e2ce6222c/` nằm ngoài Git. Cả hai ZIP đã kiểm CRC. Chưa gửi ra ngoài.

| Tệp | SHA-256 |
|---|---|
| PhoNhaMinh-D10-Windows.zip | `a5aba7d946f13547f373510174e7f1a93da1359a7ca778ea4339dedada8c60db` |
| PhoNhaMinh-D10-Observer.zip | `6b6a698bde1078420b18abf115e1dee7393adc5ad2525cd8112f5573ce42258c` |
| PhoNhaMinh.exe | `b8b6d372d1fad64fc0b2aff98e8240a3cde43deaba5a1286663460c033f7a91d` |
| PhoNhaMinh.pck | `9eebf5c70fba4d1aa38b76bb3e53298b20b35a784a511fbc41232b57c577946d` |

Giải nén toàn bộ gói Windows và mở EXE cạnh PCK. [Menu D10](../screenshots/ui_d10/menu-640x360.png) hiện nhãn ở góc phải dưới. [Chơi mới](../screenshots/ui_d10/new.png) và [Tiếp tục](../screenshots/ui_d10/continue.png) dùng `%APPDATA%\Godot\app_userdata\MyHomeTown-Beta10`. Bản thường tiếp tục dùng MyHomeTown. Hồ sơ thử cùng tài khoản Windows dùng chung một ô lưu. Dùng tài khoản thử trống cho từng người.

## Phiên quan sát

Giải nén riêng gói Observer và mở [ui/closed_beta.html](closed_beta.html). Xem [hướng dẫn](D10_FACILITATOR.txt). Dùng cùng máy ghi chép, xuất JSON sau từng lượt. Khi nhập tệp, phiếu kiểm tra mã PCK và năm mã người chơi trước khi hỏi có thay cả nhóm không. Dữ liệu nằm trên máy người quan sát. Không đưa dữ liệu người chơi vào Git.

- Bấm giờ khi có thể di chuyển. Ghi lần đầu, không gợi ý. Tại vị trí xuất phát, E mở bảng việc làm. Ghi rõ người chơi chủ động tìm việc hay tưởng đây là bảng chào. Đi gặp Cô Lan hoặc Bà Sáu trước là một tuyến khác.
- Đủ năm lượt mới xét ba ngưỡng. Ít nhất 4/5 tự đọc bảng chào trong 300 giây, 4/5 tự tìm đích tiếp theo và 5/5 tự thoát bảng. Nếu thiếu chỉ số, giữ trạng thái chờ. Nếu trượt, sửa và thử lại với nhóm mới.
- Sau 15 phút, hỏi người chơi nghĩ cần làm gì. Kiểm tra bản đồ, mua hàng, lưu và Tiếp tục. Đảo thứ tự hai mẫu sổ theo mã người chơi. Rà riêng lỗi chặn, mất dữ liệu và điều hướng dù đủ ba ngưỡng.
- Dùng tay cầm vật lý để kiểm tra chọn tên, xác nhận, quay lại, đổi sổ, đặt mốc, chia đồ, cài đặt và chuyển sang bàn phím trong bảng. Kiểm tra nhãn, lựa chọn đang giữ và khóa thao tác phía sau.
- Kiểm thử phiếu bằng Node và Edge headless trên bản giải nén đã đạt. Dữ liệu mô phỏng nằm trong hồ sơ tạm, không tính vào số lượt thật.

## Kết quả trên EXE

Bộ kiểm thử Windows đã xác nhận vùng bấm, viền và nội dung Cài đặt ở 640×360, 1280×720, 1920×1080, 2560×1440, 1920×1200 và 2560×1080. Những lần đầu tự động đổi cửa sổ chưa ổn định. Đã bổ sung chờ, khôi phục cửa sổ và thử lại khi kích thước chưa khớp. Hai lượt sau qua đủ sáu cỡ.

- Chơi mới rồi đóng và Tiếp tục giữ đúng dữ liệu. Hồ sơ thường có tệp đánh dấu trong APPDATA tạm, không bị ghi đè. Thử riêng [bản lưu sau kết truyện](../screenshots/ui_d10/ending.png) khôi phục đúng 37 câu trả lời và 185.000 đ.
- Khi đứng yên, 15 mẫu một giây cuối sau Chơi mới đạt 58–60 FPS và sau Tiếp tục đạt 59–60 FPS. Mẫu đầu sau khi vào thế giới lần lượt là 31 và 38 FPS. Có kiểm thử khác chạy cùng máy.
- Sáu cặp màu chữ và nền đặc trên ảnh 640×360 đều vượt 4,5∶1. Nhãn D10 đạt 9,91, Chơi mới 9,58, Tiếp tục khi bị khóa 6,32, tên nhiệm vụ 7,69, mục tiêu 9,02 và lời nhắc 10,13. Chưa bao phủ toàn bộ biểu tượng, trạng thái chọn hoặc nền động.

## Ổn định

[Nhật ký mẫu](D10_SOAK.txt) dùng thời gian micro giây kể từ lúc khởi động, khu vực, số khung tích lũy, số khung trên 33,33 ms, đỉnh micro giây, bộ nhớ tĩnh theo byte, số node, node mồ côi và tài nguyên. Tính thời lượng từ mẫu đầu tới mẫu cuối. Chạy PCK bằng Godot ở 640×360, đi qua chín vùng, mưa, hai nội thất, tiệc và xem lại. Có các phiên chạy đồng thời nên không dùng số đo để xếp hạng hiệu năng hai bản.

| Gói | Thời lượng | Vòng | Khung trên 33,33 ms | Đỉnh | Lỗi chức năng |
|---|---:|---:|---:|---:|---:|
| RC2 | 905,18 giây | 33 | 1.177 / 53.734 | 214,54 ms | 0 |
| D10 | 933,32 giây | 33 | 1.212 / 55.389 (2,19%) | 257,30 ms | 0 |
| D10 kiểm tra nhanh | 160,02 giây | 5 | 218 / 9.403 | 245,89 ms | 0 |

Lượt đầu dùng script mới với RC2 dừng ở chức năng chụp ảnh chưa có trên RC2. Số liệu RC2 lấy từ lượt chạy lại bằng script cùng phiên bản. Hai gói có thư mục kiểm thử riêng cạnh PCK, ngoài ZIP phát cho người chơi.

## Hồi quy trên dự án

211 script nạp được, 0 lỗi. 18 bài headless đều có dòng kết thúc 0 lỗi với hồ sơ tạm riêng, `--fixed-fps 60`.

| Nhóm | Bài kiểm thử, bỏ hậu tố _smoke.gd |
|---|---|
| Truyện và lễ hội | intro, main_story, festival_party, festival_story, memory_roll, quest_slice, quest_catalog |
| Thế giới | phase1, world_expansion, world_map, interior |
| Sinh hoạt | dog_chase, luck, economy, softlock |
| Lưu và khôi phục | save_v3, save_migration, release_end2end |

Các bài đồ họa hud_smoke, reading_smoke và ui_d7 đều kết thúc với 0 lỗi. HUD có 300 khung ở 60,02 FPS, p95 18,11 ms. Một lượt menu chỉ đạt 37,60 FPS khi chạy đồng thời, năm lượt còn lại khoảng 60 FPS. Ép thoát headless ở khung 10 báo bốn đối tượng và hai tài nguyên còn dùng. Các lượt EXE đóng cửa sổ bình thường đã qua kiểm tra log.

## Chạy lại

Không cần sửa scene trong Editor. F5 chạy bản thường. Dùng preset Windows Closed Beta để có nhãn và hồ sơ riêng. Với bản mới, xuất vào thư mục trống, lưu bộ kiểm thử ngay khi xuất và gắn phiếu cùng hướng dẫn với mã PCK mới trước khi đóng gói. Không chạy lại bước đóng gói trên ZIP đã có.

```powershell
$dir = 'build/d10-d93dcb2c5c1d4216a72bae1e2ce6222c'
rtk proxy python -B tests/windows_d7.py "$dir/PhoNhaMinh.exe" --beta --observe
rtk proxy python -B tests/packed_soak.py "$dir/PhoNhaMinh.pck" --godot godot
rtk proxy node tests/closed_beta.cjs
```

Thay godot bằng đường dẫn Godot 4.7.2 console nếu cần. Thêm `--five-cycles` cho lượt ngắn. Khi xuất bản mới, chạy `tests/packed_soak.py` với `--freeze` một lần trước khi thử và chạy `rtk proxy python -B tools/package_d10.py $dir` sau khi xác minh. Dòng mong đợi gồm `Outdoor world ready.`, `D10 profile isolated`, `Windows D7 failures: 0`, `World soak failures: 0` và `D10 survey failures: 0`.
