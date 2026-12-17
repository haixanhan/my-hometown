# Đồ họa thế giới, bố cục bản đồ và khám phá

MyHomeTown là game đời sống ở thị trấn Việt Nam hiện đại, dùng pixel art
nhìn từ trên xuống ở 640×360 và tile 32×32. Giữ bảng màu ấm, tỷ lệ nhân vật,
viền vật thể dễ đọc và lọc ảnh nearest. Dùng tài nguyên nguyên bản của
dự án. Đo khoảng cách và kích thước bằng pixel trong game khi duyệt bố cục.

| Giai đoạn | Phạm vi | Điều kiện hoàn thành |
|---|---|---|
| **Phase 1 · Đường nối Khu phố–Chợ** | Đối chiếu scene và chunk thực, xử lý đoạn đường nhựa cụt, dựng ngã ba và cổng chợ, thêm bó vỉa, dốc, vạch qua đường, cụm giữ xe và minh họa trên bản đồ. Chỉnh tuyến xe và rà soát điểm nhiệm vụ trong khu thi công. | Đi bộ hai chiều trên cùng scene, mặt đường và vỉa hè đọc rõ, tuyến xe chạy theo hình đường, minimap dùng địa hình mới, các điểm nhiệm vụ và save vẫn hoạt động. |
| **Phase 2 · Cảnh quan khu phố và chợ** | Mở rộng các mô-đun đường, vật liệu nền và vùng chuyển tiếp sang các Region còn lại. Phân cấp nhà ống, mặt tiền, quán ăn, chợ và thực vật. Bố trí cụm quán nước, chỗ giao hàng, khu cá và rau, ngõ nhỏ, sân chung và đạo cụ kể chuyện. | Mỗi tuyến chính có điểm nhận diện và bố cục dễ đọc. Kiểm tra va chạm, Y-sort, vùng che nhân vật và các biến thể nền ổn định qua lần tải. |
| **Phase 3 · Khám phá và tương tác** | Thêm hẻm có lối tắt, điểm dấu môi trường, địa danh, quan sát và ghi chép. Mở rộng phím E cho ghế, biển, động vật, quầy hàng, cửa và các vật thể có ích. Dùng sổ tay và bản đồ hiện có. | Mỗi điểm tương tác có mục đích và dấu hiệu trực quan. Chọn tương tác theo khoảng cách, hướng nhìn, vật cản và trạng thái nhiệm vụ. Kiểm tra thứ tự ưu tiên của lời nhắc và lưu tiến độ. |
| **Phase 4 · Không khí và sinh hoạt** | Tinh chỉnh ánh sáng theo giờ, bóng tiếp xúc, mưa đọng, gió, bạt và cây. Cập nhật chuyển động hàng quán, sinh hoạt NPC, động vật và âm thanh theo khu vực bằng các hệ thống hiện có. | Trời sáng, ban đêm và mưa đều đọc được địa hình. Hoạt cảnh dùng lịch và lệch nhịp. Số nguồn sáng, âm thanh và thực thể theo vùng nạp được đo trong chuyến đi dài. |
| **Phase 5 · Giao diện và hoàn thiện** | Thu gọn HUD, cải thiện phân cấp minimap, icon và prompt tiếng Việt. Rà soát đường nối, vật cản, save, nhiệm vụ, thời tiết, âm thanh, hiển thị và hiệu năng trên toàn bản đồ. | Kiểm thử từ Chơi mới lẫn Tiếp tục. So sánh cửa sổ 640×360, đánh giá khả năng nhìn địa hình khi mở HUD và chạy hồi quy xuyên Region. |

## Phase 1 · Hiện trạng đã đối chiếu

- Scene ngoài trời dùng năm lớp tile và các chunk đã biên dịch. Nơi nối
  Khu phố với Chợ là cạnh cột 48, hàng 6–9. Cả hai mặt của cạnh này thuộc
  chunk `[1, 0]`. Vạch cắt nhìn thấy ở đầu chợ đến từ cách đặt tile.
