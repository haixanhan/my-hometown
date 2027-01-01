# Chia sẻ Phố Nhà Mình trên Windows

## Phát hành bản tiếp theo

Xem [trang tải](https://haixanhan.github.io/my-hometown/) và [kênh đã ký](https://haixanhan.github.io/my-hometown/channel.json) để biết bản hiện hành. Các bước D10 bên dưới là tài liệu cũ. Launcher tự tải bản mới khi mở nếu bật cập nhật và kết nối được kênh. Người dùng ZIP độc lập cần tải lại hoặc cài launcher.

Trên máy Windows giữ khóa ký, dùng nhánh main sạch đã push, Godot 4.7.2 console, Python có Pillow và Git Credential Manager. Lệnh sau thực hiện phát hành thật, bao gồm tạo commit và đẩy GitHub. Thay đường dẫn Godot và nội dung thông báo trước khi chạy.

```powershell
rtk proxy python -X utf8 -B tools/ship_beta.py --godot "C:\duong-dan\godot_console.exe" --notes "Mô tả các thay đổi cho người chơi"
```

Lệnh tăng phiên bản, export, chạy năm bài kiểm thử và kiểm tra EXE, tạo ZIP, ký trên máy, đẩy main, kiểm tra nâng cấp từ D10 và khôi phục. Sau khi tải lại ZIP từ Releases và đối chiếu SHA-256, công cụ đẩy đồng thời release và d10-landing. Không chạy lại lệnh tăng phiên bản nếu bước công bố lỗi. Khi đã có commit trên main, kiểm tra nguyên nhân rồi dùng `tools/publish_beta.py <thư-mục-build> --notes "Nội dung"` với đúng ZIP và channel.json. Không thay ZIP đã công bố. Push main thông thường không kích hoạt phát hành.

Nút tải chính trên [trang giới thiệu](https://haixanhan.github.io/my-hometown/) tải [Góc phố nhỏ 1.0 beta](https://github.com/haixanhan/my-hometown/releases/download/launcher-v1.0-beta/GocPhoNho-Setup.exe). Bộ cài thử nghiệm chưa ký Windows. Chọn Cài đặt trong launcher để tải game D10. Các hướng dẫn ZIP dưới đây dành cho phương án dự phòng.

## Bản D10 đã đăng

- [Trang giới thiệu cho người chơi](https://haixanhan.github.io/my-hometown/)
- [Tải ZIP Windows 64-bit](https://github.com/haixanhan/my-hometown/releases/download/d10-beta/PhoNhaMinh-D10-Windows.zip)
- [GitHub Release](https://github.com/haixanhan/my-hometown/releases/tag/d10-beta)

GitHub Pages lấy nội dung ở thư mục gốc nhánh `d10-landing`. Bản sao trong dự án nằm ở `landing/`. Khi cập nhật trang, đưa `index.html` và `pho.png` lên nhánh đó. Bản D10 hiện có đã được kiểm tra bằng cách tải xuống không đăng nhập và so khớp SHA-256.

## Quy trình đăng bản mới (ví dụ D10)

1. Kiểm tra quyền truy cập kho. Nếu kho riêng tư và người chơi chưa có quyền đọc, dùng Google Drive với quyền xem dành cho người được mời hoặc một kho công khai riêng chỉ chứa bản phát hành. Giữ nguyên quyền riêng tư của mã nguồn.
2. Mở [tạo GitHub Release](https://github.com/haixanhan/my-hometown/releases/new). Tạo tag `d10-beta` tại commit tương ứng với bản dựng. Đặt tên **Phố Nhà Mình · D10 Windows**.
3. Đính kèm `build/playtest/PhoNhaMinh-D10-Windows.zip`. Chọn **Set as a pre-release** rồi **Publish release**. Tệp đính kèm không cần commit vào Git. Không tải lên gói Observer, bản lưu hay nhật ký.
4. Thử [đường dẫn tải D10](https://github.com/haixanhan/my-hometown/releases/download/d10-beta/PhoNhaMinh-D10-Windows.zip) bằng tài khoản có cùng quyền với người chơi. Đường dẫn chỉ hoạt động sau khi đăng đúng tag và tên ZIP. Nếu dùng Drive, gửi liên kết chia sẻ của tệp ZIP.

## Tin nhắn cho người chơi

Mời bạn chơi thử Phố Nhà Mình trên Windows 64-bit. Tải ZIP, giải nén toàn bộ rồi mở PhoNhaMinh.exe. Giữ PhoNhaMinh.pck cùng thư mục với EXE. Kiểm tra nhãn D10 ở góc dưới bên phải. Bạn cứ chơi tự nhiên trong 15 phút đầu. Nếu gặp lỗi, hãy ghi lại thao tác và điều xảy ra. Cảm ơn bạn!

## Bản tiếp theo

Đổi tag và tên ZIP theo phiên bản. Luôn dùng EXE và PCK từ cùng lần xuất. Nếu muốn quản lý hai tệp rời bằng Git, đặt đúng tên `PhoNhaMinh.exe` và `PhoNhaMinh.pck` trong `build/playtest/`. Để gửi một liên kết, dùng ZIP.
