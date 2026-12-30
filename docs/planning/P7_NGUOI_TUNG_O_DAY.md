# P7 · Người từng ở đây

**Bản Trung thu · Đã triển khai P7.** Phương án 3, liên kết mềm với **Tết về nhà**. Các mục 1–7 ghi lại thiết kế và lời thoại mẫu. Tài liệu có tiết lộ cốt truyện.

### Chơi thử trên Godot 4.7.2

- Mở MainMenu.tscn, chọn chơi mới hoặc tiếp tục. Khi ở gần địa điểm, **K / RB** mở các lựa chọn theo vị trí trong Sổ tay. **E / A** vẫn dành cho tương tác thường, gõ cửa, thả thuyền, ngồi ghế. Không cần đặt node trong Editor.
- Thử một đường ngắn sau khi dọn sân. Đi qua Hẻm Hoa Giấy, gõ cửa bên chậu mai ở phía bắc hẻm, hỏi chuyện gần tiệm Cô Lan, xem góc Tấm ảnh cũ trong K và nhìn dưới bàn ở sân chung. Mở **Những điều thấy quen**, ghé bếp Bà Sáu, về tủ nhà mình rồi lật ảnh trong hộp.
- Sau khi chọn cách tổ chức hội, tới thùng đèn Công viên. Có thể nhấn Esc / B để bỏ qua hồi tưởng. Rủ Tuấn, quay về cửa có thảm đỏ, nhấn E / A một lần. Khi tan hội, gặp Tuấn ở sân để chơi nốt ván. Có thể hoàn thành cả tuyến sau hội.
- [Sổ tay](../screenshots/p7/journal.png) · [Hộp đồ](../screenshots/p7/box.png) · [Ngõ xưa](../screenshots/p7/past.png) · [Ngày đi](../screenshots/p7/leaving.png) · [Câu trả lời](../screenshots/p7/answer.png) · [Ván cuối](../screenshots/p7/final.png)
- [P7 smoke](../../tests/p7_smoke.gd) dùng hồ sơ riêng như main_story_smoke. Đặt APPDATA và MYHOMETOWN_STORY_TEST_ROOT cùng trỏ tới một thư mục tạm mới có tiền tố story-test-. Chạy `godot --headless --fixed-fps 60 --path . --script tests/p7_smoke.gd`. Output mong đợi gồm `Outdoor world ready.`, `P7 smoke failures: 0` và `Pho smoke failures: 0` từ bộ chạy chung.
- [Trạng thái](../../scripts/p7_state.gd) cung cấp `for_tet(story.did("closing"))` để lấy bản sao dữ kiện. Bản Tết và phương thức nhập giữa hai bản phát hành nằm ngoài đợt này. Thời lượng 20–35 phút cần đo bằng chơi thử.

## 1. Hai mùa, hai câu hỏi

| | Trung thu | Tết |
|---|---|---|
| Người chơi đi tìm | Đứa trẻ tên Tí là ai? Ai từng đợi mình ở cánh cửa ấy? | Vì sao nhà mình rời đi? Vì sao mẹ lại giới thiệu đúng khu phố này? |
| Câu trả lời | Mình là Tí. Tuấn vẫn giữ lời dành chỗ cho mình. | Gia đình từng góp phần lập bữa tất niên. Mẹ vẫn hỏi thăm xóm qua Bà Sáu và muốn con có cơ hội trở về. |
| Người dành chỗ | Tuấn cho Tí | Tí cho mẹ |
| Hình ảnh khép lại | Viên sỏi trở vào bàn Ô ăn quan dưới hai chiếc đèn | Chiếc ghế nhỏ cạnh bàn tất niên, mẹ ngồi xuống bên con |

**Nguyên tắc kết thúc.** Dù không có bản Tết, người chơi Trung thu vẫn biết mình là ai, đã lỡ hẹn thế nào và đã được bạn đón về. Không cắt ngang cảnh đoàn tụ để quảng bá phần sau. Người chơi chỉ đi tuyến chính vẫn tổ chức thành công đêm Rằm.

### Mốc thời gian nội bộ

