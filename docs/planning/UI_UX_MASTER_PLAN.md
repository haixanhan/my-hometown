# Phố Nhà Mình · Kế hoạch cải tiến UI/UX

30/12/2026 · PC Windows · [D10 thử nghiệm kín](../ui/UI_D10.md). Các ô đánh dấu dành cho công việc đã được nghiệm thu.

## Mục tiêu và giới hạn

Trong 15 phút đầu, người chơi cần tự hiểu việc tiếp theo, tìm được nơi thực hiện và biết phím tương tác sẽ làm gì. Khi đi dạo, khu phố chiếm phần lớn khung hình. Khi mở bảng, người chơi đọc được chữ, nhận ra lựa chọn hiện tại và quay lại đúng nơi vừa rời đi.

Giữ khung pixel 640×360, phóng đại theo số nguyên, tiếng Việt, năm ô mang theo và 14 ô tại nhà. Giữ phím tắt, dữ liệu lưu v3, trạng thái nhiệm vụ và các trình quản lý hiện có. Dùng [Lưu bút](../screenshots/memory_roll/end.png) làm mẫu về khoảng thở, điểm nhấn và giọng kể. Không đổi bản đồ, giá bán, hiệu quả vật phẩm hoặc luật nhiệm vụ trong đợt này.

### Bằng chứng đầu vào

- Bài HUD trên Godot 4.7.2 có cửa sổ ngày 29/12 đạt 0 lỗi, 300 khung hình đạt 60,02 FPS và p95 17,90 ms trên AMD Radeon Graphics. Có kiểm tra D-pad mô phỏng. Cần đo lại trên cùng máy và xác nhận bằng tay cầm thật.
- Ở cửa nhà, mục tiêu đọc bảng chào và lời nhắc vào nhà cùng hiển thị E. [Cảnh năng lượng thấp](../screenshots/energy/low.png) cũng cho thấy mục tiêu có E khi đang trong nhà.
- [Bản đồ](../screenshots/mid_autumn/f6-map.png), [nhật ký](../screenshots/mid_autumn/f6-journal.png) và [thực đơn](../screenshots/pho/menu.png) là ảnh tham khảo theo giai đoạn. Chụp lại trước khi kết luận lỗi còn tồn tại. Không dùng ảnh túi 27 ô làm chuẩn.

## Thứ tự giao việc

Ước tính theo ngày công cho một người phụ trách thiết kế và Godot, có sẵn công cụ chụp ảnh. Chưa tính thời gian tuyển người chơi, sửa lỗi lớn hay viết lại kiến trúc. P1 cần nghiệm thu trước 1.0. P2 làm sau khi luồng chính ổn định. Có thể chuyển P2 sang bản cập nhật nếu thiếu thời gian.

| Đợt | Phạm vi | Người chịu trách nhiệm theo vai trò | Ngày công | Điều kiện bắt đầu |
|---|---|---|---:|---|
| D1 | Chuẩn giao diện, ảnh gốc, tên sản phẩm | Thiết kế UI | 2–3 | Bản chạy được |
| D2 | HUD và tương tác | Lập trình gameplay | 3–4 | D1 |
| D3 | Nhiệm vụ, sổ và bản đồ | Thiết kế UX + lập trình UI | 4–6 | D2 |
| D5 | Đọc, điều khiển và cài đặt | Lập trình UI | 4–6 | D1, kiểm tra lại sau D3 |
| D4 | Túi đồ và thực đơn | Mỹ thuật + lập trình UI | 3–5 | D1 và mẫu chữ D5 |
| D6 | Menu, mở đầu và cảnh kết | Giám đốc thiết kế | 2–4 | Chốt tên ở D1 |
| D7 | Chơi thử, sửa và nghiệm thu | QA + quản lý sản phẩm | 4–6 | Chạy từng phần từ D1, chốt sau bản cuối |

Tổng dự kiến 22–34 ngày công. Làm D5 trước D4 để kiểm tra chữ lớn ngay trên mẫu bảng. Mỗi đợt bàn giao ảnh trước/sau cùng cảnh, danh sách thay đổi, kết quả kiểm tra và lỗi còn mở. Tách từng đợt thành thay đổi có thể hoàn tác độc lập.

