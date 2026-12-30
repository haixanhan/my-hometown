# P10 · Một nơi nào đó rất quen

Đoạn mở đầu dài 67,5 giây, chưa tính hai lần đợi nhập liệu. Chạy từ menu, trước khi tạo cảnh gameplay. Không thay đổi giờ, năng lượng, vật phẩm, các dấu P7 hoặc lưu bút. Tiếp tục giữ nguyên vị trí và giờ đã lưu.

## Cách chơi

- Mở MainMenu.tscn trong Godot 4.7.2. Chọn **Chơi mới**. Nếu có bản lưu, xác nhận như trước. Esc, B hoặc nút **Bỏ qua** chuyển thẳng tới khu phố. Nếu đã gửi tên hoặc câu trả lời, game giữ lựa chọn đó.
- Trên xe, nhập tối đa 16 ký tự hoặc để trống. Xác nhận bằng Enter hoặc **Cất thẻ và đi tiếp**. Tay cầm có thể tiếp tục mà không nhập chữ. Tên hiện trên thẻ khi đến nơi và ở đầu Sổ sinh hoạt L.
- Chọn một trong ba tin nhắn bằng chuột hoặc phím hướng và nút xác nhận. Câu trả lời chỉ thay đổi mẩu đối thoại, lời dẫn và bản xem lại.
- **Xem lại mở đầu** ở menu dùng lựa chọn đã lưu. Xem lại không hỏi lại tên và tin nhắn, không tạo lượt chơi. Khi P7 đã hoàn thành cảnh gõ cửa, menu thêm dấu sao, hình hai bạn nhỏ quay mặt lại, tiếng gõ thứ ba và lời kết thay đổi. Chơi mới luôn dùng bản thường.

[Giấc mơ](../screenshots/intro/dream.png) · [Trên xe](../screenshots/intro/bus.png) · [Tin nhắn](../screenshots/intro/choice.png) · [Quán phở](../screenshots/intro/pho.png) · [Sân chung](../screenshots/intro/yard.png) · [Đầu ngõ](../screenshots/intro/named.png)

## Nội dung và kiểm tra

[IntroFilm](../../scripts/intro_film.gd) điều khiển thời gian, phụ đề và thao tác. [IntroArt](../../scripts/intro_art.gd) vẽ ngõ cũ, cửa kính xe nhiều lớp và các cảnh khu phố từ chín tấm ảnh động chụp trong game. [IntroSound](../../scripts/intro_sound.gd) phát nhạc riêng qua Music. Lời dẫn, giọng mẹ và âm thanh môi trường qua SFX. Nhạc menu tạm dừng trong phim.

Lồng tiếng Việt do Sound tạo là bản nháp. Cần nghe lại dấu thanh và phát âm trước khi phát hành. Hai bạn nhỏ dùng phụ đề và hiệu ứng. Các câu trả lời tùy chọn khác câu mặc định và tin nhắn cuối của mẹ hiện bằng chữ. Không cần thiết lập thêm node trong Editor.

Dùng một thư mục tạm mới có tiền tố `story-test-` cho cả APPDATA và MYHOMETOWN_STORY_TEST_ROOT. Mỗi lượt thử dùng thư mục riêng. Chạy `godot --headless --fixed-fps 60 --path . --script tests/intro_smoke.gd`. Kết quả mong đợi là `Outdoor world ready.` và `P10 smoke failures: 0`. Bỏ `--headless` và đặt `--resolution 640x360` để kiểm tra ảnh từng đoạn. Các trình thử SceneTree hiện có đi thẳng vào gameplay. Có thể thêm `-- --intro` để bật phim khi chạy bằng script.

[Trình chụp](../../tests/intro_capture.gd) yêu cầu hồ sơ cách ly và cửa sổ 640×360. Ảnh PNG đầu ra nằm trong hồ sơ thử. Kiểm tra ảnh trước khi cập nhật assets/intro. Nếu cần quay riêng từng góc, biến INTRO_SELECT nhận các tên phân cách bằng dấu phẩy, ví dụ `mai,bay,lan`.