- Nhiều năm trước khi chuyển đi, gia đình Tí cùng hàng xóm tổ chức tất niên. Bố Tí đóng ghế con. Ba chị Lụa đóng bàn gấp. Hai món đồ có lịch sử riêng.
- Khoảng 15 năm trước, lúc Tí 4–5 tuổi, hai đứa làm đèn, hẹn chơi Trung thu. Sáng hôm sau gia đình đi gấp vì sinh kế. Tí mang đèn xanh, Tuấn giữ đèn đỏ. Mẹ hứa Tết sẽ về. Bản Trung thu kết thúc cảnh quá khứ trước lời hứa của mẹ.
- Những năm sau, mẹ đôi lần gửi quà và hỏi thăm Bà Sáu. Bữa tất niên dần thưa. Việc gia đình chuyển đi độc lập với nguyên nhân gián đoạn lễ hội Trung thu.
- Hiện tại, người chơi ra ở riêng tại một căn nhà **khác** gần nhà cũ, do mẹ nhờ người quen giới thiệu. Tí là tên ở nhà. Người chơi nhớ vài thói quen thời nhỏ nhưng không nhận ra con ngõ đã đổi khác. Không dùng bệnh mất trí nhớ.
- Bà Sáu chỉ nghi ngờ khi gặp lại. Sau lần mua nước mắm, mẹ gọi hỏi thăm và bà mới chắc. Bà nghĩ mẹ đã kể rồi. Những người khác nhớ từng chuyện riêng, không có thỏa thuận giấu thân phận. Tuấn chỉ chắc khi thấy dấu riêng trên đèn xanh.

## 2. Đường khám phá

Mã dưới đây chỉ dùng trong tài liệu và kiểm thử. Chương là thời điểm gợi ý đầu tiên. Mỗi manh mối có thể xem lại sau hội.

| Mốc | Điều kiện | Phản hồi cho người chơi |
|---|---|---|
| Thấy quen | Lần đầu thực sự quan sát một dấu vết 01–10 | Một suy nghĩ ngắn, không bật bảng |
| Bắt đầu liên hệ | 3 dấu vết khác nhau, thuộc ít nhất 2 nhóm | Sổ tay K thêm mục **Những điều thấy quen**. Chỉ ghi những gì đã thấy |
| Tìm nhà cũ | Từ chương 3, có 5 dấu vết, gồm ít nhất một dấu tình bạn và một dấu nhận dạng | Hai chi tiết đã thấy được đặt cạnh nhau trong K. Bà Sáu có thêm câu hỏi về căn nhà ở thảm đỏ |
| Nhận ra Tí | 11 rồi 12 | Sau khi lật ảnh gia đình, nhân vật mới tự nhận mình là Tí |
| Nhận lại bạn | Đã biết mình là Tí và tới khâu chuẩn bị hội ở chương 4 | 13 → 14 → 15. Được dừng giữa các cảnh |
| Sau hội | Hoàn tất 15 trước hoặc sau hội | Chơi nốt ván Ô ăn quan đúng một lần |

Ba nhóm gồm **Nơi chốn** (01, 03, 04), **Hàng xóm** (02, 05, 06, 07), **Tình bạn** (08, 09, 10). Dấu nhận dạng gồm 04, 06, 08, 10. Một dấu có thể thỏa hai tiêu chí, vẫn chỉ tính một lần. Khi đủ điều kiện muộn, xét lại ngay khi mở K, gặp Bà Sáu hoặc sang chương. Không bắt buộc mở K.

Ví dụ đường ngắn không cần mua món, nghỉ ghế, chơi minigame hay giúp riêng sạp Cô Mai gồm 01, 02, 03, 08, 10. Nếu bỏ qua cả ảnh lẫn bàn, có thể dùng 01, 03, 04, 07, 09. Khi thiếu manh mối, ghi chú gợi một nơi liên quan bằng lời kể, không hiện ô trống, tọa độ hay tiến độ.

## 3. Mười lăm khoảnh khắc của Trung thu

### Chương 1 · Xin chào hàng xóm, Người bạn mới, Hẹn ở sân chung