## D1 · Chuẩn giao diện và mốc so sánh

- [ ] **P1** Chụp menu, tin nhắn, cửa nhà, đường phố, chợ, nhà, J/K/L, bản đồ, túi, cửa hàng, cài đặt, xác nhận thoát, lễ hội và lưu bút. Ghi mã bản dựng, độ phân giải, thiết bị nhập và trạng thái game. Dùng hồ sơ tạm riêng.
- [ ] **P1** Chốt tên hiển thị đề xuất “Phố Nhà Mình” và tên truyện “Một Góc Phố Nhỏ”. Giữ tên kỹ thuật MyHomeTown và đường dẫn dữ liệu người dùng để bảo toàn Tiếp tục.
- [ ] **P1** Lập bảng mẫu trong theme chung. Nền xanh đậm, chữ kem, nhấn vàng, khoảng cách 4/8/12/16 px. Thử chữ nội dung 13–14 px, thoại 14–16 px, tiêu đề 20–24 px. Đo tương phản chữ thường ≥ 4,5:1, dấu chọn và biểu tượng thiết yếu ≥ 3:1 trên nền thực tế.
- [ ] **P2** Chuẩn hóa nút thường, rê chuột, chọn bằng phím, nhấn, vô hiệu hóa và cảnh báo. Phân biệt bằng viền, dấu hoặc chữ bên cạnh màu.

**Nghiệm thu** — So mẫu ở 1× và 2× trên nền sáng, tối và mưa. Không mất dấu ở “Những người hàng xóm”, “Đêm hội Trăng rằm”. Đối chiếu theme với các bảng dựng bằng script. Xem `ui/themes/main_theme.tres`, `MainMenu.tscn`, `scenes/neighborhood_gameplay.tscn`, `tools/capture_ui.gd`.

## D2 · HUD và tương tác

- [ ] **P1** Truy nguồn chuỗi mục tiêu từ dữ liệu và QuestManager. Chuyển hướng dẫn điều hướng thành “Tìm bảng chào ở đầu ngõ” nếu đúng địa điểm. Chỉ lời nhắc tại mục tiêu khả dụng mới hiển thị E/A. Giữ các phím mở sổ. Không thay chuỗi bằng cách cắt ký tự hàng loạt.
- [ ] **P1** Thử hai trạng thái HUD. Khi khám phá giữ đồng hồ, thời tiết, mục tiêu ngắn và minimap theo tùy chọn. Khi nhận việc, đổi mục tiêu hoặc cần tương tác, mở rộng phần liên quan. Giới thiệu J/K/L theo nhu cầu và cho xem lại trong trợ giúp.
- [ ] **P1** Hiện ví khi mua, nhận tiền hoặc thiếu tiền. Hiện năng lượng khi chạy, hồi sức hoặc còn ≤20. Giữ cảnh báo khi cạn sức. Giảm độ nổi thanh nhanh khi nhàn rỗi, khôi phục ngay khi dùng đồ. Phản ứng theo tín hiệu và đọc trạng thái ban đầu khi Tiếp tục.
- [ ] **P2** Thử đưa nút về menu vào Cài đặt, duy trì xác nhận với lựa chọn mặc định Hủy. Chỉ bỏ lối tắt cũ khi người thử vẫn tự tìm được cách lưu và thoát.

**Nghiệm thu** — Thử cửa nhà → bảng chào → NPC → đứng sau tường → mở thoại → đóng thoại. Mỗi lần nhấn E/A phải khớp đúng lời nhắc. Kiểm tra ví và sức ở 100/20/0, mua thất bại và tải lại. So diện tích hợp các khung HUD thường trực trên cùng cảnh đứng yên ngoài trời, cùng trạng thái minimap, không tính thông báo tạm. Mục tiêu giảm 30–40% nếu người thử vẫn tìm được thông tin. Không thu nhỏ chữ để đạt tỷ lệ.

**Điểm sửa dự kiến** — `quest_hud.gd`, `scripts/interaction_manager.gd`, `scripts/ui/wallet_hud.gd`, `scripts/ui/inventory_ui.gd`, `scripts/ui/game_settings.gd`. Mở rộng `tests/hud_smoke.gd` với ca cạnh tranh lời nhắc.

