# Pixel Art cho Một Góc Phố Nhỏ

Bản [v3.0.0](https://github.com/cayden970207/nb3-pixel-character-craft/tree/v3.0.0) tại commit `519beae0b306bdc26e19b371b8ad16fd8456d641` được cài riêng ở `.agents/skills/nb3-pixel-character-craft/`. [SKILL.md](../.agents/skills/nb3-pixel-character-craft/SKILL.md) mô tả quy trình. [LICENSE](../.agents/skills/nb3-pixel-character-craft/LICENSE) ghi CC0 cho mannequin và mẫu trong `samples/`, MIT cho công cụ, viewer và tài liệu. Giữ thông báo giấy phép khi phân phối lại mã.

## Gọi trong Codex

Mở dự án ở thư mục chứa `project.godot`. Ở lượt tiếp theo, gõ `$nb3-pixel-character-craft` hoặc chọn tên này trong danh sách skill. Nếu danh sách chưa cập nhật, mở phiên mới tại gốc dự án.

> $nb3-pixel-character-craft Dùng topdown4, cozy_48. Đề xuất dáng cô bán hoa ở Hẻm Hoa Giấy dựa trên bảng màu dự án. Chỉ viết mô tả và chọn thẻ mẫu, chưa tạo ảnh.

**Chạy tại máy** được với ảnh có sẵn. Có thể xem mẫu, tạo khung dáng thú bốn chân, tách ảnh đúng bố cục, ổn định khung hình, lật hướng, ghép PNG và xuất JSON. Không cần API key.

**Tạo hình bằng AI** theo quy trình Nano Banana 3 cần dịch vụ tạo ảnh riêng và có thể mất phí. Các script không tự vẽ trang phục hay chuyển diện mạo lên từng tư thế. Có thể tự vẽ hoặc cung cấp ảnh đã chuẩn bị. Chỉ gửi ảnh ra ngoài và dùng tín dụng khi được phép. Không ghi khóa vào dự án.

## Môi trường và viewer

Chạy PowerShell từ gốc dự án. Môi trường trong `build/` có thể mất khi dọn bản dựng. Nếu cần tạo lại, dùng Python 3.11 và uv với hai lệnh sau. PyYAML phục vụ kiểm tra frontmatter.

```powershell
python -m venv --without-pip build/nb3-venv
uv pip install --python build/nb3-venv/Scripts/python.exe pillow==13.0.0 numpy==2.4.6 pyyaml==6.0.5
```

Đặt hai biến này mỗi khi mở PowerShell mới.

```powershell
$skill = ".agents/skills/nb3-pixel-character-craft"
$py = "build/nb3-venv/Scripts/python.exe"
& $py -B "$skill/tools/assemble_sheet.py" --help
& $py -B -m http.server 8899 --bind 127.0.0.1 --directory $skill
```

Mở [viewer tại máy](http://127.0.0.1:8899/viewer/). Dừng máy chủ bằng Ctrl+C trước khi chạy tiếp. Viewer tải các danh mục JSON qua HTTP.

## Nhân vật và animation

1. Chọn góc nhìn, tỉ lệ, ảnh tham chiếu và động tác. Với NPC trong phố, bắt đầu bằng `topdown4`, `cozy_48` và `starters/cozy_48/jp_urban_nb3_card.png`. Đối chiếu [bảng màu](graphics/character_palette.md). Ghi rõ dáng, màu áo và phụ kiện để nhận ra nhân vật khi quay lưng.
2. Dùng thư mục làm việc riêng cho từng nhân vật và động tác, chẳng hạn `pixel_chars/co_ban_hoa/walk/` với ba thư mục con `raw`, `strips`, `out`. Giữ thư mục skill nguyên vẹn. Với ảnh AI, dùng mẫu A1 và B0 trong [hướng dẫn prompt](../.agents/skills/nb3-pixel-character-craft/references/prompt-templates.md).
3. Chốt ảnh gốc (ref1). Thử hướng xuống S với thẻ `mannequins/cozy_48/topdown4/cards/ref2_walk_S_2x4.png` (ref2). Kiểm tra 8 tư thế, chân chạm đất, viền và độ ổn định của đầu trước khi làm E và N. Công cụ lật E thành W, nên kiểm tra túi đeo và chữ trên áo.
4. Lặp riêng cho `idle` và `run` với thẻ tương ứng. Các cử chỉ như chào, trò chuyện hoặc vẫy tay có mẫu riêng trong `mannequins/actions/` theo `studio_64`.

## Xuất sprite sheet

Thử trước bằng dữ liệu đi kèm. Mỗi lần chạy ghi vào một thư mục tạm mới.

```powershell
$tmp = New-Item -ItemType Directory -Path (Join-Path $env:TEMP ([guid]::NewGuid().ToString()))
& $py -B "$skill/tools/assemble_sheet.py" --perspective topdown4 --archetype cozy_48 --input-dir "$skill/samples/topdown4" --prefix jp_urban_cozy_48 --output "$tmp/walk.png" --emit-meta
```

Kết quả gồm `walk.png` 384×192 và `walk.meta.json` với 8 cột, 4 hàng S/E/N/W, 10 hình/giây. Với ảnh riêng, chuẩn bị ba thẻ 2×4 theo mẫu tại `raw/hoa_S_2x4.png`, `raw/hoa_E_2x4.png`, `raw/hoa_N_2x4.png`. Chạy khi thư mục đầu ra còn trống.

```powershell
$job = "pixel_chars/co_ban_hoa/walk"
New-Item -ItemType Directory -Path "$job/strips","$job/out" -ErrorAction Stop
foreach ($dir in "S","E","N") {
    & $py -B "$skill/tools/extract_nb3_strip.py" --input "$job/raw/hoa_${dir}_2x4.png" --archetype cozy_48 --layout 2x4 --output "$job/strips/hoa_${dir}_2x4.png"
    if ($LASTEXITCODE) { throw "Lỗi tách hướng $dir" }
}
& $py -B "$skill/tools/assemble_sheet.py" --perspective topdown4 --archetype cozy_48 --input-dir "$job/strips" --prefix hoa --output "$job/out/walk.png" --emit-meta
```

## Thú cưng

Chọn `quad_iso8` và `quad_pet_64`. Có bốn dáng gốc `cat_chibi`, `dog_shiba`, `teacup_piggy`, `fox_spirit`. Xem dáng mèo ở `mannequins/quad_pet_64/cat_chibi/iso8/`. Khi cần chỉnh tỉ lệ, dùng `build_quad_mannequins.py --help` và chỉ định thư mục riêng như sau.

```powershell
& $py -B "$skill/tools/build_quad_mannequins.py" --preset cat_chibi --name meo_ngo --out-dir pixel_chars/meo_ngo/rig
```

Đây là khung dáng. Chuẩn bị ảnh có màu theo phần Path C trong SKILL.md, thử SE trước, sau đó S, E, NE, N. Tách với `--archetype quad_pet_64`, ghép với `--perspective quad_iso8 --archetype quad_pet_64`. Kiểm tra thứ tự hàng trong JSON trước khi chọn bốn hướng chính cho game.

## Godot 4.7

- [Cảnh gameplay](../scenes/neighborhood_gameplay.tscn) dùng AnimatedSprite2D và [SpriteFrames của người chơi](../assets/characters/residents/player_frames.tres). Xem [trình tạo cư dân](../tools/generate_residents.py) trước khi tích hợp. Ô hiện tại là 40×40. Mẫu 48×48 cần căn lại chân và chỉnh pixel theo ô đích hoặc dùng SpriteFrames riêng.
- Với bản thử, nhập PNG ở đường dẫn mới, dùng lọc Nearest, tắt mipmap. Tạo SpriteFrames riêng trong Godot, chọn Add frames from a Sprite Sheet, chia 8 cột × 4 hàng cho mẫu trên. Gán S → walk_down, E → walk_right, N → walk_up, W → walk_left. Tạo idle từ sheet riêng. JSON là thông tin tham chiếu.
- Atlas người chơi hiện có 2 khung idle và 6 khung walk mỗi hướng theo thứ tự xuống, trái, phải, lên. Tránh thay PNG trực tiếp. Xem thử ở 640×360 trong cảnh tách biệt, kiểm tra gốc chân và kích thước so với ô bản đồ 32×32. Không cần chỉnh scene hay autoload để dùng skill.

## Cập nhật và gỡ

- Kiểm tra [tag](https://github.com/cayden970207/nb3-pixel-character-craft/tags), SHA, LICENSE và thay đổi script. Kiểm tra Git và sao lưu chỉnh sửa riêng. Yêu cầu Codex dùng skill-installer tải ZIP theo SHA vào thư mục tạm, kiểm tra YAML, CLI và mẫu trên rồi thay bản cũ. Cập nhật commit và computedHash theo định dạng v2 của `skills-lock.json`, đồng thời sửa phiên bản trong tài liệu này.
- Khi gỡ, sao lưu công việc riêng rồi xóa đúng thư mục skill, mục tương ứng trong `skills-lock.json` và đoạn ưu tiên trong `AGENTS.md`. Có thể bỏ `build/nb3-venv` và tài liệu này nếu không dùng nữa. Mở phiên Codex mới. Giữ nguyên tài nguyên game và các skill khác.