| Mã | Cách gặp và dàn cảnh | Ý nghĩa |
|---|---|---|
| 01 | Rẽ vào Hẻm Hoa Giấy, trước khi gốc cây lọt vào khung hình. “Qua khúc này có bóng cây mát lắm…” Đến nơi chỉ còn gốc cũ. Đi ngược chiều thì dùng “Sao mình biết chỗ này từng có cây nhỉ?” | Nhớ đường bằng thói quen. Cây này khác cây mai trong sân nhà cũ |
| 02 | Sau khi trả việc bánh mì, hỏi Cô Lan về hai đầu bánh. “Có đứa cứ xin cô cắt cả hai đầu. Nó ăn một đầu, đầu kia gói giấy mang ra sân.” | Thói quen chia đôi. Có thể quay lại tiệm hỏi |
| 03 | Gõ đúng cánh cửa có thảm đỏ trong P6. Hai tiếng cách nhau một nhịp. Chờ một thoáng. “Mình đang chờ ai gõ lại vậy?” | Gieo quy ước hai tiếng gọi, một tiếng đáp. Các cửa khác giữ phản ứng thường |
| 04 | Lúc đứng dậy ở ghế nghỉ khu phố, thấy nét khắc bên mép. Cúi xem trực tiếp cũng được. “Ngôi sao này thiếu mất một cánh.” | Dấu riêng của Tí. Ghế công cộng P9 khác ghế trẻ con ở sân chung |

### Chương 2 · Buổi sáng ở chợ, Hương vị ngày xưa, Quầy thử ngày hội

| Mã | Cách gặp và dàn cảnh | Ý nghĩa |
|---|---|---|
| 05 | Sau bữa phở tại quán, hỏi Bác Năm về cái bát con. “Hai đứa chia nhau cái quẩy. Một đứa bẻ ăn giòn, đứa kia ngâm đến mềm nhũn.” Chọn cách ăn hoặc cười | Chỉ đổi câu đáp. Không sửa giá, năng lượng, phiếu giao hay điều kiện Bác Năm dự hội |
| 06 | Sau khi phụ Cô Mai, hỏi chuyện bên sạp. “Tí ơi, lấy cô cái rổ… Ấy chết, cô gọi quen miệng.” | Lần đầu có thể nghe tên Tí. Quay lại phụ sau nếu trước đó chọn hai sạp khác |
| 07 | Gấp thuyền ở Bờ sông. Nhân vật tự gập thêm một nếp ở mũi. Lần sau gặp Tuấn có thể hỏi. “Để thuyền biết đường quay về, có đứa từng bảo mình thế.” | Ghi nhận khi thấy nếp gấp. Không buộc Tuấn xuất hiện bên sông, không tính hai lần |
| 08 | Sau khi chị Lụa trao ảnh ở cuối story_06, xem góc ảnh trong K ngay hoặc khi đối chiếu ở story_07. Hai đứa trẻ quay lưng. Một áo thêu sao bốn cánh, một tay cầm đèn đỏ | Giữ nguyên người chụp, mẹ Tuấn, chiếc xửng và bài toán hai trong ba địa điểm. Không tiết lộ đáp án |

### Chương 3 · Tấm ảnh cũ, Lá thư chưa gửi, Ký ức khu phố

| Mã | Cách gặp và dàn cảnh | Ý nghĩa |
|---|---|---|
| 09 | Khi tập Ô ăn quan với Tuấn, chọn “Để riêng viên trắng”. Tuấn khựng tay. “Cậu cũng biết để dành chỗ à?” | Sỏi nằm ngoài bộ quân thi đấu. Có thể tập lại ngoài giờ hội |
| 10 | Sau khi kê bàn ở story_09, chọn nhìn xuống cạnh dưới. Nét phấn cũ “Tuấn ☆ · Tí ✧ · ĐỂ DÀNH CHỖ”. Góc dưới kệ lộ chân ghế nhỏ | Không sửa thư của chị Lụa, số ghế hay cách hoàn thành màn kê bàn. Xem được khi bàn đã trải khăn |
| 11 | Hỏi Bà Sáu về nhà có thảm đỏ. Bà dẫn mắt về hai vạch đo chiều cao. Bốn chủ đề tùy thứ tự gồm tên Tí, người mẹ, buổi chuyển nhà và đứa trẻ đợi ngoài ngõ | Câu chuyện về mẹ cho biết tên bà trùng tên mẹ mình. Sau câu mở, có thể về nhà kiểm tra ảnh ngay. Không phải chọn hết bốn câu |
| 12 | Mẹ nhắn “Mẹ gửi cả hộp đồ con để quên trên nóc tủ đấy.” Xem hộp cạnh tủ nhà hiện tại. Lật ảnh để thấy tên mẹ, địa chỉ nhà cũ và dòng “Tí, bốn tuổi” | “Đứa bé ấy… là mình.” Đây là bằng chứng quyết định. Nếu đã xem ảnh trước, những món còn lại vẫn mở được |

