# Góc phố nhỏ · Đề xuất launcher Windows

**Đã duyệt và triển khai bản Windows nội bộ.** [Hướng dẫn và kiểm thử](../../launcher/README.md) · [Bản phác thảo](../ui/launcher/index.html). Góc phố nhỏ đã có L1–L4. Bản thử nghiệm chưa ký Windows được phép phát hành kèm cảnh báo. Còn chờ chứng thư và kiểm tra máy sạch cho bản chính thức. Tên Game Tết vẫn là tạm.

## Người chơi sẽ thấy gì?

- Mở launcher lần đầu sẽ thấy Phố Nhà Mình đang được chọn, dung lượng tải, nút Cài đặt và bốn ô Coming soon. Ô thứ hai dùng bánh chưng, bao lì xì và hoa mai. Ba ô còn lại dùng biểu tượng khóa. Các ô chưa ra mắt không có đường dẫn, không nhận bấm hay focus.
- Chọn Cài đặt để xem vị trí, dung lượng trống cần có sau giải nén và xác nhận. Hiển thị tiến độ, tạm dừng, tiếp tục và hủy. Khi xong, đổi nút thành Chơi ngay. Game mở ở menu hiện có để người chơi chọn Chơi mới hoặc Tiếp tục.
- Kiểm tra bản mới khi mở launcher, mỗi 30 phút khi còn mở và trước khi chơi nếu kết quả đã cũ. Không tự chạy nền khi đóng. Mặc định tải tự động, có tùy chọn chỉ thông báo. Nếu game đang chạy, chờ thoát mới chuyển phiên bản.
- Khi mất mạng, cho mở bản đã cài. Nếu chưa có game, hiển thị Thử lại. Khi cập nhật lỗi, cho thử lại hoặc chơi bản cũ. Không tự mở game sau cập nhật.
- Bố cục tham chiếu 1280×900. Ở cửa sổ hẹp, ảnh chuyển lên trên và thư viện xuống hàng. Phím Tab chỉ đi qua thao tác khả dụng, Enter xác nhận, Esc đóng hộp thoại. Thanh chọn trạng thái dưới cùng chỉ dùng để duyệt phác thảo.

## Lộ trình đề xuất

| Giai đoạn | Công việc | Điều kiện nghiệm thu |
|---|---|---|
| L1 · Khung launcher | Ứng dụng Windows x64 độc lập, đề xuất C# WPF, bộ cài theo tài khoản người dùng. Bố cục theo mẫu, danh mục 5 game từ dữ liệu riêng. | Cài được trên máy sạch không cần cài Godot. Chỉ Phố Nhà Mình mở được. Kiểm tra tỷ lệ hiển thị 100–150%. |
| L2 · Cài và mở D10 | Dùng [gói đã phát hành](https://github.com/haixanhan/my-hometown/releases/download/d10-beta/PhoNhaMinh-D10-Windows.zip). Cho chọn thư mục và nhận diện bản giải nén cũ nếu đúng cặp EXE/PCK. | Tải, kiểm tra, giải nén, mở, đóng rồi Tiếp tục. Không ghi đè thư mục người chơi tự tải. Không mở hai phiên cùng lúc. |
| L3 · Tự cập nhật | Tạo danh mục bản phát hành có chữ ký theo từng game và kênh. Tải vào vùng tạm, kiểm tra rồi chuyển phiên bản. | Thử D10 sang bản thử nội bộ có số cao hơn. Mất mạng, tắt launcher, đầy đĩa hoặc sai chữ ký vẫn mở lại được D10. |
| L4 · Khôi phục | Thêm Sửa cài đặt, Gỡ game, thông báo lỗi và nhật ký cục bộ. Tách dữ liệu lưu khỏi thư mục cài. | Mất PCK có thể sửa. Gỡ và cài lại không mất tiến trình. Chạy ngoại tuyến được. |
| L5 · Phát hành | Ký bộ cài, thử trên máy Windows sạch, chuẩn bị bản tải riêng cho launcher. Chỉ đổi trang tải khi được duyệt. | Cài mới và nâng cấp từ D10 đều đạt. Giữ liên kết ZIP trực tiếp dự phòng. |

## Quy tắc phát hành

1. D10 hiện là pre-release. Dùng kênh thử nghiệm riêng, không dựa vào tên tag mới nhất của toàn kho. Mỗi bản có mã game, số thứ tự tăng dần, phiên bản hiển thị, kênh, URL, kích thước, SHA-256 và phiên bản launcher tối thiểu. Chỉ công bố danh mục sau khi ZIP đã tải thử thành công. Không đặt token GitHub hay khóa ký riêng trong ứng dụng.
2. Kiểm tra chữ ký danh mục bằng khóa công khai tích hợp. Chỉ nhận nguồn HTTPS đã cho phép. Xác minh kích thước và SHA-256 trước khi giải nén. Giới hạn dung lượng giải nén, loại đường dẫn thoát thư mục và liên kết. Chỉ chạy đúng tệp đã định nghĩa cho game. Khi máy chủ không hỗ trợ tải tiếp, tải lại gói.
3. Mỗi bản ở một thư mục riêng. Chỉ chuyển con trỏ bản hoạt động khi đủ tệp và game đã thoát. Giữ một bản tốt gần nhất. Nếu khởi động lỗi, cho khôi phục. Kiểm tra tương thích save và sao lưu trước mọi chuyển đổi định dạng. Không tự hạ phiên bản dữ liệu.
4. D10 dùng hồ sơ MyHomeTown-Beta10, bản thường dùng MyHomeTown. Giữ tách biệt. Không đồng bộ đám mây hoặc tự chuyển tiến trình giữa hai kênh. Việc tự nâng cấp chính launcher là phạm vi riêng.
5. Khi game Tết sẵn sàng, thêm gói và cấu hình phát hành riêng, bật đúng ô thứ hai. Dữ liệu game, vị trí cài và phiên bản độc lập với Phố Nhà Mình.

## Phạm vi đã duyệt

Tên Góc phố nhỏ, bố cục một game nổi bật và năm ô thư viện, hình đại diện tạm của game Tết, cùng chế độ tự cập nhật khi launcher mở. Chưa cần chốt tên ba game còn lại.