## D3 · Sổ khu phố và bản đồ

[Bản tích hợp A và kết quả kiểm tra](../ui/UI_D3.md) · [Mẫu tương tác A/B](../ui/journal_ab.html). Chưa có dữ liệu so sánh từ người chơi. Giữ nguyên ba sổ riêng trong game.

- [ ] **P1** So sánh hai mẫu trên cùng nhiệm vụ. A giữ bảng riêng và thêm lối chuyển J/K/L. B dùng các tab Nhiệm vụ, Khám phá, Đời sống, Lưu bút. Giữ J/K/L và LB/RB/R3 mở thẳng mục tương ứng. Thử trước với dữ liệu giả lập trên bản mẫu. Chỉ triển khai kiến trúc chung sau khi duyệt riêng.
- [ ] **P1** Ưu tiên việc đang theo dõi. Tách chuyện chính, việc hàng xóm và việc đã xong. Hiện người giao, địa điểm, bước kế tiếp, Theo dõi và Xem bản đồ khi có dữ liệu. Giữ mục đã chọn và vị trí cuộn khi quay về.
- [ ] **P1** Toàn cảnh ưu tiên tên vùng và mục tiêu đang theo dõi. Khi phóng gần mới hiện nhãn chi tiết. Tránh chồng chữ bằng thứ tự ưu tiên. Phân biệt nhà, mục tiêu và mốc cá nhân bằng hình. Không ghi đè mốc cá nhân khi xem nhiệm vụ.

**Nghiệm thu** — Thử tìm một việc, xem đích, quay lại sổ, đổi mục, đóng và mở lại ở trong nhà và ngoài trời. So số lần mở nhầm, số thao tác và thời gian giữa A/B, đảo thứ tự thử giữa người chơi. Nếu mẫu B không cải thiện rõ hoặc gây mất lựa chọn, giữ A. Kiểm tra cả chín vùng, đặc biệt khu phố và chợ. Xem [quy tắc bản đồ](../ui/WORLD_MAP.md).

**Điểm sửa dự kiến** — `scripts/quest_activities.gd`, `scripts/main_story_activity.gd`, `scripts/p7_activity.gd`, `scripts/ui/life_panel.gd`, `scripts/ui/world_map.gd`, `scripts/ui/world_map_canvas.gd`.

## D5 · Khả năng đọc, điều khiển và cài đặt

[Bản tích hợp và ảnh D5](../ui/UI_D5.md). Cỡ chữ áp dụng cho nội dung đọc. Đã kiểm tra phân trang, lưu tùy chọn, chuyển thiết bị, chọn tên và tách chồng. Cần nghiệm thu tay cầm vật lý, các bảng còn lại và phiên chơi xuyên suốt.

- [x] **P1** Thử cỡ chữ Chuẩn/Lớn và tốc độ thoại Chậm/Chuẩn/Nhanh/Hiện ngay. Cho xem trước, lưu cùng cơ chế cài đặt hiện có, dùng mặc định nếu thiếu khóa. Kiểm tra lại sau khởi động. Chữ lớn phải xuống dòng hoặc cuộn được.
- [ ] **P1** Mỗi bảng có lựa chọn ban đầu, điều hướng bốn hướng và cách quay lại. Chỉ lớp trên cùng nhận thao tác. Esc/B trở về đúng mục trước đó, không kích hoạt NPC phía sau. Khi đổi thiết bị, cập nhật gợi ý và giữ lựa chọn. Kiểm tra đặt tên, chia đồ, đặt mốc, mua hàng và xác nhận thoát.
- [ ] **P2** Thử nhóm Âm thanh, Hiển thị, Điều khiển, Hỗ trợ khi số tùy chọn tăng. Đánh giá giảm chuyển động, mật độ mưa và tương phản cao. Đổi phím toàn bộ và chế độ chụp ảnh để sau 1.0.

**Nghiệm thu** — Hoàn thành luồng mở game → đặt tên → nhận việc → sổ → bản đồ → cửa hàng → về nhà → túi → cài đặt → lưu → Tiếp tục bằng từng thiết bị được hỗ trợ. Ghi rõ chỗ buộc phải chuyển thiết bị. Chạy cả hai cỡ chữ, thoại dài và chuyển từ hiện ngay sang câu kế tiếp, không bỏ qua câu ngoài ý muốn.