**Năm món trong hộp** gồm áo có sao bốn cánh, viên sỏi trắng, ảnh gia đình hai mặt, tranh hai đứa cầm đèn và đèn xanh rách giấy. Đèn được tự mang theo dưới dạng kỷ vật khi đã xác nhận ảnh, không tốn ô túi. Không bắt người chơi ghép hình, tìm mã hay mở đủ năm món. Tết dùng ảnh tất niên riêng và phong bao riêng.

**Nếu quay lại muộn.** Sau khi nhận ra Tí, đổi câu tự hỏi ở 01–10 thành lời nhớ lại. Sau 15, ở 03 Tuấn có thể gõ đáp nếu đang ở đó. Cô Mai có thể nói “Lần này cô gọi đúng rồi nhé, Tí.” Ở 11, nếu người chơi chưa từng chứng kiến T03, Bà Sáu vẫn đã nhận cuộc gọi ngoài màn hình. Không phát lại cuộc gọi như mới xảy ra.

### Chương 4 · Những bàn tay góp sức, Trước giờ khai hội, Một góc phố nhỏ

**13 · Hai chiếc đèn.** Khi đã nhận ra Tí và bắt đầu chuẩn bị hội, mở chủ đề riêng ở hộp đèn Công viên. Tuấn đặt đèn đỏ cạnh đèn xanh. Hai thanh tre có cùng vết khía, mỗi bên một nửa dấu sao. Nếu Tuấn đang bận việc chính, giữ lời hẹn đến lúc rảnh. Sau hội có thể nhờ Tuấn mở lại hộp.

> Tuấn — Cậu lật cái cán lên xem. Bên dưới có mấy vạch?  
> Người chơi — Hai. Một dài, một ngắn.  
> Tuấn — …Tí đấy à?

**14 · Hồi tưởng 20–30 giây, cho phép bỏ qua.** 0–6 giây, ngõ xưa còn tán cây, xe bánh và nồi phở ở sân. 6–14 giây, hai đứa buộc đèn rồi gõ cửa gọi nhau. 14–20 giây, Tí dặn “Đến Rằm nhớ để chỗ cho tớ.” Sáng hôm sau, xe đi khi Tuấn chưa ra ngõ. 20–28 giây, Tuấn ngồi chờ bên viên sỏi trắng. Trở lại hiện tại bằng tiếng gõ lên cán tre. Bỏ qua đưa thẳng về lời hẹn ở cửa, không bỏ qua cơ hội tự gõ.

**15 · Lần này có người trả lời.** Người chơi mời Tuấn về cửa cũ. Nhấn E hoặc A một lần để gõ hai tiếng. Tuấn bước đến gõ lại một tiếng. Có chuyển động tay và rung cánh cửa để người tắt âm vẫn hiểu. Không yêu cầu bấm đúng nhịp.

> Tuấn — Lần này mình trả lời rồi nhé.

Ghi nhận khi câu đáp kết thúc, trả điều khiển. Nếu đang đi dở, cho hẹn lại tại sân. Nếu chưa từng gặp 03, Tuấn nhắc “Cậu cứ gõ như hồi bé ấy. Hai tiếng thôi.” Không tự ghi đã xem 03.

## 4. Gieo dấu cho Tết

Các dấu T01–T12 là lớp kể chuyện phụ, **không cộng vào ngưỡng P7**. Một vật có thể đã xuất hiện trong khung hình mà nhân vật chưa để ý. Chỉ lưu đã thấy khi có tương tác hoặc cảnh thực sự được xem. Không tự mở lời giải ở Tết.

