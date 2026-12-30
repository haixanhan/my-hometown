# Lưu bút khu phố
**Một Góc Phố Nhỏ · Phương án 03 · 28/12/2026 · Đã tích hợp trong Godot 4.7.2**

[Ảnh Godot](../screenshots/memory_roll/start.png) · [Gặp Cô Lan](../screenshots/memory_roll/scroll.png) · [Đoạn kết](../screenshots/memory_roll/end.png) · [Bản HTML minh họa](ALBUM_KY_UC_DEMO.html) · [Kết quả kiểm thử](#8-kết-quả-kiểm-thử)

> Ngày mới tới, mình chưa biết tên ai. Bây giờ đứng chen mãi mới lọt vào khung hình.

## 1. Trải nghiệm cần đạt

Trong lúc làm nhiệm vụ, game tự lưu lại một số khoảnh khắc. Khi muốn nhớ lại, người chơi mở **K / RB → Sổ tay khu phố → Lưu bút khu phố**. Ảnh và lời ghi chạy liền một dải từ dưới lên trên như credit cuối phim. Mỗi lần mở đều bắt đầu từ đầu. Xem được giữa truyện, sau khi Tiếp tục và sau khi hết truyện.

Người chơi chỉ cần xem. Không mục tiêu sưu tầm, ô khóa, đếm phần trăm, ghép ảnh, lật mặt sau, chấm sao, chọn bìa, làm bưu thiếp hay phần thưởng. Không có thông báo nhận ảnh, âm chụp, chớp sáng hoặc màn hình tự bật giữa nhiệm vụ. Không thêm cảnh vào cuối game.

**Cốt truyện giữ nguyên.** Lưu bút quan sát các mốc đã được game xác nhận. Không sửa lời thoại, thêm tình tiết, yêu cầu quay lại, đổi lựa chọn, điều kiện khai hội, phần thưởng hay kết thúc. Xem ảnh không chạy lại nhiệm vụ, không phát lại hoạt cảnh và không kích hoạt lưu game.

### Cách xem mẫu

Mở tệp HTML trong trình duyệt từ thư mục dự án. Mẫu có 12 ảnh. Ngoài 9 mốc có sẵn, mỗi lần tải trang mô phỏng một lượt chơi và chọn ngẫu nhiên 3 trong 5 cuộc gặp đời thường. Dùng ↑ / ↓ để xem nhanh. Chọn Xem lại hoặc đóng rồi mở lại để giữ ba ảnh đã chọn. Nhấn F5 trong trình duyệt để thử lượt khác, kết quả có thể trùng do ngẫu nhiên. Không đọc bản lưu. Những câu ngôi thứ nhất là chú thích riêng cho ảnh. Hình mở đầu tham chiếu [khung cảnh khu phố](../../assets/ui/menu_neighborhood.png), phần cuối tham chiếu [ảnh nhóm](../screenshots/mid_autumn/f5_group_photo.png).

## 2. Nhịp cuộn và trình bày

| Nhịp | Hình ảnh và hành vi |
|---|---|
| Vừa mở | Nền xanh đêm phủ màn hình 640×360. Tên game, dòng “Lưu bút khu phố” và tấm ảnh đầu đã hiện. Giữ khoảng 1,6 giây rồi tự chạy. |
| Đang xem | Ảnh viền giấy ngà, hai góc băng dính, hơi nghiêng. Ảnh và lời ở cùng một hàng, đổi bên qua mỗi hàng. Cả hàng cùng trôi lên. Không chia trang, không chuyển cảnh giữa các ảnh. |
| Đọc lời ghi | Địa điểm nhỏ màu vàng, tựa ngắn và một đến hai câu ngôi thứ nhất. Dùng chữ hỗ trợ dấu tiếng Việt, cỡ nội dung khoảng 15–16 px. Không để quá bốn dòng. |
| Tạm dừng | Giữ nguyên khung hiện tại, có thể xem ảnh liền trước hoặc sau. Tiếp tục đi từ vị trí đang xem. |
| Đến cuối | Dừng hẳn với tấm cuối còn nguyên trong khung và một dòng lưu bút. Không tự đóng hoặc tự lặp. Chọn Xem lại để chạy từ đầu. |
| Chưa có ảnh | Giấy trống cùng câu “Những tấm ảnh đầu tiên sẽ nằm ở đây.” Không chạy một dải trống. |
| Đóng | Quay về đúng nút trong Sổ tay. Thoát Sổ tay mới trả điều khiển cho nhân vật. Không lưu vị trí cuộn. |

**Nhịp đề xuất** khoảng 26 px mỗi giây, giữa hai ảnh cách nhau 205 px theo trục dọc. Người chơi có gần 8 giây cho mỗi đoạn. Mẫu 12 ảnh dài khoảng 93 giây. Có một ảnh thì đặt ảnh giữa màn hình, bỏ đoạn cuộn trống. Hình khoảng 275×138 px, chữ rộng khoảng 215 px, đáy dành riêng cho điều khiển. Chạy theo thời gian thực, không phụ thuộc FPS. Giữ ảnh và chữ cùng vị trí tương đối khi thay đổi kích thước cửa sổ.

| Thao tác | Mẫu HTML | Godot |
|---|---|---|
| Tạm dừng / tiếp tục | Space hoặc nút | Space hoặc A |
| Xem lại từng ảnh | ↑ / ↓, con lăn hoặc nút | ↑ / ↓, D-pad, con lăn. Tự dừng khi tua. |
| Từ đầu | Home hoặc nút | Home / X hoặc nút Từ đầu |
| Đóng | Esc hoặc nút | Esc / B về Sổ tay |

Giữ âm thanh nền hiện có. Không tự thay nhạc. Nếu chuyển cửa sổ, tránh cộng dồn thời gian khiến cuộn nhảy qua ảnh. Tại 1× cần kiểm tra chữ có dấu, ảnh đầu và ảnh cuối không bị thanh nút che.

## 3. Khoảnh khắc đề xuất

**Dải ảnh theo thứ tự thực tế của lượt chơi.** Các dòng dưới đây là danh mục để dựng và kiểm thử, không hiển thị thành danh sách việc trong game. Mỗi khoảnh khắc chỉ giữ một tấm. Người không câu cá, không góp cá hoặc không xem rước đèn sẽ không thấy nội dung đó.

| Khoảnh khắc | Khi được ghi nhận | Khung hình và lời ghi mẫu |
|---|---|---|
| Ngày mình đến | Đọc xong bảng chào, `read_welcome` | Nhân vật ở đầu ngõ. “Hồi mới tới, mình chỉ nhớ đường về nhà nhờ mùi bánh mì của Cô Lan.” |
| Viên phấn cụt | Đã gặp Tuấn, `meet_tuan` | Hai người đứng ở sân chung. “Lúc làm quen, Tuấn cầm một viên phấn cụt.” |
| Tìm mèo cho bác | Nhiệm vụ `find_lost_cat` hoàn thành | Bác Tư bên cổng Công viên. “Bác đứng ngóng ở cổng. Còn mình thì chạy hết một vòng công viên.” |
| Chuyện xửng xôi | Đã nghe cả `recipe_mai` và `recipe_hanh` | Sạp của người vừa kể chuyện. “Cô Hạnh nhớ phần đậu xanh. Cô Mai nhớ phải ngâm nếp từ đêm hôm trước.” |
| Phao chìm rồi! | Thành công lần đầu với cần câu của Chú Bảy | Cảnh thả câu ở đúng địa điểm. “Lần đầu phao chìm, suýt nữa mình quên kéo.” Không bịa tên cá hoặc ghi Bờ sông nếu câu ở mương. |
| Tấm ảnh cũ | Nhận ảnh, `take_photo` | Chị Lụa ở Xóm Vườn. Chỉ nhắc mái ngói và hai vạch phấn, không lộ đáp án. |
| Lá thư chưa gửi | Đọc thư, `read_letter` | Quầy gửi hàng Bến xe. “Người viết chỉ xin giữ một chiếc bàn nhỏ ở sân chung.” |
| Chiếc bàn dưới bóng cây | Bày bàn xong, `restore_yard` | Góc bàn vừa bày. “Hai chiếc ghế vừa khít. Giữa sân vẫn còn chỗ cho tụi nhỏ chạy qua.” |
| Mâm cỗ đêm Rằm | Cảnh ăn cỗ đã diễn ra và hội đã hoàn tất | Nếu đã góp cá thì giữ lời ghi về món cá. Nếu chưa góp, dùng “Bữa cơm đông nhất từ ngày mình tới xóm.” |
| Rước đèn | Chỉ khi có cảnh rước đèn và hội đã hoàn tất | Trẻ em giơ đèn. Dựa trên chương trình đã chốt của lượt đó. |
| Đủ mặt cả xóm | Cảnh chụp ảnh nhóm đã xong, `party_done` | Giữ ảnh nhóm, không chụp thanh phụ đề. Lời ghi ở đầu tài liệu. |

**Dòng cuối phụ thuộc tiến độ.** Trước `closing`, dùng “Còn nhiều chuyện để nhớ…” Sau `closing` mới dùng “Mai ghé nữa nhé.” của Tuấn từ lời thoại có sẵn. Không có lời nhắn ẩn. Nếu người chơi đi câu sau khi kết truyện, ảnh câu cá nằm ở vị trí vừa ghi, không bị ép lên trước ảnh hội.

### Ba khoảnh khắc ngẫu nhiên cùng hàng xóm

Trong mỗi lượt chơi, lưu bút dành **tối đa 3 tấm cho những lần tương tác ngoài nhiệm vụ**. Ảnh trông như mọi tấm khác, đặt đúng lúc chuyện xảy ra giữa các ảnh nhiệm vụ. Không nhãn đặc biệt, không bộ đếm, không cần ghé ai để lấp chỗ trống. Điều bất ngờ là đến khi xem lại, người chơi mới biết sổ còn giữ những phút rất bình thường.

| Tương tác trong mẫu | Điều kiện ghi nhận trong game | Lời ghi minh họa |
|---|---|---|
| Ghé chơi một lát | Kết thúc lần trò chuyện lại với Cô Lan sau khi đã giao bánh và nhận thưởng. | “Cô Lan dặn rảnh thì ghé chơi. Bữa nay mình ghé thật, hai tay chẳng cầm ổ bánh nào.” |
| Một chiếc bánh bao | Mua bánh bao thành công tại quầy Cô Hoa trong một giao dịch tự do. | “Đang đi ngang thì bụng réo. Mình tạt vào tiệm Cô Hoa mua cái bánh bao.” |
| Ly trà giữa buổi chợ | Cô Mai nhận trà đá từ người chơi qua sổ Sinh hoạt. | “Mình đem ly trà đá sang cho Cô Mai.” Chỉ ghi chi tiết con mèo khi có trong ảnh như ở bản mẫu. |
| Tiền cá trong túi | Bán cá thành công cho Chú Bảy, không tính khoe cá hay góp cá cho hội. | “Lúc về, cái giỏ nhẹ đi một chút, túi quần nặng thêm một chút.” |
| Lại gặp Bác Tư | Kết thúc lần ghé thăm bác sau ngày tìm mèo, ở cuộc trò chuyện riêng sau khi nhận thưởng. | “Nghe bác bảo con mèo về nhà an toàn rồi, mình mới yên tâm.” |

**Cách chọn cho game**

1. Chỉ tạo ứng viên sau cuộc nói chuyện xã giao đã kết thúc, tặng quà thành công hoặc giao dịch tự do đã hoàn tất. Có thể dùng chung câu ghi tặng trà cho các hàng xóm hợp lệ khác, lấy đúng tên và địa điểm. Không tính đi ngang, mở rồi hủy cửa hàng, từ chối giao dịch, nhấn E lặp, thoại giao việc, chỉ dẫn, trả nhiệm vụ hay trao vật phẩm bắt buộc. Xét từng tương tác, người chơi vẫn có thể đang theo một nhiệm vụ khác.
2. Mỗi lần tương tác chỉ tạo một ứng viên, có mã NPC ổn định, loại hành động, thứ tự phát sinh và ảnh chụp đúng hai nhân vật. Lọc trùng cùng NPC và cùng hành động trong một ngày. Ưu tiên ba người khác nhau, cho phép một người xuất hiện lại với hành động khác nếu chưa đủ người. Nếu chỉ có một hoặc hai tương tác hợp lệ, chỉ hiện đúng số đó. Không dựng ảnh giả cho bản lưu cũ.
3. Khi có nhiều hơn ba ứng viên, dùng bộ sinh ngẫu nhiên riêng của lưu bút để chọn trong số ảnh chưa chốt. Gán một số ngẫu nhiên cho mỗi ứng viên mới. Giữ ảnh có số cao nhất của từng người trước, xét số từ cao xuống, rồi bù bằng các hành động khác nếu còn chỗ. Chỉ giữ tối đa ba ảnh kể cả ảnh đã chốt. Lựa chọn này không tiêu thụ số ngẫu nhiên của thời tiết, câu cá hoặc NPC.
4. Chốt các ảnh đã chọn khi đưa chúng vào dải xem lần đầu. Ảnh đã chốt không bị thay, các tương tác về sau chỉ bổ sung chỗ còn lại. Lưu thứ tự, mã ảnh, mức ưu tiên và trạng thái chốt trong lần lưu bình thường tiếp theo. Tiếp tục, xem lại và tua không bốc thăm lại. Khi đủ ba tấm đã chốt, ngừng lấy mẫu đời thường. Chơi mới tạo lượt chọn mới.
5. Trước khi đưa lên màn hình, sắp xếp theo thứ tự phát sinh cùng ảnh nhiệm vụ. Không ép mỗi chương phải có một tấm. Không dùng kết quả chọn ảnh để thay đổi điểm thân thiết, ví, vật phẩm, danh tiếng, tiến độ hay lời thoại.

## 4. Chụp ảnh khi làm nhiệm vụ

1. **Theo dõi mốc một chiều.** Quan sát thay đổi từ [QuestManager](../../scripts/quest_manager.gd), [truyện chính](../../scripts/main_story_state.gd), [câu cá](../../scripts/fishing_state.gd) và [lễ hội](../../scripts/festival_state.gd). Đọc mốc sau khi thao tác được xác nhận, không gọi hàm chuyển bước. Chỉ chụp các mốc trong danh mục.
2. **Lấy hình của chính lượt chơi.** Một SubViewport chỉ kết xuất thế giới 2D trong một khung hình, dùng cùng phép chiếu camera và không có lớp giao diện. Với các điểm truyện, lấy ảnh tạm khi mở bảng tương tác để giữ cả những nhân vật sắp rời đi. Xác nhận mốc mới ghi ảnh. Nếu hai thao tác xảy ra cùng khung hình, bộ ghi gắn kết quả vào lần chụp đang chờ.
3. **Xử lý cảnh đặc biệt.** Với cảnh câu cá hoặc lễ hội, lấy mẫu khung phù hợp lúc đang diễn ra, giữ tạm trong bộ nhớ. Chỉ giữ ảnh khi bắt được cá hoặc sau khi `party_done` được xác nhận. Cắt ngoài phụ đề trên và dưới. Thoát dở thì bỏ mẫu. Xem lại phim không ghi thêm, không ghi đè. Nếu thiếu khung sạch, bỏ qua khung đó và dùng minh họa theo mốc.
4. **Lưu ảnh tách khỏi truyện.** Ghi PNG cục bộ ở luồng nền vào `user://memory_book/`. Giữ thứ tự và mã ảnh trong [trường tùy chọn của save v3](../technical/SAVE_MIGRATION.md#ảnh-lưu-bút). Ghi ảnh lỗi không chặn nhiệm vụ hoặc Tiếp tục.
5. **Chống lẫn lượt.** Khi đọc, chỉ hiện ảnh có ID hợp lệ, mốc tương ứng đã đạt trong bản lưu đang dùng và thuộc đúng lượt. Xử lý cả khi tải bản dự phòng cũ hơn. Chơi mới bắt đầu sổ trống. Không lấy ảnh của trò chơi trước để lấp chỗ thiếu. Không dùng đường dẫn tùy ý trong dữ liệu lưu.
6. **Ảnh cũ hoặc bị thiếu.** Không thể phục hồi chính xác một khung hình chưa từng được chụp. Với save cũ, chỉ minh họa mốc đã xác nhận bằng hình dàn sẵn, ghi “Minh họa” nhỏ và xếp theo tuyến truyện nếu thiếu thứ tự. Bỏ qua khi không có ảnh phù hợp. Không dựng ngày giờ, nhánh, địa điểm hoặc thành tích chưa rõ.

**Ngân sách thử nghiệm.** Tối đa 14 ảnh gồm 11 mốc hành trình và 3 ảnh tương tác đời thường. Thu nhỏ khung đã cắt về khoảng 320×160. Chỉ nạp các hàng gần màn hình. Đo giật khung khi đọc viewport và mã hóa PNG trên bản có cửa sổ, đưa phần ghi tệp ra khỏi đường xử lý nhiệm vụ. Ưu tiên bỏ ảnh lỗi nếu ghi đĩa thất bại. Không phát sinh yêu cầu mạng.

## 5. Tích hợp trong game

| Phạm vi | Chức năng |
|---|---|
| [QuestActivities](../../scripts/quest_activities.gd) và [LifePanel](../../scripts/ui/life_panel.gd) | Thêm một nút trong Sổ tay và chuyển sang lớp xem toàn màn hình. Dùng khóa nhập, tạm dừng đồng hồ hiện có. Giữ nguyên các tài liệu cốt truyện. Xử lý Esc/B ở lớp xem trước nhánh đóng sổ chung. |
| `scripts/ui/memory_roll.gd` mới | Trình bày ảnh và chữ, tự cuộn, tạm dừng, tua, đóng. Không cấp thưởng hay sửa trạng thái game. |
| [Bộ ghi](../../scripts/memory_recorder.gd), [chỉ mục](../../scripts/memory_book.gd) và [danh mục](../../data/album/memories.json) | Điều kiện đọc, thứ tự, lấy mẫu khung, kiểm tra trùng và lời ghi. Tạo lại hình minh họa bằng `godot --headless --path . --script tools/build_memory_illustrations.gd`. |
| [Gameplay](../../scripts/neighborhood_gameplay.gd), [hoạt cảnh](../../scripts/festival_cinematic.gd), [câu cá](../../scripts/fishing.gd) | Nối bộ quan sát sau khôi phục. Nếu thiếu tín hiệu thì thêm thông báo khung hình ở phần trình bày, không sửa luồng quyết định của truyện. |
| [Cô Lan](../../scripts/npc_co_lan.gd), [Bác Tư](../../scripts/npc_bac_tu.gd), [hội thoại](../../scripts/dialogue_manager.gd), [tặng quà](../../scripts/life_rpg.gd), [mua hàng](../../scripts/ui/shop_ui.gd), [bán cá](../../scripts/fishing.gd) | Nhận đúng NPC và loại tương tác trước khi đóng UI. Xác nhận nhánh trò chuyện tự do hoặc kết quả giao dịch thành công. Không suy ra từ tín hiệu đóng hội thoại chung. |
| [LifeState](../../scripts/life_state.gd) và ảnh cục bộ | Lưu chỉ mục tùy chọn cùng dữ liệu đời sống. |
| [Kiểm thử lưu bút](../../tests/memory_roll_smoke.gd) | Kiểm tra thứ tự, thao tác, lưu và xuất ảnh kiểm tra khi có cửa sổ. |

Giữ nguyên dữ liệu nhiệm vụ, hội thoại, cảnh kết, các mục tiêu trong J, ảnh và thư hiện có trong K. Không thay cấu trúc thế giới hoặc thay thế trình quản lý lưu.

## 6. Dự trù ban đầu

| Mốc | Dự trù | Điều kiện hoàn tất |
|---|---:|---|
| 1 · Mẫu trong Godot | 1,5–2,5 ngày công | Từ K/RB xem ba ảnh đầu. Chụp được lúc chơi, không dính HUD, tạm dừng và đóng đúng lớp. Đo chi phí chụp, kiểm tra Tiếp tục. Duyệt chất lượng ảnh và nhịp cuộn trước khi mở rộng. |
| 2 · Trọn hành trình | 2,5–4 ngày công | Đủ các mốc đề xuất cùng ảnh dự phòng, câu cá, ba mức hội và chọn 3 ảnh đời thường. Chơi mới và phục hồi bản lưu không lẫn ảnh. |
| 3 · Kiểm thử | 1–2 ngày công | Kiểm tra bản xuất cửa sổ, ba tỷ lệ, các nhánh, lỗi ảnh và so sánh tiến độ. Chỉnh một vòng lời ghi, tốc độ. |
| **Tổng dự kiến** | **5–8,5 ngày công** | Chưa tính thời gian chờ duyệt hoặc thay đổi lớn nếu cách lấy khung sạch không đạt. |

## 7. Điều kiện nghiệm thu

- **Độc lập với truyện.** Chạy cùng kịch bản khi bật và tắt bộ ghi, cùng lựa chọn và các mốc thời gian thử. So sánh nhiệm vụ, tiến độ truyện, lựa chọn, khách mời, chương trình, điều ước, tiền, đồ và phần thưởng. Kết quả phải trùng. Mở và đóng sổ nhiều lần cũng không làm tiến độ thay đổi.
- **Đúng hành trình.** Kiểm tra chưa có ảnh, một ảnh, bỏ qua câu cá, câu trước và sau hội, góp cá và không góp, các mức danh tiếng 19/20/49/50, thoát giữa hội, xem lại hội và Tiếp tục. Không có ảnh tương lai, tấm trùng hoặc lời kết xuất hiện sớm.
- **Ảnh cùng NPC.** Thử 0, 1, 2, 3 và hơn 3 tương tác hợp lệ trước lần xem đầu, sau đó thử mở sổ sớm rồi chơi tiếp. Kiểm tra đúng 3 tấm khi đủ, ưu tiên khác người, đúng trình tự, không lặp khi mua nhiều lần trong một lượt. Kiểm tra thao tác bị hủy và mua nước mắm cho Bà Sáu không tạo ứng viên. Chạy nhiều hạt giống thử để xác nhận có các bộ ảnh khác nhau. Tua, xem lại và Tiếp tục giữ nguyên ảnh đã xem. Chơi mới không lẫn ảnh cũ.
- **Sự cố.** Thử save cũ, ảnh thiếu, PNG lỗi, thư mục không ghi được, khôi phục bản dự phòng, Chơi mới. Game vẫn lưu, tải và hoàn thành truyện được. Dùng hồ sơ thử riêng.
- **Trình chiếu.** Ở 640×360, 1280×720 và 1920×1080, đọc hết lời ghi bằng mắt, không lọt HUD, không cắt dấu tiếng Việt. Lên xuống bằng tay cầm, thoát bằng B và chuyển cửa sổ không làm ảnh nhảy. Kiểm tra tấm cuối nằm trọn khung khi dừng.

## 8. Kết quả kiểm thử

Godot 4.7.2 đã biên dịch 133 script, không có script lỗi. Chạy `memory_roll_smoke` headless và có cửa sổ. Lượt đầy đủ ở 1280×720 và 1920×1080 kiểm tra 13 ảnh trên tuyến bỏ qua câu cá, bao gồm ba lần gặp NPC ngoài nhiệm vụ. Đã kiểm tra thao tác tay cầm bằng sự kiện mô phỏng, Tiếp tục, ảnh lỗi và bản lưu chưa có chỉ mục. Ảnh trong tài liệu lấy từ viewport 640×360. Nhánh câu cá và góp cá được kiểm tra riêng trong `fishing_smoke`.

Các bộ `main_story_smoke`, `festival_party_smoke`, `fishing_smoke`, `life_rpg_smoke`, `quest_slice_smoke`, `exploration_smoke` và `save_v3_smoke` đã đạt. Chưa đo chi phí chụp ảnh trên bản phát hành hoặc kiểm tra tay cầm vật lý.

Để đối chứng, dùng hồ sơ trống mới, thêm `--headless` và đặt `-- --compare` cuối lệnh. Bài thử chạy cùng một tuyến từ Chơi mới đến hết truyện hai lần, khởi tạo cùng chuỗi số ngẫu nhiên cho lịch sự kiện. Lượt hai ngắt các tín hiệu của bộ ghi. Kết quả ngày 28/12 trùng toàn bộ trường nhiệm vụ, lựa chọn, ví tiền, hành trang và danh tiếng. Thử nghiệm này kiểm tra logic, không đo hiệu năng kết xuất ảnh.

Chạy từ thư mục dự án với Godot 4.7.2 trong PowerShell. Mỗi lần chạy cần một hồ sơ trống riêng.

```powershell
$d = Join-Path ([IO.Path]::GetTempPath()) ('story-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $d | Out-Null
$env:APPDATA = $d
$env:MYHOMETOWN_STORY_TEST_ROOT = $d
godot --path . --fixed-fps 60 --resolution 1280x720 --script tests/memory_roll_smoke.gd
```

Thêm `--headless` để chạy logic không chụp ảnh. Kết quả mong đợi là `Memory roll smoke failures: 0`. Để thử bằng tay, F5 → đọc bảng chào → K → Lưu bút khu phố. Sau khi gặp Tuấn, mở lại để thấy hai ảnh tự cuộn. Không cần chỉnh scene.