**Điểm sửa dự kiến** — `scripts/main_menu.gd`, `scripts/ui/game_settings.gd`, `scripts/ui/environment_options.gd`, `scripts/dialogue_manager.gd`, `scripts/intro_film.gd` và theme chung.

## D4 · Giao diện đời sống

[Ảnh trước/sau và kết quả D4](../ui/UI_D4.md). Đã kiểm tra kỹ thuật các mục dưới đây. Chưa đo với người chơi lần đầu.

- [x] **P2** Tách nhãn “Đồ để ở nhà” và “Đồ mang theo” ngay trên từng nhóm ô. Phân biệt ô trống, đang chọn, đang kéo và nơi không thể đặt. Giữ thao tác chuyển, gộp, đổi và tách đồ.
- [x] **P2** Làm mẫu thực đơn Phở Bác Năm trước. Căn thẳng giá, ghi rõ năng lượng, tách món chính và món kèm. Tạp hóa dùng nhãn giá và số dư. Giữ nguồn giá, giảm giá và điều kiện mua hiện hành.
- [x] **P2** Sau khi mẫu đạt, áp dụng chi tiết nhỏ theo ngữ cảnh cho phiếu giao, câu cá và Trung thu. Dùng lại nút, trạng thái chọn và điều hướng chung.

**Nghiệm thu** — Người thử phân biệt đúng kho và đồ mang theo, tìm được giá và hiệu quả món trước khi mua. Kiểm tra túi đầy, thiếu tiền, tiền ứng Bà Sáu, mua thành công và Tiếp tục. Xem `scripts/ui/inventory_slot.gd`, `scripts/ui/inventory_ui.gd`, `scripts/ui/shop_ui.gd`, `scripts/pho_menu.gd`.

## D6 · Menu, mở đầu và kết thúc