| Mã | Lúc gieo trong Trung thu | Điều người chơi có thể thấy | Điều dành riêng cho Tết |
|---|---|---|---|
| T01 | Chương 1, sân chung | Ghế gỗ con dưới kệ, một chân quấn dây. Khi dọn sân chương 3, Bác Tư dặn “Cái nhỏ cứ để đấy, chú sửa được.” | Lật đáy thấy sao và biết bố Tí đóng. Bà Sáu vẫn lau ghế mỗi cuối năm |
| T02 | Chương 1, nhà hiện tại | Mẩu giấy mẹ để trong thùng đồ “Nhà cô giới thiệu có gần chợ không con?” | Mẹ chủ động chọn khu phố qua người quen |
| T03 | Sau việc nước mắm, ngoài bếp | Bà Sáu nghe máy “Ừ, ăn uống được. Hôm qua còn chạy sang đây…” Không thấy tên người gọi. Nếu lỡ, sau này chỉ nghe bà kể có người hỏi thăm | Người ở đầu dây là mẹ. Đây là lúc bà nhận ra Tí |
| T04 | Từ đầu, qua cổng thảm đỏ | Cây mai trong chậu sứ sứt miệng, chưa nở. Hai vạch cao thấp trên khung cửa | Hai gia đình cùng trồng mai. Tí và Tuấn thi nhau tưới |
| T05 | Chương 2, quán phở | Bát con bên cạnh tô và chuyện chiếc quẩy ở 05 | Hai đứa từng chia một bát phở sáng cuối năm. Bác Năm có thể đặt bát con trước khi khách gọi |
| T06 | Chương 2, ghé Bà Sáu | Hộp trà cũ đựng dây buộc, góc giấy gói có một bông mai vẽ tay | Hộp quà mẹ gửi một năm trước. Nét vẽ lặp trên thiệp mới |
| T07 | Chương 3, sau khi trải bàn | Cuốn sổ bìa nâu trên kệ, cạnh lộ vết dầu và đầu trang ghi “Nhà…”. Bên cạnh có một tấm ảnh úp | Sổ góp món và ảnh tất niên. Không phải sổ chuyến ở Bến xe hoặc ảnh story_07 |
| T08 | Chương 3, xem hộp đồ | Quai vali cũ, mép giấy đỏ lộ dưới lớp lót. Không có nút mở bị khóa | Phong bao của Bà Sáu. Viên sỏi trong bao là viên bạn chơi cùng cặp với viên trắng trong hộp |
| T09 | Chương 3, khi nhìn lại bàn | Vết tròn lớn trên mặt bàn. Bác Tư nhớ hồi ấy phải lót nồi bằng mấy tờ lịch | Bàn từng dùng cho bữa cơm chung. Gia đình Tí góp bánh và trang trí |
| T10 | Chương 4, cảnh xe đi | Mẹ cúi chỉnh cổ áo Tí, khung hình chuyển sang Tuấn ở đầu ngõ | Tết cho xem tiếp từ phía trong xe và nghe lời hứa của mẹ |
| T11 | Khi xong 15 | Hai nhịp gõ và một nhịp đáp trở thành lời chào của đôi bạn | Mẹ nhận ra cách gõ. Tết không dùng lại cảnh đó làm bằng chứng nhận bạn |
| T12 | Ván chơi cuối | Tuấn kéo ghế và nói “Tớ vẫn để dành chỗ cho cậu.” | Đến lượt người chơi kéo ghế cho mẹ. “Con vẫn để dành chỗ cho mẹ.” |

**Tiết chế.** Chỉ T03 là đoạn thoại môi trường mới tự phát. Không phát khi giao nhận, mở hội thoại, nghỉ, xem ảnh hoặc giữa màn lễ hội. Các dấu còn lại nằm trong bối cảnh hoặc một tương tác chủ động. Không gắn hiệu ứng sáng lên sổ, ghế hay vali. Không dùng góc quay đặc tả cả ba đạo cụ liên tiếp.

## 5. Đêm hội và hậu truyện

| Trạng thái tại lúc kết story_12 | Cảnh Trung thu | Khi quay lại |
|---|---|---|
| A · Chưa mở mục K và chưa xác nhận thân phận | Nguyên văn lời kết hiện tại, kể cả “Mai ghé nữa nhé.” | Có thể bắt đầu hoặc tiếp tục P7 |
| B · Đã mở mục K, chưa xong 15 | Sau lời kết, thêm một câu theo người biết chuyện. Chưa nhận ra Tí, Tuấn tự hỏi bạn cũ giờ ở đâu. Chỉ người chơi biết, nhân vật nghĩ “Hay là mình mang chiếc đèn đến cho Tuấn xem?” Nếu Tuấn đã nhận ra, cậu hẹn ra cửa | Tiếp tục đúng chỗ, không kể lại lời giải |
| C · Xong 15 | Giữ khách, ảnh nhóm và kết quả lễ hội. Thêm cặp đèn ở sân. Khi khách về, mời chơi nốt ván Ô ăn quan | Lưu cảnh đã xem, không tự phát lại |

