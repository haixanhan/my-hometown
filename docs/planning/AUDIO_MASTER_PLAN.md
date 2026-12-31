# Phố Nhà Mình · Cải tiến âm thanh

Mục tiêu là nghe được nhịp sống của từng địa điểm, nhận biết hành động và nghe rõ lời kể. Phạm vi hiện tại là mã nguồn dự án, chưa thay ZIP D10.

## Đo và nghe

[40 tệp nguồn](AUDIO_BASELINE.csv) gồm 23 câu thoại, 2 bản nhạc và 15 âm thanh khác. Giải mã bằng Godot 4.7.2 ở 44.100 Hz. Không tệp riêng nào có mẫu chạm toàn thang. Đầu và đuôi tệp được tính theo ngưỡng −40 dBFS. Các hiệu ứng tạo lúc chạy được rà riêng trong mã. Đã nghe mẫu thoại, mưa, chợ, sông, quán phở và một đoạn phối thử. Chưa nghe toàn bộ truyện trên thiết bị đích.

| Cảnh | RMS trước | RMS sau | Đỉnh sau |
|---|---:|---:|---:|
| Phố 08h | −26,1 | −32,1 | −20,7 |
| Chợ 08h | −24,9 | −29,1 | −16,3 |
| Chợ mưa lớn | −21,1 | −28,0 | −16,4 |
| Bờ sông 20h20 | −21,4 | −29,2 | −14,0 |
| Trong nhà | −26,1 | −45,8 | −34,2 |

Đơn vị dBFS. AudioEffectCapture trên Master, mặc định Music 80%, SFX 100%, chuyển cảnh 1,7 giây rồi lấy mẫu khoảng 4 giây. Các cảnh nối tiếp, nhạc nghỉ ngoài trời tại đoạn bờ sông. Đây là số đo nền, chưa gồm hội thoại hay các hiệu ứng đồng thời. RMS không thay thế đo độ lớn cảm nhận hoặc đánh giá bằng tai.

## Đã triển khai trong mã nguồn

- Tách Rain, Riverside và Voice về SFX. Giảm mưa 6 dB, sông 7 dB. Giữ hai thanh điều chỉnh hiện tại. Nhạc chủ đề 16 giây có khoảng nghỉ khi đi phố và nền nhỏ trong nhà. Menu được phục hồi khi thoát.
- Đi bộ 0,36 giây mỗi bước, chạy 0,24 giây, xen kẽ cao độ và lực. Tiếng chân chó tổng hợp riêng. Giảm tiếng mua hàng 5 dB.
- Phim mở đầu điều chỉnh cân bằng thoại và nhạc, giữ đồng bộ khi nhập tên hoặc trả lời. Quán phở lặp các lớp nền trực tiếp trên bản sao stream. Trống múa lân theo nhịp 0,32 hoặc 0,4 giây. Pháo hoa theo thời điểm nổ của hình ảnh.

## Vòng tiếp theo theo thứ tự ưu tiên

1. Nghe A/B có cân mức trên tai nghe và loa laptop. Chơi 15 phút, thử tên nhân vật, mọi nhánh tin nhắn, mưa trong nhà, cảnh tiệc và giảm hiệu ứng. Kiểm tra phụ đề không kết thúc trước lời, chỉnh Music và SFX về 0 riêng rẽ. Ghi điểm lặp, âm chói, âm bị che và lỗi chuyển cảnh. Bài chó đuổi từng trượt kiểm tra chọn mèo rồi đạt khi chạy lại, cần tái hiện với trạng thái sinh vật cố định.
2. Thay các nền khó phân biệt trước. Thu riêng tiếng nước vỗ bờ, mái tôn gặp mưa và chợ sáng, tách nền dài khỏi các sự kiện thưa. Thử nhận diện địa điểm khi giấu hình. Thu bước gạch, đất và sàn nhà, tiếng chó và đồ dùng quán. Giữ bản gốc và thông tin quyền dùng.
3. Thử nhạc gốc dài hơn theo thời điểm, kiểm tra chuyển đoạn và độ mệt khi chơi lâu. Làm phản hồi ngắn cho nhận nhiệm vụ, thao tác bị từ chối, câu cá và giao hàng. Tránh phát lặp khi giữ phím. Chỉ mở thêm thanh thoại hoặc môi trường khi có đánh giá và kiểm tra bố cục 640×360.
4. Trước phát hành, đo lại trên EXE với hiệu ứng chồng nhau, kiểm tra điểm nối, tắt âm, lưu cài đặt, tải lại và tiếng trống khi xem lại. Chỉ đóng gói bản mới sau khi nghe duyệt.

## Chạy lại

Đặt APPDATA tới thư mục tạm mới có tên bắt đầu bằng sound-test-. Chạy Godot 4.7.2 với `--headless --max-fps 60 --path . --script tests/audio_mix_smoke.gd`. Mong đợi `Mix failures: 0`. Chạy riêng atmosphere, intro, festival_party, dog_chase và pho với hồ sơ tạm theo từng bài.
