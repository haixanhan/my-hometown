# Góc phố nhỏ 1.0 · Bản nội bộ

Bộ cài nằm trong [build/GocChoi](../build/GocChoi/). Bản thử nghiệm công khai chưa ký Authenticode. Giữ ZIP D10 dự phòng. [Ảnh cài mới](../build/GocChoi/preview.png) · [Đã cài](../build/GocChoi/installed.png).

## Thử trên Windows 64-bit có .NET Framework 4.8

1. Chạy `GocPhoNho-Setup.exe` từ thư mục build. Xác nhận để sao chép launcher vào `%LOCALAPPDATA%\GocChoi` và tạo lối tắt trên Desktop và trong Start cho tài khoản hiện tại. Không cần mở Godot hay cài SDK. Windows có thể cảnh báo về nhà phát hành chưa xác định.
2. Chọn Cài đặt, chọn thư mục cha và xác nhận. Launcher tải ZIP D10 gốc từ GitHub, kiểm tra rồi cài vào thư mục con PhoNhaMinh. Hoặc chọn **Quản lý → Nhập bản D10 có sẵn**, trỏ tới thư mục đã giải nén của bản thử. Launcher sao chép đúng hai tệp EXE và PCK sau khi kiểm tra, giữ nguyên thư mục nguồn.
3. Chọn Chơi ngay để vào menu D10. D10 dùng hồ sơ `MyHomeTown-Beta10` hiện có. Khi game chạy, launcher khóa cài đặt. Menu Quản lý có kiểm tra cập nhật, mở thư mục, sửa và gỡ game. Sau khi cập nhật có thêm khôi phục, thao tác này tắt tự động cập nhật để tránh nâng cấp lại ngay.
4. Gỡ game trước khi gỡ launcher nếu muốn xóa tệp đã cài. Thoát launcher và xóa lối tắt Góc phố nhỏ trên Desktop và trong Start và thư mục riêng của launcher nếu không cần nữa. Thư mục cài game tùy chọn nằm ngoài launcher cần được quản lý riêng. Không xóa dữ liệu Godot.

## Danh mục cập nhật

Ứng dụng kiểm tra kênh khi mở, mỗi 30 phút khi còn chạy và sau khi game đóng. Khi mất mạng vẫn có thể mở bản đã cài. Bỏ chọn **Tự động cập nhật** để tự quyết định khi nào tải. Đóng launcher sẽ ngừng kiểm tra. Không có dịch vụ chạy nền. Tự cập nhật áp dụng cho game, không thay thế launcher.

Kênh cập nhật tại `https://haixanhan.github.io/my-hometown/channel.json`. Trước khi công bố kênh, thông báo dùng danh mục lưu sẵn là bình thường. Launcher có sẵn danh mục D10 đã ký. ZIP D10 gốc khoảng 46,4 MB. Tệp tải dở trong thư mục launcher có đuôi .part. Khôi phục phiên bản không chuyển đổi save. Chỉ đưa bản tương thích cùng hồ sơ beta lên kênh này.

## Biên dịch và kiểm thử

Từ thư mục gốc dùng PowerShell trên máy của người phát hành.

```powershell
.\launcher\build.ps1 -Test
.\launcher\build.ps1 -Test -Online
```

Lệnh đầu tạo bộ cài **chưa ký Windows** và chạy kiểm thử trong thư mục gocchoi-test riêng. Lệnh sau còn tải tiếp ZIP công khai từ 1 MB đầu. Kết quả mong đợi là `Launcher tests failures: 0`. Bài nâng cấp WPF dùng số phiên bản giả lập và khóa tạm, với nội dung ZIP D10 như cũ. Không tạo bản game D11 thật. Các bài test không cài vào Start thật.

`publisher.xml` chỉ chứa khóa công khai. Khóa riêng RSA của kênh đã tạo trong kho khóa Windows của người dùng hiện tại, tên GocChoi.Publisher.v1, không cho xuất. Không dùng lại -Init. Nếu mất khóa phải phát hành launcher mới tin cậy khóa thay thế. Khóa này khác với chứng thư ký phần mềm Windows. Để biên dịch trên máy khác không có khóa, bỏ qua ký danh mục bằng -BuildOnly.

## Sau khi có chứng thư Windows

- Chạy kiểm thử trước, cài Windows SDK và bảo đảm signtool.exe nằm trong PATH. Dùng chứng thư Code Signing trong CurrentUser\My và địa chỉ timestamp HTTPS do nhà cung cấp chỉ định.
- Chạy ` .\launcher\prepare-release.ps1 -Thumbprint <mã-chứng-thư> -TimestampUrl <địa-chỉ>`. Script tạo bản sao riêng, ký, kiểm tra tên chứng thư theo thumbprint và dấu thời gian. Chưa thử bước ký thật. Không đăng bản chưa xác minh.
- Thử bộ cài đã ký trên máy Windows sạch và DPI 100–150%. Sau khi được phép phát hành, đưa channel.json vào gốc nhánh d10-landing, xác minh tải kênh thật, đăng bộ cài đã ký trên GitHub Releases rồi cập nhật nút trên trang giới thiệu. Giữ link ZIP D10.
- Đối với bản game tiếp theo, xuất ZIP với đúng PhoNhaMinh.exe, PhoNhaMinh.pck và tùy chọn DOC-TRUOC.txt. Ví dụ sau khi đã kiểm tra gói tương thích, chạy ` .\launcher\build.ps1 -CatalogOnly -Zip C:\Releases\PhoNhaMinh-D11-Windows.zip -Tag d11-beta -Sequence 11 -Version D11`. Tăng số thứ tự mỗi lần. Kiểm tra ZIP tại URL trên GitHub trước khi cập nhật channel.json. Không tự đăng qua script.