Nếu hoàn tất 15 sau hội, mời chơi lúc quay lại sân, dùng ánh sáng giờ hiện tại. Không dựng lại đêm hội, không sửa ảnh đã chụp, không cộng thưởng lần nữa. Nếu người chơi rời đi, Tuấn giữ lời mời.

**Ván cuối.** Tuấn nói câu T12. Người chơi chọn “Xin lỗi vì đã để cậu chờ”, “May mà cậu vẫn còn nhớ” hoặc “Giờ mình chơi tiếp nhé?”. Tuấn lần lượt đáp “Hồi đó tụi mình có biết gì đâu”, “Suýt nữa thì tớ chẳng nhận ra cậu” hoặc “Cậu đi trước đi”. Cả ba nhánh cùng khép lại khi chính người chơi đặt viên sỏi vào ô. Không còn viên nào nằm ngoài. Dòng kết ngắn “Có những lời hứa phải mất cả một tuổi thơ mới thực hiện được.”

**Mười chi tiết nhỏ đã dự kiến giữ** gồm sao bốn cánh trên menu, lời chào “Chào người mới!” mang nghĩa mới, Tuấn chừa chỗ khi ngồi, bố cục hai bạn gợi góc ảnh xưa, viên sỏi khác màu, hai vạch ở cửa, đèn đỏ nhìn thấy trong hộp từ sớm, vài hàng xóm gọi Tí sau 15, Tuấn đôi lúc gõ hai tiếng ngoài nhà sau hội và hai đèn trên menu của lượt đã đoàn tụ. Chi tiết ngẫu nhiên chỉ tạo dư vị. Không đưa nhạc riêng hay New Game+ vào phạm vi này.

## 6. Liên kết mềm và dữ liệu cần giữ

Tết có thể chơi độc lập. Khi bắt đầu bản Tết, cho dùng tiến trình Trung thu nếu có hoặc bắt đầu riêng. Không phụ thuộc cài đặt bản cũ, không bắt nhập dữ liệu. Dùng phiên bản dữ liệu riêng cho P7 trong trạng thái truyện hiện có. Chưa chốt phương thức truyền giữa hai bản phát hành.

| Dữ liệu Trung thu đã xác nhận | Cách mở bản Tết |
|---|---|
| Không có dữ liệu hoặc chọn chơi riêng | Đến ở vào dịp Tết. Tự khám phá tên Tí qua phong bao, ghế và ảnh tất niên |
| Đã ở khu phố, chưa có dấu vết | Hàng xóm biết người chơi hiện tại. Không chào như thể mới dọn tới lần nữa |
| Có dấu vết, chưa biết mình là Tí | Gợi lại đúng một việc đã thấy, ví dụ nếp thuyền. Vẫn có đường xác nhận thân phận trong Tết |
| Đã lật ảnh 12, chưa gặp Tuấn ở 13 | Người chơi biết mình là Tí. Cho chủ động kể với Tuấn, không bắt tự khám phá lại |
| Tuấn đã nhận ra, chưa gõ cửa | Tuấn gọi Tí. Cho hoàn tất lời hẹn cũ mà không cần quay lại bản trước |
| Đã xong 15 | Tuấn nhận bạn ngay. Nếu đã chơi ván cuối, cậu nhắc cả chuyện viên sỏi |
| Đã hoàn thành cả lễ hội lẫn P7 | Thêm cặp đèn và câu nhắc đêm Rằm. Chỉ kể chi tiết thực sự xảy ra |

**Các trường dự kiến** trong `quests.main_story.p7` gồm phiên bản, tập ID manh mối đã xem, các chủ đề Bà Sáu, mức tiến triển 11–15, cờ đã chơi ván cuối, lựa chọn câu đáp, tập T01–T12 đã chứng kiến. Dùng trạng thái hoàn thành story_12 hiện có. Không suy ra hiểu biết của Tuấn từ tiến độ lễ hội. Chỉ chuyển dữ kiện kể chuyện, không chuyển tiền, năng lượng, kho đồ hay nhiệm vụ. Lấy tiến trình mới nhất kể cả khi hoàn tất P7 sau hội.