- Lòng đường nhựa chiếm hai hàng 7–8 trong tọa độ thế giới. Tại Chợ,
  lớp `Roads` của `cho.json` đặt nhựa tại cột 0–3, hàng cục bộ 10–11
  rồi dùng nền sân chợ. Hành lang cột 8–11 phía bắc vốn được lát gạch.
  Hai tuyến xe từ Khu phố kết thúc ở cột 3 và chỉ có hai đầu mút ngang.
- Source 6 của TileSet đã có gạch vỉa hè theo bitmask, nhựa, vạch đường,
  nắp cống và nền chợ. Source 0–5 và 7 phục vụ các lớp nền, đạo cụ, cây
  và tài nguyên mở rộng. Minimap đọc metadata `navigation_surface`
  từ kết quả biên dịch.
- Các vùng tương tác của NPC và nhiệm vụ là collider. Dấu ba chấm được
  vẽ trên NPC khi đến gần. Debug streaming F3 mặc định ẩn. Tệp đính kèm
  chỉ chứa văn bản, nên nguồn của vòng tròn xanh được nêu trong đề bài
  cần đối chiếu lại nếu có ảnh chụp hiện tượng.

## Phase 1 · Phương án và thứ tự triển khai

Chọn **phương án B · Ngã ba trước chợ**. Lòng đường nối từ phía tây vào
một trục dọc trước cổng chợ. Nhánh bắc có điểm nhận hàng và lối đi bộ
hướng Bờ sông. Nhánh nam thu về sân giữ xe. Cổng nằm bên đông, nối với
vạch đi bộ qua trục dọc bằng vỉa hè có dốc.

1. Thêm gạch bo góc, dốc qua đường, miệng đường, vạch dừng và nền giữ xe
   vào generator của Source 6. Ghi tọa độ atlas và tạo ảnh duyệt bố cục.
2. Bố trí lại lớp đường, cổng, biển chỉ hướng, đèn và đạo cụ trong
   hành lang vào chợ. Tách sân giữ xe khỏi đường chính và khỏi chỗ ngồi.
3. Đổi tuyến xe sang đường nhiều đoạn, giữ hai làn theo hướng lưu thông.
   Chuyển các điểm nhiệm vụ nằm trong lòng đường sang vỉa hè quanh cổng
   bằng các ID nhiệm vụ và mục tiêu hiện có.
4. Biên dịch lại chunk và minimap, kiểm tra lối nối, chuyển hướng của xe,
   cổng chợ, vị trí nhiệm vụ và tương thích save. Chụp cảnh trong cửa sổ
   game để đối chiếu với bản đồ lớn.

Các thay đổi tại chợ dùng `data/areas/cho.json`, TileSet và generator hiện
có. Gốc Region, cạnh nối kỹ thuật và ID thế giới tiếp tục là hệ quy chiếu
cho bản lưu, bản đồ, NPC và nhiệm vụ.

### Phạm vi thay đổi và cách kiểm tra

- Trục vào chợ vẫn rộng 64 px và tiếp tục qua đường nối ở hàng 7–8.
  Hai góc bo dẫn đến nhánh dọc. Có một vạch sang đường trên đường chính
  và một vạch qua nhánh dọc ở phía cổng chợ.
- Sân gửi xe có ô đậu, xe đỗ, rãnh nước và dốc từ nhánh nam. Cổng chợ,
  biển chỉ hướng và mái hiên nằm ngoài làn xe. Sân bốc dỡ kết thúc tuyến
  xe phía bắc và nối sang lối đi bộ về Bờ sông.
