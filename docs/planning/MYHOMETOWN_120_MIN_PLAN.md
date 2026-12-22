# Một Góc Phố Nhỏ · Kế hoạch cho lượt chơi khoảng hai tiếng

## EXECUTION STATE

- Current Phase · 11 · Nghiệm thu hậu tiệc và thời lượng
- Last Completed · 10 · Cảnh Đêm Rằm đã tích hợp
- Status · Chờ chơi thử
- Last Update · 2026-12-22
- Next Task · Đo Chơi mới và Tiếp tục theo mục 7, ghi cả thời gian việc phụ.
- Blockers · 0 lượt chơi lần đầu. Không dùng thời gian smoke để nghiệm thu.
- Last Test · Godot 4.7.2, xem [kết quả hồi quy](../MASTER_STATUS.md#testing-status).
- Updated Files: [Kết quả triển khai](#8-kết-quả-triển-khai) · [Nhiệm vụ Đêm Rằm](../../data/quests/festival.json) · [scripts/festival_state.gd] · [scripts/main_story_activity.gd]

### Execution Rules

- Read only current phase and relevant dependencies.
- Reuse existing architecture.
- Update this section after each phase.
- Keep reports concise.

**Chưa hoàn thành toàn bộ kế hoạch.** Bốn chương và 12 nhiệm vụ chính đã chơi được tới cảnh kết. Đêm Rằm đã tích hợp tới hậu tiệc. Còn nghiệm thu Phase 11. Chưa có đủ dữ liệu người chơi lần đầu để nghiệm thu thời lượng.

## 1. Hiện trạng đã đối chiếu

| Hạng mục | Đã có trong dự án | Việc cần làm cho bản hai tiếng |
|---|---|---|
| Nhiệm vụ | 3 nhiệm vụ gốc và 15 nhiệm vụ Q01–Q15. Danh mục có hội thoại, giao nhận, mục tiêu song song, minigame dạng lựa chọn, cờ thế giới và sự kiện theo lịch. | Tạo một mạch truyện bốn chương có điểm kết. Dùng lại nhiệm vụ gốc và cho nhiệm vụ phụ mở theo ngữ cảnh. |
| Thế giới | 9 khu, 13 điểm nối và 15 chunk. Các địa điểm như sân Hoa Sen, đài phun Hoa Sứ, Quảng trường Bưu điện và cầu gỗ đã có hình ảnh, lối đi và dấu nhận diện. Sổ khám phá có 13 điểm. | Đưa cốt truyện qua các địa điểm có chức năng rõ ràng. Dùng những đoạn đi bộ có điểm dừng và lý do để rẽ. |
| Sinh hoạt | Hai công việc tự do, quà tặng, năng lượng, nghỉ ở nhà, trang trí và Chợ phiên ngày 2. Sự kiện Trung thu ngày 3 đã được gỡ; Q15 vẫn có lịch riêng vào ngày 6. | Kết nối hoạt động hiện có với tuyến truyện. Đêm Rằm bắt đầu theo tiến độ cốt truyện, không theo lịch tuần. |
| Chỉ dẫn | Nhật ký **J**, sổ tay **K**, sổ sinh hoạt **L**, bản đồ **M** và một nhiệm vụ được theo dõi. | Người chơi biết việc chính kế tiếp, địa điểm cần đến và cách tiếp tục sau khi tải. |
| Tiến độ và save | Save v3 giữ nhiệm vụ, lựa chọn, vị trí, quan hệ, thời tiết và vật thể. `quests.main_story` schema v5 và `quests.festival` schema v2 đã có migration. | Hoàn thiện các cờ Chương 3–4, cảnh tiệc và hậu tiệc; tiếp tục công nhận save cũ và thưởng đúng một lần. |

Tên truyện **Một Góc Phố Nhỏ**, cấu trúc bốn chương, Tuấn và ngày hội là đề xuất đã có trong Quest System Master Plan đính kèm trước đây. Lộ trình này gom các nhịp MQ01–MQ25 thành những nhiệm vụ có thể sản xuất và chơi trọn trong khoảng hai tiếng. Lịch sử hồi quy xác nhận luồng Q01–Q15 hoạt động. Workspace chưa có số đo một lượt chơi tự nhiên, từ **Chơi mới** đến cảnh kết.

## 2. Mục tiêu thời lượng

Hai tiếng là **thời gian người chơi lần đầu từ Chơi mới đến cảnh kết**, gồm đọc hội thoại theo nhịp tự nhiên, đi bộ, tương tác và một vài hoạt động phụ họ tự chọn. Thời gian rời máy và chờ kỹ thuật được ghi riêng. Sổ tay hoàn chỉnh, các nhánh phụ theo lịch và chơi tự do sau cảnh kết có ngân sách riêng.

| Chương | Tuyến chính, đã gồm di chuyển và hội thoại | Nội dung phụ thường ghé | Mục tiêu cộng dồn |
|---|---:|---:|---:|
| 1 · Người mới đến | 21 phút | 5 phút | 26 phút |
| 2 · Nhịp sống thị trấn | 24 phút | 5 phút | 55 phút |
| 3 · Những bí mật của thị trấn | 25 phút | 5 phút | 85 phút |
| 4 · Lễ hội thị trấn | 30 phút | 5 phút | 120 phút |
| **Tổng** | **100 phút** | **20 phút** | **120 phút** |

Chương 4 đã bỏ lựa chọn hai chủ đề. Một tiệc Trung thu duy nhất thay sự kiện "Đêm Trung thu ngày 3"; `story_10–12` dẫn vào điều kiện khai hội và cảnh Đêm Rằm.

- Dải mục tiêu khi đo là **95–105 phút** cho tuyến chính và **110–130 phút** cho lượt chơi lần đầu có ghé việc phụ. Các con số chỉ là ngân sách thiết kế cho tới khi chơi thử trên bản triển khai.

- Ngân sách Đêm Rằm dự kiến thêm 28–36 phút bắt buộc và 15–21 phút việc phụ. Cần cắt 10–15 phút giao nhận lặp để tuyến chính sau mở rộng còn khoảng 115–125 phút.
- Trong 5 phút đầu, người chơi nên biết cách tương tác, thấy việc đang theo dõi và thực hiện được một mục tiêu có kết quả. Sau mỗi chương, ít nhất một địa điểm hoặc một lời thoại cho thấy việc họ vừa làm đã có tác dụng.
- Ưu tiên cắt giao nhận lặp và đường quay lại nếu vượt ngân sách. Nếu lượt chơi quá ngắn, tăng chiều sâu của một lựa chọn, tài liệu tìm được hoặc cuộc gặp có ý nghĩa.

## 3. Cốt truyện và phạm vi nhiệm vụ

**Tiền đề.** Người chơi mới chuyển đến. Một tấm ảnh và lá thư cũ dẫn tới câu chuyện về sân chung từng là nơi xóm gặp nhau. Từ các mối quen ở khu phố và chợ, người chơi giúp dựng lại một buổi hội. Tuấn đồng hành ở các đoạn khám phá, đưa gợi ý khi được hỏi và có một hoạt động thân thiện tùy chọn.

**Phạm vi đề xuất** · 12 nhiệm vụ cốt truyện mới, dùng lại 3 nhiệm vụ gốc và giữ 15 nhiệm vụ Q01–Q15. Mã `story_01`–`story_12` dùng để tham chiếu trong bản thiết kế. Mỗi chương có điểm vào, việc cần làm và điều kiện chuyển chương.

| Chương và tuyến đi | Nhiệm vụ mới | Cách dùng nội dung có sẵn và kết chương |
|---|---|---|
| **1 · Người mới đến** · Nhà → Khu phố → Công viên | **story_01 · Xin chào hàng xóm.** Ghé hai người ở gần để làm quen và học cách theo dõi mục tiêu. **story_02 · Người bạn mới.** Gặp Tuấn ở sân chung, cùng đọc dấu đường về Công viên. **story_03 · Hẹn ở sân chung.** Quay lại sân, nghe về buổi hội cũ và nhận lời mời ra chợ. | **Giao bánh mì** dạy giao và trả việc. **Tìm mèo lạc** dạy đuổi, bắt và đưa mèo về. Q07 và Q08 mở thêm góc khám phá. Kết chương có lời mời của tiểu thương và mục tiêu ra chợ. |
| **2 · Nhịp sống thị trấn** · Tiệm Cô Hoa → Chợ → Bàn thông tin | **story_04 · Buổi sáng ở chợ.** Chọn hai việc ngắn để giúp các sạp, như đối chiếu quầy còn thiếu bảng hoặc phân một khay hàng. **story_05 · Hương vị ngày xưa.** So lời kể của hai người để xác định một công thức và người từng mang món đó tới hội. **story_06 · Quầy thử ngày hội.** Bày một quầy nhỏ tại chợ, chọn cách giới thiệu món và nhận tấm ảnh cũ. | **Mua nước mắm** dạy đi chợ, tiền ứng và trả hàng. Q01, Q03–Q05, Q10 và Q13 là việc có thể ghé gần tuyến. Quầy thử là một bước truyện ngắn. Q15 vẫn là phiên cuối tuần theo lịch riêng. |
| **3 · Những bí mật của thị trấn** · Trường học → Ngoại ô hoặc Bờ sông → Trung tâm | **story_07 · Tấm ảnh cũ.** Đọc ba dấu trong ảnh, kiểm tra hai địa điểm có thể đúng rồi xác nhận mốc. **story_08 · Lá thư chưa gửi.** Chọn hỏi ở Xóm Vườn hoặc qua cầu gỗ để tìm người nhận; cả hai đường cho cùng quyền tiếp tục. **story_09 · Ký ức khu phố.** Mang câu chuyện về, cùng Tuấn và cư dân dọn một góc sân cũ để chuẩn bị hội. | Tận dụng điểm quan sát và tuyến nối đã có. Q14 mở nhánh đường hẻm thuận tiện. Người chơi có thể tới Trung tâm bằng vỉa hè hiện có. Cánh đồng và Bến xe là hai điểm ghé cho người muốn đọc thêm ghi chép. Sân có bảng hoặc bàn ghế mới sau khi hoàn thành. |
| **4 · Lễ hội thị trấn** · Sân chung → Hai trạm chuẩn bị → Sân hội | **story_10 · Những bàn tay góp sức.** Mời cư dân và phân công quầy. **story_11 · Trước giờ khai hội.** Hoàn thành hai trong ba trạm Bếp, Trang trí, Ô ăn quan; trạm còn lại do NPC đảm nhiệm. **story_12 · Một góc phố nhỏ.** `fest_14` kiểm tra đủ trụ cột rồi chạy cảnh Đêm Rằm. | Tiệc luôn có đủ ba góc, múa lân và pháo hoa. Lựa chọn và điểm rực rỡ chỉ đổi chi tiết. Sau cảnh kết mở lại điều khiển và sân chung chuyển sang trạng thái hậu tiệc. |

### Mạch Đêm Rằm ở sân chung

Năm trụ cột bắt buộc là **Món ăn chung**, **Đèn và trang trí**, **Múa lân**, **Pháo hoa** và **Đoàn kết**. Việc phụ cộng tối đa 6 điểm rực rỡ nhưng không khóa kết thúc.

| Chương | Nhiệm vụ Đêm Rằm | Trạng thái |
|---|---|---|
| 1 | `fest_01` Chuyện cũ ở sân chung; `fest_02` Chiếc đèn ông sao; `fest_03` Bọn trẻ xin đèn | Hoàn tất |
| 2 | `fest_04` Hai sạp, một lối đi; `fest_05` Nửa công thức mỗi người; `fest_06` Quầy chè–bánh thử | Hoàn tất, có Cô Mận và hai nhánh hòa giải |
| 3 | `fest_07` Tiếng trống ở Bến xe; `fest_08` Dây đèn và hộp điện; `fest_09` Lời xin lỗi muộn mười năm; `fest_10` Cậu bé thích đánh trống | Phase 8 tiếp theo |
| 4 | `fest_11` Giấy phép và vùng an toàn; `fest_12` Buổi tập lân; `fest_13` Mỗi nhà một món; `fest_14` Đêm Rằm; `fest_15` Treo đèn dọc phố | Phase 9–10 |

Các lựa chọn cần lưu gồm `stall_peace`, cách sửa đèn, `wiring`, cách hòa giải và `lion_sync`. Hết tiền, NPC nghỉ, mưa hoặc bỏ toàn bộ việc phụ không được làm kẹt tuyến chính.

### Vai trò của các nhiệm vụ Q01–Q15

| Nhóm | Gợi ý xuất hiện trong lượt chơi |
|---|---|
| Q01, Q02, Q03, Q04 và Q05 | Việc quanh nhà, tiệm bánh và chợ. Gợi ý khi cùng tuyến với người chơi. |
| Q06 và Q09 | Ví thất lạc và mưa ở chợ. Có thể bỏ qua hoặc quay lại khi điều kiện xuất hiện. |
| Q07, Q08, Q12 và Q14 | Quan sát mèo, khám phá, đêm và đường hẻm. Có thể làm trước hoặc sau các nhịp truyện. |
| Q10, Q11, Q13 và Q15 | Phụ bán, giao gấp sau Q04, ca rau và phiên cuối tuần. Lịch và điều kiện Q hiện hành tiếp tục áp dụng. |

### Quy tắc để tuyến truyện luôn đi được

- Tiến chương dựa vào bước đã hoàn thành. Q06/Q09 ngẫu nhiên, Q12 ban đêm, Q13 theo ca và Q15 theo tuần là trải nghiệm phụ. Người chơi có thể khai hội khi đủ phần chuẩn bị, bằng một xác nhận có ghi rõ thời điểm.
- Đồng hồ hiện chạy khoảng một phút trong game mỗi giây thực khi hoạt động. Từ 07:00 tới 19:00 đã là khoảng 12 phút thực nếu chỉ đứng chờ. Mục tiêu chính cần người hoặc điểm thay thế khi NPC đang nghỉ, trú mưa hoặc ngoài vùng nạp. Nếu dùng thao tác chờ có tua giờ, hiển thị trước thời điểm đến và ảnh hưởng tới đơn giao gấp Q11 đang chạy.
- Tính năng mới ưu tiên tương tác quan sát, đối thoại và lựa chọn trước giao nhận. Nếu một chặng buộc mua vật phẩm, giá phải nằm trong tiền đã cấp trên tuyến. Tiền ứng nước mắm tiếp tục được dành đúng mục đích. Nếu túi đầy ở bước cấp đồ hoặc nhận thưởng, cho dọn túi và thử lại ngay.
- Nhánh lựa chọn ảnh hưởng lời thoại, quầy và bố trí hội. Có một kết thúc cơ bản cho người đã hoàn thành các việc chính. Danh tiếng, quan hệ và việc phụ tăng số tình huống có thể thấy.

## 4. Tính năng cần bổ sung

| Mức ưu tiên | Tính năng | Quy mô cho bản hai tiếng |
|---|---|---|
| Bắt buộc | Tiến độ chương và nhật ký | Một mục **Cốt truyện** trong J, hiển thị bước hiện tại, địa điểm và lý do đang chờ. Ghim qua bản đồ hiện tại, có cách chuyển lại sang việc chính từ một việc phụ. |
| Bắt buộc | Tuấn và hội thoại theo tiến độ | Một NPC có sprite riêng, vị trí hẹn theo chương, câu gợi ý và đoạn kết. Sử dụng vòng đời NPC và hộp thoại đang có. Một cuộc thi quan sát hoặc tìm đường là lựa chọn trong phạm vi thử chơi. |
| Bắt buộc | Ảnh, thư và trạng thái địa điểm | Một ảnh và một thư hiện qua sổ tay hoặc panel tương tác. Sau khi nạp lại phải thấy đúng góc sân đã dọn, phần chuẩn bị Đêm Rằm và trạng thái hậu tiệc. |
| Bắt buộc | Đêm Rằm và cảnh kết | Một tiệc Trung thu có đủ mâm cỗ, rước đèn, múa lân, pháo hoa và ảnh chung. Cảnh tóm tắt đóng góp, trả điều khiển và mở Sân chơi tuổi thơ. |
| Nên có | Dẫn đường và nhịp hoạt động phụ | Gợi ý mốc gần tuyến, nhắc giờ hoặc điều kiện ở nơi nhận việc. Một trò chơi dân gian ngắn, thử lại được, ưu tiên triển khai ở sân hội. |
| Để sau bản hai tiếng | Tính năng sản xuất lớn | Xe đạp điều khiển được, nhà riêng cho Tuấn, chuỗi minigame dài, nhiều kết thúc tách nhánh và thêm khu vực. Các hạng mục này có thể định giá sau khi đo lượt chơi. |

### Cảnh Đêm Rằm bắt buộc

Cảnh gồm sáu phân đoạn: (1) hoàng hôn và bật dây đèn; (2) mâm cỗ chung của Bà Sáu–Cô Mận; (3) trẻ em rước đèn; (4) múa lân với lượt bấm nhịp tùy chọn; (5) pháo hoa và một lời ước chỉ đổi hội thoại; (6) ảnh chung, tiêu đề truyện và trả điều khiển. Điểm rực rỡ chỉ tăng số đèn, món, khách và thời lượng pháo hoa. Hiệu ứng phải có mức giảm chất lượng ở 640×360.

### Hậu tiệc · Sân chơi tuổi thơ

Sau `party_done`, sân chung giữ đèn lồng, bảng tên và bàn ghế mới. Buổi chiều/tối có trẻ chơi, Bà Hai và Bà Sáu ngồi cạnh nhau, Chú Bảy dạy trống và Tuấn tập lân. Ô ăn quan tiếp tục chơi tự do; mọi trạng thái phải lưu và áp lại khi chunk được nạp.

## 5. Phase triển khai thống nhất

| Phase | Công việc | Điều kiện nghiệm thu |
|---|---|---|
| **0 · Đo hiện trạng và chốt tuyến** | Chạy **F5 → Chơi mới** trong hồ sơ thử. Đi tuyến gốc, đo thời gian tới lần tương tác đầu, từng lượt đi bộ, vài nhiệm vụ mẫu và các đoạn chờ. Chốt các vị trí của Tuấn, ảnh, thư, sân và danh sách phụ thuộc. | Có mốc thời gian thực, bảng điểm nghẽn và sơ đồ tuyến. Những mốc đề xuất kiểm tra được trên bản đồ thật. |
| **1 · Khung tiến độ và Chương 1** | Thêm danh mục truyện, nhận tín hiệu từ nhiệm vụ gốc, trạng thái chương và một mục trong J. Làm Tuấn cùng ba nhiệm vụ đầu. Kiểm tra công nhận nhiệm vụ cũ đã làm. | Chơi mới tới được lời mời ra chợ. Các phần thưởng bánh mì và mèo chỉ nhận một lần. Tiếp tục khôi phục đúng mục tiêu kế tiếp từ giữa chương. |
| **2 · Chợ, mua hàng và Chương 2** | Làm ba nhiệm vụ ở chợ, nối việc mua nước mắm và khâu nhận ảnh. Ưu tiên chọn việc, nói chuyện và một quầy thử. Gắn gợi ý giờ và đường đi ở nơi người chơi cần. | Có thể đi từ lời mời ra chợ tới ảnh cũ. Ca rau, cơn mưa và phiên ngày 6 không quyết định tiến chương. Tới chợ lệch giờ hoặc dùng hết tiền ngoài khoản ứng vẫn có đường tiếp tục truyện. |
| **3 · Khám phá và Chương 3** | Tích hợp ảnh, thư, hai đường tìm người nhận và trạng thái sân chung. Gắn các điểm vào hệ thống sổ tay, bản đồ và tải chunk đang có. | Hai hướng đều tới được cùng mốc khôi phục sân. Bước đang làm giữ đúng khi chuyển khu và Tiếp tục. Đi vòng qua lối công cộng được khi chưa giải Q14. |
| **4 · Ngày hội cũ và Chương 4** | Bản đầu của story_10–12, ba trạm và cảnh kết. | Đã hoàn tất nhưng phần chọn hai chủ đề đã được thay bằng một tiệc Đêm Rằm chung. |
| **5 · Đo thời lượng ban đầu** | Đi bộ tự động và chuẩn bị quy trình đo trực tiếp. | Đã có số đo tự động; nghiệm thu người chơi lần đầu được chuyển tới Phase 11. |
| **6 · Khung Đêm Rằm và migration** | `quests.festival`, năm trụ cột, điểm rực rỡ, J, bỏ sự kiện ngày 3, điều chỉnh story_10–12 và migration. | Đã hoàn tất; save thiếu trường festival vẫn tải, story v4 chuyển sang v5. |
| **7 · Đêm Rằm Chương 1–2** | Cô Mận, `fest_01–06`, thùng đèn, nhóm trẻ, hai sạp và quầy chè–bánh. | Đã hoàn tất; hai nhánh `fest_04`, thiếu tiền `fest_03`, thưởng một lần và save festival v1→v2 đã qua smoke test. |
| **8 · Đêm Rằm Chương 3** | Chú Bảy, Bà Hai, Anh Khoa; `fest_07–10`; Bến xe bắt buộc; hai đường tìm Bà Hai; hòa giải và minigame nhịp v1. | Hai đường cùng tới Bà Hai. Cả hai cách ở `fest_08`, `fest_09` chạy và lưu đúng. |
| **9 · Đêm Rằm Chương 4, logic** | Cô Thủy; `fest_11–15`; ánh xạ story_10–12 và ba trạm; điều kiện khai hội. | `fest_11–15` đã có steps; F4_IDS đã thêm vào `festival_state.gd` và `main_story_activity.gd`; `party_open()` có thể mở khi đủ 5 trụ cột; `sparkle()` tính fest_13/fest_15. |
| **10 · Cảnh Đêm Rằm** | Sáu phân đoạn cảnh tiệc, biến thể lựa chọn/rực rỡ và mức giảm hiệu ứng. | Mọi nhánh tới cùng cảnh đủ lân/pháo hoa; 640×360 ổn; sau cảnh điều khiển mở lại. |
| **11 · Hậu tiệc và nghiệm thu cuối** | Sân chơi tuổi thơ, hồi quy toàn bộ, một lượt Chơi mới, một lượt Tiếp tục và đo thời lượng thực. | Save/chunk giữ hậu tiệc; có báo cáo thời lượng theo chương và không còn blocker phát hành nội dung. |

Thứ tự đã duyệt là **8 → 9 → 10 → 11**. Mỗi phase kết thúc ở một điểm chơi được; không triển khai phase sau khi phase hiện tại còn lỗi save, thưởng lặp hoặc đường truyện bị kẹt.

## 6. Tích hợp và bảo toàn bản lưu

- Save v3 giữ hai trường tùy chọn: `quests.main_story` (schema v5) và `quests.festival` (schema v2). Thiếu một trong hai trường vẫn tải với giá trị mặc định.
- Festival v2 lưu record từng nhiệm vụ, bước đã xong, lựa chọn và cờ đã nhận thưởng. Festival v1 được chuyển đổi mà không phát lại thưởng. Lựa chọn story_10 cũ `kitchen/games` chuyển thành phân công `self_serve/serve` và chỉ giữ ý nghĩa legacy.
- Save cũ ở Chương 1–3 mở việc festival khi đủ điều kiện. Save Chương 4 chưa kết phải thấy các việc B còn thiếu trong J. Save đã qua cảnh kết cũ giữ trạng thái hoàn thành, không bắt làm lại.
- Giữ ID, mục tiêu cũ và phần thưởng hiện hành của các nhiệm vụ đã phát hành. `QuestSlice.can_restore()` kiểm tra dependency và ID mục tiêu đã lưu. Việc thêm điều kiện chương cho quest cũ có thể khiến save hợp lệ bị từ chối, nên điều kiện đó thuộc lớp truyện mới. Công nhận nhiệm vụ gốc đã hoàn thành khi tới đoạn tương ứng.
- Lấy ID địa điểm/NPC ổn định và vị trí theo hệ tọa độ thế giới. Cờ sân và ngày hội lưu trong trạng thái truyện. Điểm hiển thị áp lại khi chunk nạp hoặc người chơi bấm Tiếp tục. Bản đồ, tạp hóa, đạo cụ, HUD và lối đi dùng các entry point đang có.
- Hồi quy thao tác lặp, túi đầy, thiếu tiền, nhiệm vụ qua nửa đêm, đổi khu, NPC không tải và save ngay trước/sau từng mốc. Mỗi nhánh lựa chọn phải lưu đúng; thưởng chỉ nhận một lần; bỏ mọi việc phụ vẫn tới kết thúc.

## 7. Cách đo thời lượng

Ghi thời gian thực từ lúc bấm **Chơi mới**, tại các lần kết chương và lúc kết thúc cảnh cuối. Ghi riêng số lần đi nhầm, quãng quay lại, đoạn chờ, lần phải mở bản đồ để tìm việc và thời lượng nhiệm vụ phụ. Lượt tính thời lượng đi bộ và dùng các nút trong cửa sổ Godot; các bài tăng tốc hoặc đặt fixture chỉ phục vụ hồi quy. Mục tiêu có 3–5 lượt người chơi lần đầu nếu có người tham gia. Báo rõ cỡ mẫu và dải thời lượng quan sát được.

## 8. Kết quả triển khai

| Phase | Kết quả đã kiểm tra |
|---|---|
| **0 · Đo hiện trạng** | Trong cửa sổ Godot, lần mở đầu thử mất khoảng 3,4 giây từ menu tới lúc vào thế giới. Đi khoảng 291 px tới Cô Lan mất 1,2 giây, sau đó mất khoảng 5,2 giây để đọc và bấm qua hội thoại nhận bánh trong lượt thử. Đây là số đo một lượt trên máy phát triển. |
| **1 · Người mới đến** | Bảng chào, hai hàng xóm, Tuấn ở sân chung và Công viên đã vào tuyến. Nhật ký **J** có mục cốt truyện và ghim qua bản đồ **M**. Nhiệm vụ bánh mì và mèo được công nhận từ trạng thái cũ. Mèo bắt kịp khi mắc sau vật cản trên đường về. Khi mèo đã về, phím tương tác ưu tiên cuộc trò chuyện nhận thưởng với Bác Tư. |
| **2 · Nhịp sống thị trấn** | Đã nối việc mua nước mắm với hai trong ba việc ở sạp. Sổ **K** giữ lời kể về công thức. Người chơi mượn xửng, lấy lá lót rồi tự chọn thứ tự phục vụ ba phiếu dùng chung nguyên liệu. Sau khi giao đủ, người chơi chọn bảng giới thiệu và gặp khách để nhận ảnh. Sạp đã giúp, khay đã soạn và bảng quầy vẫn hiện khi quay lại Chợ. |
| **3 · Những bí mật của thị trấn** | Sổ **K** ghi lại hai địa điểm đã đối chiếu và nơi trao thư. Tuấn nhắc lại đúng lời hẹn từ Xóm Vườn hoặc Bờ sông. Người chơi chọn chỗ kê bàn rồi trải khăn và xếp ghế. Góc sân giữ đúng trạng thái khi trở lại. |
| **4 · Lễ hội thị trấn bản đầu** | Ba trạm, khách mời, hoạt động kết và chơi tự do đã có. Lựa chọn hai chủ đề đã được migration thành phân công quầy; hình ảnh sân chuyển sang một tiệc chung. |
| **5 · Đo thời lượng ban đầu** | Có [kiểm thử đi bộ](../../tests/story_walk.gd) và số đo tự động. Nghiệm thu người chơi lần đầu hoãn tới Phase 11 sau khi Đêm Rằm hoàn chỉnh. |
| **6 · Khung Đêm Rằm** | Đã thêm `quests.festival`, Bảng Chuẩn bị trong J, migration, gỡ sự kiện ngày 3 và thống nhất story_10–12. |
| **7 · Đêm Rằm Chương 1–2** | Đã hoàn thành `fest_01–06`, Cô Mận, đèn ông sao, bọn trẻ, hai nhánh hòa giải, quầy chè–bánh, điểm rực rỡ và thưởng idempotent. |
| **8 · Đêm Rằm Chương 3** | `fest_07–10`: Chú Bảy, Bà Hai, Anh Khoa; Bến xe bắt buộc; hai đường tìm Bà Hai; `fest_08` hai cách, `fest_09` hai đường; smoke test 0 lỗi và lưu/lựa chọn đúng. |
| **9 · Khai hội** | Đã có fest_11–15, điều kiện mở tiệc và thưởng một lần. |
| **10 · Đêm Rằm** | [Kiểm thử cảnh](../../tests/festival_party_smoke.gd) chạy sáu đoạn với điểm 0, 1, 3, 5, 6. [Báo cáo hình ảnh](../FESTIVAL_VISUAL_REPORT.html). |
| **11 · Hậu tiệc** | Đã thử Tiếp tục, xem lại, rời sân và nạp lại chunk. Chờ đo trực tiếp theo checklist Phase 5. |

### Checklist Phase 9–11

- [x] Kiểm tra điều kiện khai hội, bỏ qua cảnh, lời chúc và chống nhận thưởng lại.
- [x] Giữ sân sau hội qua Tiếp tục và nạp lại chunk. Hoạt cảnh theo giờ trong [mã trình diễn](../../scripts/festival_performance.gd).
- [ ] Nghiệm thu thời lượng trên người chơi lần đầu. Ba lượt tự động cũ bên dưới thuộc phiên bản trước Đêm Rằm.

### Checklist Phase 2

- [x] Chơi từ lời mời ra chợ đến lúc nhận ảnh, kể cả khi mua nước mắm ngoài giờ và đã tiêu hết tiền ngoài khoản ứng.
- [x] Đi tuyến Chợ bằng phím di chuyển trong kiểm thử Godot tăng tốc và vào Chương 3.
- [x] Giao phiếu ăn thử trước, sửa lượng trực tiếp và đổi phiếu giữa chừng. Phiếu sai hoặc phiếu bỏ dở giữ nguyên kho. Phiếu đã giao trừ nguyên liệu một lần và biến mất khỏi danh sách chờ.
- [x] Kiểm tra nút giao khay hiển thị và giao diện có tiêu điểm bàn phím ở 640×360 và 1280×720.
- [x] Tiếp tục từ bản lưu v3 có tiến độ khay cũ theo thứ tự ban đầu hoặc mới theo thứ tự tự chọn. Trạng thái cốt truyện phiên bản 1 đã nhận ảnh vẫn vào Chương 3.
- [x] Chạy hồi quy cốt truyện, Q01–Q15, bản đồ và lưu/tải. Kiểm tra biên dịch 81 script Godot.

### Checklist Phase 3

- [x] Đối chiếu ảnh theo hai cặp Hoa Sen – cầu gỗ và Bàu Sen – cầu gỗ. Sổ K chỉ ghi nơi đã ghé. Chọn sai ở chỗ Tuấn vẫn thử lại được.
- [x] Đi bộ qua lối công cộng từ Khu phố sang Trung tâm khi chưa nhận Q14. Nhật ký J có gợi ý đường đi.
- [x] Tiếp tục sau dấu ảnh đầu tiên, sau khi ghim từng nơi trao thư và sau khi trao thư. Cả Xóm Vườn và Bờ sông đều dẫn tới sân đã dọn.
- [x] Chọn sai chỗ kê bàn, sửa lại và tải giữa lúc kê bàn và trải khăn. Kiểm tra sân khi dỡ và nạp lại chunk, sau Tiếp tục và khi đọc bản truyện v1/v2 đã dọn sân.
- [x] Ghim bản đồ vẫn đúng khi điểm ở ngoài vùng nạp. Chọn đủ hai nơi khác sẽ chuyển ghim sang Tuấn. Bảng chọn ảnh và chỗ kê bàn giữ tiêu điểm bàn phím và nút đóng trong màn hình ở 640×360 và 1280×720.
- [x] Biên dịch 81 script và chạy 7 bài kiểm thử Godot headless trên hồ sơ riêng, không có kiểm tra thất bại. Godot vẫn báo lỗi đọc kho chứng chỉ và còn tài nguyên âm thanh khi thoát.

### Checklist Phase 4

- [x] Từ cùng một bản lưu trước khi chọn chủ đề, chơi tới cảnh kết với **Bếp hàng xóm** và **Sân chơi tuổi thơ** khi bỏ qua việc phụ.
- [x] Tiếp tục sau lời mời đầu, sau trạm đầu và sau khai hội. Kiểm tra khách mời, tiến độ trong J và cả ba cặp trạm qua các lượt chơi.
- [x] Kiểm tra ngày giờ trước khai hội, hoãn rồi mở hội. Thử chia sai phần xôi, rải sai quân, thoát và chơi lại. Sau cảnh kết, hai hoạt động vẫn chơi lại được.
- [x] Kiểm tra Bác Tư ghé qua hẻm sau Q14, giỏ rau sau Q15 và bánh khi thân Cô Lan. Đối chiếu trạng thái trong scene, khi nạp lại chunk và sau Tiếp tục. Xem lại cảnh kết và thử nhận lại thưởng Q14, Q15 giữ nguyên ví và túi.
- [x] Tải các bản truyện v1, v2, v3 đã kết thúc. Giữ lựa chọn legacy và nhận đúng hai trạm cũ. Bản truyện mới từ chối lựa chọn trống.
- [x] Tải lại sau khi rời lượt chia xôi dở dang, chọn lại hoạt động và bắt đầu từ vị khách đầu tiên. Đi bộ sau cảnh kết ở cả hai nhánh legacy.
- [x] Biên dịch 81 script và chạy 7 bài kiểm thử Godot headless trên hồ sơ riêng, không có kiểm tra thất bại. Godot vẫn báo lỗi đọc kho chứng chỉ và còn tài nguyên âm thanh khi thoát.

### Checklist Phase 5

- [x] Kiểm tra hai nhánh legacy và khả năng bỏ qua nhiệm vụ phụ từ cùng mốc trước lựa chọn. Xem kết quả Phase 4.
- [x] Đi bộ tự động từ Chơi mới đến cảnh kết ở tốc độ thường, gồm tuyến chính, tuyến ghé Q04 và tuyến Q04 có Tiếp tục sau khi nhận ảnh. Cả ba lượt đều trả lại điều khiển và có số dư đúng.
- [x] Biên dịch 82 script và chạy lại 7 bài hồi quy gồm cốt truyện và minigame, danh mục nhiệm vụ, Q01–Q15, khám phá, tải chunk, save v3 và bản đồ. Không có kiểm tra thất bại. Godot vẫn báo lỗi đọc kho chứng chỉ và còn tài nguyên khi thoát.
- [ ] Chạy F5 trên bản hiện tại trong hồ sơ riêng. Đo một lượt liên tục từ **Chơi mới** tới cảnh kết, các lượt ghé việc phụ và một lượt **Tiếp tục** giữa truyện.
- [ ] Ghi thời gian theo chương, quãng quay lại, lần đi nhầm, thời gian chờ, số lần mở bản đồ và thời gian việc phụ. Tách thời gian rời máy và chờ kỹ thuật.
- [ ] Rà đường vòng, thoại lặp và hướng dẫn theo kết quả chơi thử. Điều chỉnh nội dung rồi đo lại hai dải mục tiêu ở mục 2.
- [ ] Báo cáo cỡ mẫu và khoảng thời lượng thực tế của người chơi lần đầu. Mục tiêu 3–5 lượt nếu có người tham gia. Hiện có **0 lượt** được ghi nhận.

### Checklist Phase 6–7

- [x] Save thiếu `quests.festival` tải mặc định; festival v1 chuyển sang v2; story v4 chuyển lựa chọn cũ sang story v5.
- [x] Bảng Trung thu chỉ mở sau khi nghe Cô Lan và Bà Sáu; `fest_01–06` mở theo tiến độ story_01–06.
- [x] `fest_03` có đường miễn phí khi hết tiền. `fest_04` lưu đúng cả nhánh chia giờ và ghép quầy.
- [x] Thưởng B/P chỉ nhận một lần; điểm rực rỡ chỉ tăng sau khi nhận thưởng việc phụ.
- [x] Cô Mận được sinh từ generator, có frame riêng và palette được ghi nhận.
- [x] Godot 4.7.2 biên dịch 84 script; `festival_story_smoke` và `main_story_smoke` kết thúc với `Failures: 0`.

### Checklist Phase 8

- [x] `fest_07–10` có đầy đủ bước, target và lựa chọn trong `data/quests/festival.json`.
- [x] `fest_07`: bước gặp Chú Bảy (Bến xe) rồi tìm trống/lân (trường học).
- [x] `fest_08`: hai cách "đúng chuẩn" / "nhanh" đều chạy và lưu đúng lựa chọn.
- [x] `fest_09`: hai đường "via Chú Bảy" / "trực tiếp" đều tới Bà Hai và lưu đúng.
- [x] `fest_10`: hai nhịp luyện trống, type P, cộng 1 điểm rực rỡ sau khi nhận thưởng.
- [x] `active_at`, `refresh`, `_festival_point_relevant`, bảng J bao gồm `fest_07–10`.
- [x] Godot 4.7.2 biên dịch 84 script, broken: 0.
- [x] `festival_story_smoke` Failures: 0; `main_story_smoke` Failures: 0 (hồi quy không ảnh hưởng).

### Số đo tự động ngày 19/12/2026

Ba lượt [đi bộ headless](../../tests/story_walk.gd) chạy song song ở tốc độ thường, trên hồ sơ riêng. Chương trình biết trước đường đi và đáp án, bấm nút ngay khi có thể. Các số này dùng để so sánh tuyến và kiểm tra tiến độ. **Không dùng để nghiệm thu thời lượng người chơi lần đầu.**

| Tuyến | Ch. 1 | Ch. 2 | Ch. 3 | Ch. 4 | Chơi mới → hết cảnh kết | Quay lại ước tính |
|---|---:|---:|---:|---:|---:|---:|
| Không việc phụ · Bờ sông · Sân chơi tuổi thơ | 88,7 s | 52,9 s | 74,2 s | 15,7 s | 3 phút 58,1 giây | 9.675 px |
| Q04 · Xóm Vườn · Bếp hàng xóm | 88,6 s | 54,7 s | 63,2 s | 14,5 s | 3 phút 47,6 giây | 6.161 px |
| Q04 · Tiếp tục đầu Chương 3 · Bếp hàng xóm | 88,4 s | 54,7 s | 63,1 s | 15,0 s | 3 phút 48,9 giây | 6.983 px |

Tổng tính từ khi bấm Chơi mới, gồm khoảng 2,2 giây vào game, 4,3–4,4 giây dựng lưới tìm đường cho bài thử và 1,1 giây tải lại ở lượt cuối. Các cột chương đã trừ những khoảng này. Cả ba lượt hoàn tất mục tiêu đầu sau khoảng 7 giây. Chờ mèo mất 0,6 giây mỗi lượt. Hai lượt nhận và giao Q04 dành khoảng 5,9 giây cho các thao tác này, đã tính trong Chương 2.

Quãng quay lại ước tính theo các đoạn đã đi ngược trên lưới 16 px. Không mở bản đồ trong kịch bản. Chưa có dữ liệu đi nhầm của người chơi. Hai tuyến khác nhau cả đường trao thư và hoạt động ngày hội nên không thể suy thời lượng Q04 từ chênh lệch tổng.

### Lượt đi bộ trong cửa sổ Godot trước khi mở rộng Chương 2

Lượt kiểm tra dùng phím di chuyển và tương tác, đi qua Bờ sông, chọn **Sân chơi tuổi thơ** và chơi đủ ba lượt tập ô ăn quan. Tổng quãng đường khoảng 36.933 px. Thời gian dưới đây tính từ lúc bắt đầu đi, đọc nhanh, đã biết điểm đến và bỏ qua nhiệm vụ phụ.

| Mốc | Thời gian cộng dồn |
|---|---:|
| Vào Chương 2 | 1 phút 19 giây |
| Vào Chương 3 | 1 phút 57 giây |
| Vào Chương 4 | 3 phút 10 giây |
| Qua cảnh kết | 3 phút 24 giây |

Trước khi cho chọn thứ tự phục vụ, lượt đi bộ tự động theo đường đã biết trong cửa sổ Godot mất khoảng 47 giây từ khi nhận lời mời ra chợ đến khi nhận ảnh. Dải thời lượng cho người chơi lần đầu vẫn chưa được đo.

### Tích hợp và kiểm thử

- Cốt truyện gồm 12 nhiệm vụ, 42 mục tiêu mới và 28 điểm tương tác. Dữ liệu nằm ở [main_story.json](../../data/quests/main_story.json). Trạng thái chương và mục tiêu ghim nằm trong trường tùy chọn `quests.main_story` của save v3.
- Phase 3 giữ nguyên định dạng save v3. Riêng `quests.main_story` lên phiên bản 3. Nếu bản truyện v1 hoặc v2 đã có `restore_yard`, game công nhận bước kê bàn `clear_yard`. Ghi chép ảnh và thư được dựng lại từ các bước đã hoàn thành.
- Phase 4 giữ save v3 và từng nâng `quests.main_story` lên phiên bản 4. Phase 6 nâng lên v5 để chuyển lựa chọn chủ đề cũ thành phân công quầy mà không làm lại thưởng.
- Phase 2 lưu sau mỗi lần giao đúng. Kho được tính từ các phiếu còn chờ. Khay đang soạn quay về rỗng khi đổi phiếu hoặc tải lại. Trạng thái truyện phiên bản 2 đọc được hồ sơ phiên bản 1. Với bản lưu đã chọn bảng giới thiệu, game tự công nhận phần chuẩn bị mới. Bản lưu đã nhận ảnh tiếp tục Chương 3.
- Bản lưu v1, v2 và v3 thiếu trường truyện được kiểm tra bằng fixture. Nhiệm vụ gốc đã hoàn thành được tính khi tiến đến bước tương ứng. Kiểm thử tuyến chính nhận tổng cộng 45.000 đồng từ ba nhiệm vụ gốc và xác nhận phần thưởng chỉ nhận một lần.
- [Kiểm thử cốt truyện](../../tests/main_story_smoke.gd) đi qua hai đường giao thư, hai cách phân công, chọn sai công thức, ô ăn quan, ghim sau khi tải và cảnh kết. [Kiểm thử Đêm Rằm](../../tests/festival_story_smoke.gd) kiểm tra mở khóa, hai nhánh hòa giải, thiếu tiền, migration và thưởng một lần.
- Sau khi mở rộng Phase 2, chạy lại kiểm thử cốt truyện, Q01–Q15 và save v3. Bài cốt truyện kiểm tra phiếu sai, thử lại, tải giữa ba khay, cả hai lời thoại của khách, mua nước mắm ngoài giờ và tải hai mốc của bản truyện cũ.

### Tài liệu đối chiếu

- Bối cảnh kỹ thuật, kiểm thử và lịch sử triển khai. [AGENTS.md](../../AGENTS.md) · [Open World Master Plan](../world/OPEN_WORLD_MASTER_PLAN.md.txt)
- Cấu trúc nhiệm vụ hiện tại và phần truyện chính còn trong lộ trình. [Quest Roadmap](../quests/QUEST_ROADMAP.md) · [Danh mục gốc](../../data/quests/core.json) · [Danh mục Q01–Q15](../../data/quests/vertical_slice.json)
- Lịch NPC, giờ mở cửa, việc làm, quà tặng, sự kiện và nội thất. [Living World](../gameplay/LIVING_WORLD.md) · [Life RPG](../gameplay/LIFE_RPG.md) · [Nội thất](../world/INTERIORS.md)
- Địa điểm, điểm nối, khám phá và giao diện bản đồ. [World Expansion](../world/WORLD_EXPANSION.md) · [World Art & Exploration](../world/WORLD_ART_EXPLORATION_MASTER_PLAN.md) · [World Map](../ui/WORLD_MAP.md) · [Định dạng dữ liệu thế giới](../technical/WORLD_DATA_FORMAT.md)
- Tài nguyên hình ảnh và ràng buộc lưu/tải. [World Visual Improvements](../testing/WORLD_VISUAL_IMPROVEMENTS.md) · [Save Migration](../technical/SAVE_MIGRATION.md) · [Vòng đời NPC](../gameplay/NPC_LIFECYCLE.md)
