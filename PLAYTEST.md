# Chia sẻ Phố Nhà Mình trên Windows

## Đăng bản D10

1. Kiểm tra quyền truy cập kho. Nếu kho riêng tư và người chơi chưa có quyền đọc, dùng Google Drive với quyền xem dành cho người được mời hoặc một kho công khai riêng chỉ chứa bản phát hành. Giữ nguyên quyền riêng tư của mã nguồn.
2. Mở [tạo GitHub Release](https://github.com/haixanhan/my-hometown/releases/new). Tạo tag `d10-beta` tại commit tương ứng với bản dựng. Đặt tên **Phố Nhà Mình · D10 Windows**.
3. Đính kèm `build/playtest/PhoNhaMinh-D10-Windows.zip`. Chọn **Set as a pre-release** rồi **Publish release**. Tệp đính kèm không cần commit vào Git. Không tải lên gói Observer, bản lưu hay nhật ký.
4. Thử [đường dẫn tải D10](https://github.com/haixanhan/my-hometown/releases/download/d10-beta/PhoNhaMinh-D10-Windows.zip) bằng tài khoản có cùng quyền với người chơi. Đường dẫn chỉ hoạt động sau khi đăng đúng tag và tên ZIP. Nếu dùng Drive, gửi liên kết chia sẻ của tệp ZIP.

## Tin nhắn cho người chơi

Mời bạn chơi thử Phố Nhà Mình trên Windows 64-bit. Tải ZIP, giải nén toàn bộ rồi mở PhoNhaMinh.exe. Giữ PhoNhaMinh.pck cùng thư mục với EXE. Kiểm tra nhãn D10 ở góc dưới bên phải. Bạn cứ chơi tự nhiên trong 15 phút đầu. Nếu gặp lỗi, hãy ghi lại thao tác và điều xảy ra. Cảm ơn bạn!

## Bản tiếp theo

Đổi tag và tên ZIP theo phiên bản. Luôn dùng EXE và PCK từ cùng lần xuất. Nếu muốn quản lý hai tệp rời bằng Git, đặt đúng tên `PhoNhaMinh.exe` và `PhoNhaMinh.pck` trong `build/playtest/`. Để gửi một liên kết, dùng ZIP.