- Chạy `godot --headless --path . --script tools/build_world_chunks.gd`
  sau khi sửa lớp đường. Thêm `-- --check` để kiểm tra dữ liệu sinh.
  Xem bảng [tọa độ atlas](assets/tilesets/vietnam_neighborhood_atlas_map.md#connected-streets-source-6)
  và [ảnh bố cục trong game](docs/images/cho-nga-ba-phase-1.png).

### Kết quả Phase 1

Đã triển khai. Công cụ biên dịch kiểm tra đủ 15 chunk. Mười bộ hồi quy và
bộ kiểm thử 15 nhiệm vụ Vertical Slice đều đạt. Kiểm thử riêng kiểm tra
bề mặt hai bên cạnh nối, vạch sang đường trên minimap, tuyến xe qua ngã ba
và giảm tốc trên đường dọc. Đã duyệt khu vực lúc ngày và tối cùng bản đồ
lớn trong cửa sổ Godot 4.7.2 ở 640×360. Các bài thử lưu game dùng thư mục
riêng.

Lượt hoàn thiện bổ sung dốc hạ vỉa ở hai đầu vạch sang đường gần cổng tây
và chuyển cụm ô gấp khỏi hướng đi bộ. Nhánh bắc có vạch dừng, ô bốc dỡ
và biển dẫn sang Bờ sông. Cổng chợ và điểm khám phá Q08 dùng chung mốc
địa danh. Các lối nối xa được xem trên bản đồ lớn, còn minimap hiển thị
các lối nối gần và mũi chỉ đến mốc người chơi đặt.

Bài kiểm thử đi bộ từ đầu vạch phía nam, sang đầu phía bắc, qua vạch thứ
hai rồi đến giữa cổng chợ. Bài kiểm thử cũng đi hai chiều qua nhánh Bờ
sông và đối chiếu số dấu cổng chợ. ID nhiệm vụ Q08 và định dạng save
được bảo toàn khi vị trí mục tiêu chuyển về giữa cổng.

Đã duyệt thêm lúc mưa ban đêm ở 640×360 và cập nhật ảnh trong game. Lượt
kiểm thử streaming headless chạy 100 lượt đi trong 655 giây mô phỏng,
ghi nhận 451 lần nạp, 450 lần gỡ, 6–12 chunk hoạt động và 93,11 MiB bộ
nhớ tĩnh Godot ở đỉnh.

## Phase 2 · Cảnh quan khu phố và chợ

Mở rộng các mẫu giao lộ và bề mặt sang phần còn lại của thị trấn. Ưu tiên
nhà ống, cửa hàng tầng trệt, dãy mái hiên và ngõ có sân chung. Tổ chức chợ
thành các cụm rau, trái cây, cá, đồ khô và quán ăn. Đặt rổ, thùng xốp,
bảng giá, xe hàng và đèn sát hoạt động tương ứng. Chọn biến thể nền từ
tọa độ thế giới để giữ cùng một hình ảnh khi tải lại. Rà soát tán cây,
chân tường và lối sau các công trình trước khi đặt mục tiêu khám phá.

### Bố cục đã triển khai

| Khu vực | Chi tiết mới |
|---|---|
| Khu phố | Nhà ống có lan can, cửa cuốn, bồn nước và quần áo phơi. Sân trà đá có bàn, ghế và vạch phấn. Hẻm hoa giấy có chậu cây, hộp thư và đèn. Quán phở gần đường ra chợ có mái bạt, nồi, bát và chỗ để xe đạp. |
| Chợ | Cụm rau dùng bạt xanh và sọt. Cụm trái cây dùng bạt cam. Hàng khô có bao, hũ và cân. Sạp cá có nền đá ẩm và khay cá. Khu ăn uống dùng nền gạch đỏ với lối trống giữa hai dãy bàn. Điểm bốc dỡ có kiện và xe đẩy. |
| Trường học và Công viên | Sân chờ phụ huynh lát gạch, có xe đạp và dấu phấn. Lối công viên dùng đá lát và cụm hoa gần đài phun. |
| Trung tâm và Bến xe | Nền quảng trường và hai cụm cà phê vỉa hè, đường đi bộ từ Chợ và khu gửi hàng ở Bến xe. |
| Cánh đồng, Ngoại ô và Bờ sông | Đường đất dẫn tới chòi nông cụ và xóm vườn. Sân Bờ sông dùng nền đá, ghế và chậu lau, nối về lối bờ kè và cầu gỗ. |

Generator `tools/generate_townscape.py` tạo atlas Source 8. Bảy nhóm vật
liệu có biến thể thưa. Bước chuẩn bị chunk chọn biến thể từ tọa độ thế
giới và đặt sáu tile chuyển vật liệu ở ba điểm nối hỗn hợp giữa đường
nhựa và lối lát. Tuyến Khu phố–Chợ dùng bố cục ngã ba của Phase 1.

Nhà ống mới dùng ô tường có va chạm. Đạo cụ lớn dùng va chạm ngắn quanh
chân và Y-sort. Mái bạt nằm ở đầu sạp để chừa lối phía trước quầy.
Đèn sử dụng vị trí ánh sáng đã hỗ trợ trong dữ liệu Region.

### Kiểm thử và ảnh trong game

**Phase 2 đã hoàn tất.** Gói 15 chunk khớp với dữ liệu nguồn. Mười bộ hồi
quy và bài chơi Q01–Q15 đều đạt trên Godot 4.7.2, gồm Chơi mới, Tiếp tục
và chuyển đổi bản lưu cũ. Lượt chạy streaming headless đi 100 lượt trong
655 giây mô phỏng, đạt 6–12 chunk hoạt động và 94,81 MiB bộ nhớ tĩnh
Godot ở đỉnh.

- Kiểm thử chunk đối chiếu atlas, lối nối, lớp minimap và va chạm chân
  đạo cụ. Bài kiểm thử streaming kiểm tra nền sân trà đá giữ đúng biến
  thể sau khi gỡ và nạp lại.
- Bài kiểm thử nhiệm vụ đi bộ vòng bàn trà, xuyên lối giữa khu ăn uống
  và chơi lại Q01–Q15. Bài kiểm thử mở rộng đi qua cả 12 điểm nối.
- Duyệt bố cục trong cửa sổ Godot 4.7.2 ở 640×360.
  [Sân chung khu phố](docs/images/san-chung-phase-2.png) ·
  [Sạp cá Chú Bảy](docs/images/sap-ca-phase-2.png).

## Phase 3 · Khám phá và tương tác

Đặt mốc nhận diện trên các tuyến chính và dùng ánh sáng, vật liệu, biển
hiệu hoặc chuyển động để gợi ý đường rẽ. Thử nghiệm mẩu chuyện trong hẻm,
lối tắt và điểm quan sát bằng sổ tay hiện có. Dùng E cho những hành động
có ích như đọc biển, ngồi nghỉ, quan sát hoặc mua hàng. Kiểm tra prompt
khi ở gần nhiều vật thể, giữa hai bên tường và giữa các trạng thái quest.

### Nội dung đã triển khai

- Hẻm Hoa Giấy có lối tắt đi bộ hai chiều sang Trung tâm, gần Quảng
  trường Bưu điện. Dải gạch nối hai phía hàng rào và biển ở hai đầu chỉ
  hướng đi. Đọc biển bằng **E** để ghi lối tắt vào sổ và hiện dấu trên bản đồ.
- Có 13 điểm khám phá ở cả 9 khu, gồm sân trà đá, sạp chợ, cổng trường,
  đài phun công viên, quầy gửi hàng bến xe và cầu gỗ bờ sông. Nhấn **K**
  để xem ghi chép và chọn **Đặt mốc** để tìm lại địa điểm trên bản đồ.
- Ghế sân chung hồi tối đa 20 năng lượng sau 10 phút trong game, dùng
  một lần mỗi ngày. Bàn trà bán trà đá với giá 3.000 đ, giữ khoản tiền
  ứng mua nước mắm của nhiệm vụ cũ.
- Lời nhắc **E** và hành động dùng chung bộ chọn mục tiêu. Cửa được ưu
  tiên khi đứng trong vùng vào cửa. Với các điểm còn lại, hệ thống xét
  khoảng cách, hướng nhìn, vật cản và bước nhiệm vụ đang làm. Bong bóng
  trên đầu NPC xuất hiện khi NPC là mục tiêu được chọn.
- Vị trí và nội dung điểm khám phá nằm trong `data/world/exploration.json`.
  Save v3 thêm hai trường tùy chọn dưới `life` cho các dấu tích và lần
  nghỉ gần nhất. Save cũ dùng giá trị mặc định cho hai trường này.

### Kiểm thử và ảnh trong game

**Phase 3 đã hoàn tất.** Godot 4.7.2 kiểm tra khớp gói 15 chunk và chạy
đạt 12 bộ kiểm thử. Bài khám phá kiểm tra vật cản, mục tiêu chồng lấn,
ưu tiên nhiệm vụ, cả hai chiều lối tắt, tiến độ sau Tiếp tục, hạn nghỉ
qua nửa đêm và số dư dành cho nhiệm vụ nước mắm. Các bài hồi quy bao
gồm 13 điểm nối, ba nhiệm vụ cũ, Q01–Q15 và chuyển đổi save cũ.

Lượt chạy streaming đi 100 lượt trong 655 giây mô phỏng, ghi nhận
6–12 chunk hoạt động, 811 node và 95,22 MiB bộ nhớ tĩnh Godot ở đỉnh.
Đã xem lối tắt, hộp tương tác và sổ tay trong cửa sổ Godot 640×360.
[Lối tắt Hẻm Hoa Giấy](docs/images/loi-tat-phase-3.png) ·
[Sổ tay khu phố](docs/images/so-tay-phase-3.png).

## Phase 4 · Không khí và sinh hoạt

Tận dụng đồng hồ, gió, mưa và lịch NPC để đặt ánh sáng, tiếng động,
phản chiếu và chuyển động theo thời điểm. Dùng bóng tiếp xúc cho vật thể
nhỏ và tập trung nguồn sáng thực tại cửa hàng, mái hiên và đèn phố.
Chợ nhộn nhịp vào sáng, hẻm và quán ăn có hoạt động riêng về tối.
Phối âm môi trường theo nơi chốn qua các bus hiện có.

### Nội dung đã triển khai

- Ánh sáng nền chuyển dần từ sáng sớm sang màu chiều và đêm. Đèn
  đường, cửa nhà, đèn lồng trong Hẻm Hoa Giấy và đèn quán có vùng
  chiếu và sắc độ riêng. Mỗi khung nhìn dùng tối đa 9 nguồn sáng.
- Mưa tạo giọt rơi từ mái bạt và gợn ở vũng nước. Nền ướt phản chiếu
  đèn gần đó rồi khô dần sau mưa. Bàn ghế và chậu cây ở các cụm sinh
  hoạt có bóng tiếp xúc. Gió đẩy hơi bếp, lá bay và làm đèn lồng đung đưa.
- Ba khách vãng lai đi giữa các sạp vào buổi sáng. Buổi tối, khu ăn
  uống có khách đi bộ, đèn bật và hơi bếp từ quầy. Khách đi trên lối
  đã kiểm tra va chạm và giảm hiện diện khi mưa lớn. Lịch của các
  NPC bán hàng và nhân vật nhiệm vụ được dùng cùng các hoạt cảnh mới.
- Âm thanh chuyển dần giữa phố, chợ, côn trùng buổi tối, bờ sông và
  mưa theo giờ, khu vực và thời tiết. Trong nhà còn nghe tiếng mưa nhỏ.
  Tất cả lớp môi trường đi qua bus `SFX` và dùng thanh âm lượng hiện có.
- Khai báo điểm sáng, bóng, mái bạt và tuyến người qua đường trong
  `data/world/atmosphere.json`. Asset khách và bốn vòng âm được tạo
  bằng `tools/generate_atmosphere_assets.py`. Hiệu ứng lấy lại trạng thái
  từ giờ và thời tiết đã lưu trong save v3.

### Kiểm thử và ảnh trong game

**Phase 4 đã hoàn tất.** 14 bộ kiểm thử tự động đạt trên Godot 4.7.2,
gồm Q01–Q15, save cũ, Tiếp tục khi trời mưa, phản chiếu, phối âm trong
nhà và các tuyến khách ở chợ. Gói 15 chunk đã được đối chiếu với dữ liệu
nguồn. Kiểm thử đi 100 lượt giữa Khu phố và Chợ trong 655 giây mô phỏng
ghi nhận 6–12 chunk hoạt động và các đỉnh đo được là 9 đèn, 3 lớp âm,
3 khách, 763 node và 96,28 MiB bộ nhớ tĩnh Godot.

Đã xem trực tiếp cảnh sáng, tối và mưa trong cửa sổ Godot ở 640×360.
[Chợ buổi sáng](docs/images/cho-sang-phase-4.png) ·
[Khu ăn uống buổi tối](docs/images/quan-an-toi-phase-4.png) ·
[Quán phở khi trời mưa](docs/images/pho-mua-phase-4.png).

Sau đợt duyệt Phase 4, đom đóm được bổ sung ở các khu có cây và mặt
nước. Khói bếp theo gió vào buổi sáng và tối. Xe đạp, xích lô và ô tô
chạy trên đường, còn xe đẩy hàng rong có hai lối đi bộ. Các mặt tiền
có tờ rơi, trong đó có mẫu **Khoan cắt bê tông**. Ánh đèn trong nhà
phủ đều toàn phòng. Bánh mì, phần bánh giao, nước mắm, trà đá và nước
mía dùng icon pixel art mới.

## Phase 5 · Giao diện và hoàn thiện

Tinh chỉnh HUD và minimap sau khi địa danh, nền đường và vật thể tương
tác đã ổn định. Duyệt khung hình vào ban ngày, ban đêm và lúc mưa.
Kiểm thử một chuyến đi qua các Region cùng save cũ, nhiệm vụ đang chạy,
đổi khu nhiều lần và quay lại vị trí đã khám phá. Ghi số node, chunk,
lượt vẽ và thời gian khung hình để so với bản trước khi phát hành.

### Nội dung đã triển khai

- Đồng hồ, biểu tượng sáng/đêm/mưa và ví nằm trên hàng trên cùng.
  Thanh năng lượng và phím mở sổ dùng các khung gọn. Mục tiêu nhiệm
  vụ giữ hai dòng ở 640×360. Lời nhắc **E** đo chiều rộng theo nội
  dung rồi căn giữa, kể cả với tên địa điểm tiếng Việt dài.
- Bản đồ lớn và minimap dùng cùng bộ ký hiệu cửa, lối nối, địa danh,
  nhiệm vụ và mốc. Khi điểm cần đến ở xa, mũi tên trên viền ưu tiên
  mốc đã đặt. Nếu chưa đặt mốc, nó chỉ hướng mục tiêu hiện hành.
- Minimap cập nhật tối đa 30 lần mỗi giây và ẩn khi cửa sổ tương tác
  khóa điều khiển. Bản đồ lớn ưu tiên tên khu ở toàn cảnh, tránh để
  tên địa danh đè lên nhau khi thu phóng.

### Kiểm thử, ảnh trong game và số đo

**Phase 5 đã hoàn tất.** 14 bộ kiểm thử đạt trên Godot 4.7.2 và gói
15 chunk khớp dữ liệu nguồn. Chuyến đi qua 13 điểm nối dùng save v2
có nhiệm vụ bánh mì đang chạy. Sau khi đi hai chiều, lưu và chọn
**Tiếp tục**, game khôi phục vị trí ở Bờ sông, mốc, cả 9 khu đã khám
phá, ổ bánh mì và tiến độ nhiệm vụ. Q01–Q15, các phiên bản save cũ
và các chi tiết sinh hoạt bổ sung đều qua hồi quy.

Hai lượt chạy cửa sổ ở 640×360 lấy 720 mẫu/lượt tại sáu điểm quan sát
với cùng giới hạn 60 FPS. Số đo dưới đây dùng Godot 4.7.2 và D3D12 trên
máy kiểm thử.

| Chỉ số | Trước Phase 5 | Sau Phase 5 |
|---|---:|---:|
| Khoảng cách khung hình trung vị | 16,61 ms | 16,57 ms |
| Khoảng cách khung hình p95 | 18,59 ms | 19,06 ms |
| Khoảng cách khung hình lớn nhất trong lượt đo | 36,14 ms | 58,91 ms |
| Lượt vẽ p95 | 1.275 | 1.273 |
| Số node ở đỉnh | 774 | 777 |
| Chunk hoạt động ở đỉnh | 13 | 13 |
| Bộ nhớ tĩnh Godot ở đỉnh | 113,34 MiB | 113,31 MiB |

Lượt chạy headless đi 100 lượt giữa Khu phố và Chợ trong 655 giây mô
phỏng, ghi nhận 451 lần nạp, 450 lần gỡ và 6–12 chunk hoạt động.

Ảnh chụp trực tiếp trong Godot gồm [HUD nhiệm vụ](docs/images/giao-dien-nhiem-vu-phase-5.png),
[Công viên về đêm](docs/images/giao-dien-dem-phase-5.png),
[quán phở khi mưa](docs/images/giao-dien-mua-phase-5.png) và
[bản đồ lớn](docs/images/ban-do-phase-5.png).