Save v3 cũ thiếu P7 khởi tạo trống, giữ nguyên chương và mở lại các vị trí đã qua. Dữ liệu lạ trong phần P7 không được làm hỏng lượt chơi chính. Ghi ở mốc đã xác nhận, không lưu giữa hoạt cảnh. Khi tải lại, tiếp tục từ lời mời hoặc mốc an toàn gần nhất. Chơi mới xóa dấu riêng của lượt cũ, kể cả trang trí menu.

## 7. Kế hoạch triển khai và nghiệm thu

| Đợt | Phạm vi đề xuất | Điều kiện qua đợt |
|---|---|---|
| A · Biên kịch | Đối chiếu [12 nhiệm vụ](../../data/quests/main_story.json), lập bảng ai biết gì, kịch bản từng lời thoại và mã câu | Mọi câu gọi Tí có căn cứ. Không thay tác giả lá thư, chiếc bàn, ảnh cũ hay nguyên nhân gián đoạn hội |
| B · Trạng thái | Mở rộng [trạng thái truyện](../../scripts/main_story_state.gd), dữ liệu P7 riêng và kiểm tra lưu | Đọc save cũ, lưu lại 12/13/15, chơi mới, khôi phục sau hội |
| C · Thử một đoạn hoàn chỉnh | Cửa P6, ghế P9, Cô Lan, mục K và ghế trẻ con T01 | Ba dấu mở ghi chú. Người thử phân biệt nhà ở và nhà cũ, nhận ra đúng cửa, không nhầm ghế nhiệm vụ |
| D · Chợ, quán và sông | 05–08, T03–T06, ảnh trong K, lịch Tuấn | Hoàn tất được khi bỏ tuyến phở, đi đường tắt hoặc chọn sạp khác |
| E · Sân và nhà | 09–12, T07–T09, năm vật minh họa, hội thoại Bà Sáu | Không chiếm ô túi, không chặn tủ đồ, đủ hai đường khám phá mẫu |
| F · Đoàn tụ | 13–15, T10–T12, hai nhân vật lúc nhỏ, cảnh ngõ xưa, hai đèn, động tác gõ | Bỏ qua, tắt âm, dùng tay cầm, rời cảnh hoặc tải lại đều tiếp tục được |
| G · Hậu truyện | Ba biến thể kết, mười chi tiết nhỏ, ván cuối, menu | Chơi trước hoặc sau hội đều có cảnh riêng đúng một lần. Lưu bút giữ nguyên cơ chế cuộn |
| H · Kiểm thử liên kết | Tạo mẫu dữ liệu cho từng hàng mục 6, kiểm thử hồi quy tuyến chính, P6, P9, phở, album và lễ hội | Xác minh dữ liệu xuất được, không cần xây bản Tết để nghiệm thu Trung thu |

**Giới hạn trải nghiệm.** Dự kiến thêm 20–35 phút cho người chủ động khám phá, cần đo bằng chơi thử. Không thêm công việc giao nhận, phí, tiêu hao năng lượng riêng, hồi sức, điểm quan hệ, thành tích hay điều kiện khai hội. Nhiệm vụ chính luôn có ưu tiên tương tác. Tôn trọng khóa nhập, không tạo hai Tuấn ở hai nơi. Kiểm tra chữ và hình ở 640×360, cả mưa lẫn ban đêm.

**Ba câu hỏi khi thử với người chơi mới**  
1. Sau cảnh gõ cửa, bạn hiểu vì sao Tuấn chờ và vì sao Tí không đến chưa?  
2. Bạn có nhớ một đồ vật ở sân mà chưa biết câu chuyện của nó không?  
3. Bạn còn tò mò điều gì về mẹ? Nếu nhiều người đã đoán được toàn bộ vai trò của mẹ, giảm lời thoại T03 trước khi bỏ vật chứng.

Tham chiếu [nhịp truyện](../quests/QUEST_FLOW.md), [P6](../gameplay/STREET_PLAY.md), [P9](../gameplay/REST_MOMENTS.md), [lễ hội](../festival/MID_AUTUMN_FESTIVAL_MASTER_PLAN.md) và [lưu bút](ALBUM_KY_UC_KHU_PHO.md).
