# Chỉ đạo mỹ thuật của Phố Nhà Mình

Phố Nhà Mình là game nhập vai đời sống ở một thị trấn Việt Nam hiện đại. Nhịp chơi bắt đầu bằng đi bộ qua khu phố, gặp cư dân, mua bán và nhận những việc nhỏ rồi mở rộng sang chợ và các vùng liền kề. Môi trường phải giúp người chơi tìm địa điểm qua mái, vỉa hè, vật liệu và sinh hoạt thường ngày.

## Ngôn ngữ hình ảnh

| Quy tắc | Cách áp dụng |
|---|---|
| Tỷ lệ | Camera 2D từ trên xuống với mặt đứng nhìn được. Khung gốc 640×360, tile 32×32, nhà ống thường 96×96. Giữ pivot, tỷ lệ người và zoom của từng scene, gồm camera nội thất 2×. |
| Hình khối | Nhà có mái bậc hoặc mái nghiêng, thân đứng và chân tường tách rõ. Tán bàng rộng thành tầng, cây ăn quả đứng hơn, đa xòe với rễ nổi. Bụi thấp, cỏ và lau dùng các dáng lá khác nhau. |
| Màu | Than xanh dịu cho nhựa, đất vàng nâu và xanh rêu cho sân vườn, đất nung cho khu ăn và sân trường, xanh ngọc xám cho nước và nền ẩm. Chừa màu vàng sáng cho đèn, sơn và biển hướng dẫn. |
| Vật liệu | Ngói có mạch ngang, tôn có sống dọc, gạch có mạch vữa, gỗ có thớ và đinh. Vật liệu già đi ở chân tường, rãnh và mép đường, nơi có lý do tích tụ bụi hoặc rêu. |
| Ánh sáng | Nét sáng ở mép trên và phía trái, bóng tiếp xúc lệch sang phải và xuống dưới. Buổi sáng đủ sáng để phân biệt người với mặt đường. Ban đêm giữ nền lam xám, ánh đèn ấm tập trung ở chỗ có hoạt động. |
| Phân cấp | Nhân vật, biển, vật thể tương tác và lối đi đọc trước. Chi tiết nền mờ hơn viền đạo cụ. Giữ sân trống nơi tập trung và hành lang giữa các quầy. |
| Chuyển động | Vải chùng, cụm lá nổi và gợn nước dịch vài pixel. Thời điểm và tốc độ lệch theo tọa độ. Dùng lại mưa, khói, đom đóm, đàn chim và giao thông đã có. |

Màu đại diện của vật liệu ngoài trời gồm nhựa `#48545D`, vỉa hè `#BDAC92`, ngói `#A2563E`, lá `#718752`, nước `#426F71` và viền `#3D4B44`. Đây là màu gốc của asset. Ánh sáng thời gian và thời tiết điều chỉnh màu hiển thị trong game.

## Bố cục và điểm nhìn

| Khu vực | Khối chính | Cụm vật dụng và bề mặt |
|---|---|---|
| Khu phố | Dãy nhà ống, tiệm bánh, cửa hàng đầu ngõ, quán phở | Bậc gạch, rãnh nước, vết trám, lá tụ ven hè, mảng cỏ sát hàng rào |
| Chợ | Dãy bạt theo nhóm hàng và khoảng đi bộ giữa quầy | Cờ ngắn, gạch ẩm họa tiết nhỏ, dấu đẩy hàng, bóng chân quầy |
| Trường học | Mái ngói, chân bậc và sân thể dục | Ô nhảy lò cò vẽ phấn, cây và đá ở ngoài khu chờ |
| Công viên | Đài phun và lối vòng | Đá viền, hoa thấp thành cụm, dấu lát quanh sân và khoảng nghỉ ngoài đường |
| Trung tâm | Quảng trường gạch đỏ, dãy quán và bưu điện | Dấu lát ở sân, bậc đá và các cụm cây sát ghế |
| Bến xe | Hai mái chờ và một dải đón xe mở | Số ô đón khách, rãnh thoát, ghế gỗ và bảng lịch dưới mái |
| Cánh đồng | Ruộng theo khoảnh và lối tới chòi nông cụ | Hàng lúa, dấu bánh trên đất, cỏ và sỏi trên bờ |
| Ngoại ô | Xóm vườn, cây đa, cầu gỗ và bãi trâu bò | Rễ, cỏ mép bờ, hoa thưa, đất nén ở đường xuống cầu |
| Bờ sông | Mặt nước rộng, bậc xuống bờ và cầu ngắm | Ván có vân, cụm lá nổi, gợn ngắn và đá chân kè |
| Nhà và tạp hóa | Phòng ấm với chiếu, quầy hàng có gạch đá mài | Khay trà, đồ dùng cá nhân, chai lọ có hình dáng và vị trí riêng |

Khi duyệt ảnh, xem cả buổi sáng, mưa tối và góc dưới HUD. Đánh giá vật liệu ở zoom thực tế, ưu tiên giữ viền pixel nguyên và tránh hoa văn bắt chước biểu tượng nhiệm vụ.