[Ảnh và kiểm thử D6](../ui/UI_D6.md). Đã tích hợp mẫu xanh. [D7 đã đo chi phí hiệu ứng](../ui/UI_D7.md#hiệu-năng) trên máy thử.

- [x] **P2** Phác hai mẫu logo với một chi tiết Việt Nam như biển hiệu hoặc hoa giấy. Giữ độ tương phản và thứ tự Chơi mới/Tiếp tục. Thử chuyển động nền nhẹ và tùy chọn giảm chuyển động.
- [x] **P2** Phân biệt tin nhắn mẹ và người chơi bằng vị trí và kiểu khung. Giữ nội dung, lựa chọn, Bỏ qua và Xem lại. Kiểm tra Tiếp tục không phát lại mở đầu.
- [x] **P2** Kiểm tra cảnh kết Trung thu, ảnh nhóm, Lưu bút và chuyển về điều khiển tự do. Tránh thông báo hay HUD che câu thoại, ảnh và lựa chọn.

**Nghiệm thu** — Chơi mới, bỏ qua, xem lại, tiếp tục và xem ảnh bị thiếu đều có lối thoát rõ. Đối chiếu `MainMenu.tscn`, `scripts/main_menu.gd`, `scripts/intro_film.gd`, `scripts/ui/memory_roll.gd`. Chưa tạo tài nguyên mới trong bước lập kế hoạch.

## D7 · Kiểm thử và quyết định phát hành

Cập nhật sau D7 trong [báo cáo RC1](../ui/UI_D8.md). Dùng bản RC1 cho vòng thử người mới tiếp theo.

[Kết quả D7, mã bản Windows và ảnh](../ui/UI_D7.md) · [Phiếu thử người mới](../ui/D7_PLAYTEST.md). Chưa phê duyệt 1.0.

| Phạm vi | Kiểm tra tự động có sẵn trong tests/ | Kiểm tra trực tiếp bổ sung |
|---|---|---|
| HUD, kho, cài đặt | hud_smoke.gd, life_rpg_smoke.gd | Ảnh trước/sau, lời nhắc E/A, focus, chữ lớn |
| Sổ và bản đồ | world_map_smoke.gd, story_walk.gd | Đổi sổ, đặt mốc, quay lại, tìm đường |
| Mua bán | economy_smoke.gd, softlock_smoke.gd, pho_smoke.gd, pho_dining_smoke.gd | Giá, số dư, cảnh báo, chuyển đồ |
| Mở đầu và kết | intro_smoke.gd, memory_roll_smoke.gd, festival_party_smoke.gd | Nhập tên, bỏ qua, ảnh nhóm và trả điều khiển |
| Lưu và trở lại | release_end2end_smoke.gd | Chơi xuyên chương và Tiếp tục trên bản Windows độc lập |

- [x] Dùng hồ sơ tạm theo từng test. Chỉ tính đạt khi có dòng tổng kết 0 lỗi. Tiệc Trung thu đã có dòng kết thúc khi chạy đến hết với --fixed-fps 60 và có lượt kết truyện trên tuyến chính.
- [x] Chụp cửa sổ thực ở 640×360, 1280×720, 1920×1080, 2560×1440, 1920×1200 và 2560×1080. Dùng tests/windows_d7.py cho menu và Cài đặt. Kiểm tra viền đen, vùng bấm sau đổi kích thước, chữ và icon. Tách kết quả giả lập khỏi tay cầm vật lý.
- [x] Đo lại 300 khung hình ở cùng cảnh và máy, ghi FPS, p95 và số lệnh vẽ. Đã chạy 33 vòng qua chợ, mưa và lễ hội. p95 tăng trên 10%, đã đối chứng VSync. Vẫn cần xác nhận hiệu năng bản độc lập trên màn hình đích trước khi duyệt.
- [ ] Mời 5 người mới chơi 15 phút không hướng dẫn. Quan sát trước khi hỏi. Ghi việc đầu tiên, lần bấm nhầm E, số lần mở sai sổ, thời gian tìm đích, chỗ phải trợ giúp và câu người chơi dùng để mô tả mục tiêu. Sau đó giao bài thử A/B, mua đồ và lưu thoát. Kết hợp [quy trình đo theo chương](MYHOMETOWN_120_MIN_PLAN.md#7-cách-đo-thời-lượng).
- [ ] Mục tiêu vòng đầu có ít nhất 4/5 người tự tìm và đọc bảng chào trong 5 phút đầu điều khiển nhân vật, 4/5 tự tìm mục tiêu kế tiếp và 5/5 thoát bảng không cần trợ giúp. Nếu chưa đạt, sửa rồi thử với người mới. Báo cáo số đếm, không suy rộng từ nhóm nhỏ.

### D10 · Thử nghiệm kín và quyết định phát hành

- [x] Tách hồ sơ Windows thử nghiệm và kiểm tra cả Chơi mới lẫn Tiếp tục từ cuối truyện.
- [x] Đóng gói riêng bản chơi và [sổ quan sát](../ui/closed_beta.html) kèm mẫu A/B. Kiểm thử giới hạn 300 giây, dữ liệu thiếu và nhầm phiên bản.
- [ ] Ghi năm lượt đầu bằng cùng một bản thử, đối chiếu ba ngưỡng trên, kiểm tra mua hàng và Tiếp tục. Đo riêng thời lượng theo chương.
- [ ] Nghiệm thu tay cầm thật, điều hướng và khả năng đọc trên thiết bị đích. Đối chiếu các P1 còn mở trước khi duyệt 1.0.

**Mẫu ghi nhận** — Mã bản dựng | Thiết bị | Độ phân giải | Cỡ chữ | Tình huống | Kỳ vọng | Quan sát | Thời gian | Số lần nhầm | Mức lỗi | Ảnh/log | Người sửa | Kết quả kiểm tra lại.

**Điều kiện duyệt UI/UX** — Không còn lỗi chặn tiến trình, mất dữ liệu, thao tác sai mục tiêu, mất điều hướng hoặc chữ thiết yếu bị cắt. Hoàn thành P1, đạt vòng thử người mới, có bằng chứng kiểm tra thiết bị và bản Windows. Ghi rõ P2 còn lại và bản dự kiến xử lý. Kết quả này là một phần của nghiệm thu sản phẩm.
