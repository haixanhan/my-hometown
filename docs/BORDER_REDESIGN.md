# BORDER_REDESIGN.md · Thiết kế lại ranh giới khu vực

## Bước 0 · Chuẩn bị
- Đã sao lưu các file sắp sửa vào `backup_truoc_khi_doi_bien_gioi/`.
- Skill đã cài: `godot-gdscript`, `godot-tilemap`, `create-game-assets` (đọc SKILL.md).
- Skill liên quan đã nạp: godot-gdscript (GDScript 4.7), godot-tilemap (TileMapLayer/TileSet), create-game-assets (pixel atlas), game-ui-ux (bản đồ/minimap), level-design (ranh giới đi được).
- File md định hướng đã đọc: WORLD_EXPANSION.md, WORLD_DATA_FORMAT.md, vietnam_neighborhood_atlas_map.md, WORLD_MAP.md, GRAPHICS_OVERHAUL_MASTER_PLAN.md.

## Bước 1 · Khảo sát ranh giới hiện tại

| # | Ranh giới | Hai khu | Tọa độ thế giới (edge) | Chiều dài | Hình thức hiện tại |
|---|-----------|---------|------------------------|-----------|--------------------|
| 1 | neighborhood ↔ cho | Khu phố ↔ Chợ | x=48, y=6–9 | 4 cell | Đường thẳng dọc, Oberfläche lát |
| 2 | truong_hoc ↔ neighborhood | Trường ↔ Khu phố | x=0, y=6–9 | 4 cell | Đường thẳng dọc |
| 3 | ngoai_o ↔ neighborhood | Ngoại ô ↔ Khu phố | y=0, x=19–22 | 4 cell | Đường thẳng ngang |
| 4 | neighborhood ↔ trung_tam | Khu phố ↔ Trung tâm | y=32, x=5–8 | 4 cell | Đường chính thẳng ngang |
| 5 | canh_dong ↔ truong_hoc | Cánh đồng ↔ Trường | y=0, x=-25–-21 | 4 cell | Đường thẳng ngang |
| 6 | truong_hoc ↔ cong_vien | Trường ↔ Công viên | y=32, x=-15–-11 | 4 cell | Đường thẳng ngang |
| 7 | canh_dong ↔ ngoai_o | Cánh đồng ↔ Ngoại ô | x=0, y=-13–-9 | 4 cell | Đường thẳng dọc |
| 8 | ngoai_o ↔ bo_song | Ngoại ô ↔ Bờ sông | x=48, y=-15–-11 | 4 cell | Đường thẳng dọc |
| 9 | bo_song ↔ cho | Bờ sông ↔ Chợ | y=-3, x=56–59 | 4 cell | Đường thẳng ngang |
| 10 | cho ↔ ben_xe | Chợ ↔ Bến xe | y=25, x=84–87 | 4 cell | Đường thẳng ngang |
| 11 | cong_vien ↔ trung_tam | Công viên ↔ Trung tâm | y=42, x=0–3 | 4 cell | Đường thẳng ngang |
| 12 | trung_tam ↔ ben_xe | Trung tâm ↔ Bến xe | x=48, y=43–46 | 4 cell | Đường thẳng dọc |
| 13 | neighborhood ↔ trung_tam (unchartered) | Khu phố ↔ Trung tâm | y=32, x=34–35 | 2 cell | Lối hẻm thẳng ngang |

Điểm nối hợp lệ (cổng, spawn, marker, NPC gần ranh giới): tutti seam đều có 1–2 ô đi được tại chính vị trí edge hiện tại. Không tạo điểm nối mới, không xóa điểm nối cũ.

Tile/asset có sẵn dùng lại: Source 7 (nước, bờ kè, cây cầu gỗ, réed, cỏ), Source 4 (cây đa, cây bóng), Source 5 (bụi rậm, tường đá ngắn), Source 0 (cỏ, đất, ruộng), Source 6 (curb, vỉa hè, l Übergang đường).

## Bước 2 · Thiết kế ranh giới mới

| # | Ranh giới | Loại địa hình | Vật chặn (không đi qua) | Điểm nối còn đi được | Lý do hình ảnh |
|---|-----------|--------------|------------------------|----------------------|----------------|
| 1 | neighborhood ↔ cho | Sông nhỏ + cầu gỗ | Nước sâu (2 ô hai bên cầu) | Cầu gỗ 2 ô tại y=7–8 | Sông chạy ngang qua cổng chợ |
| 2 | truong_hoc ↔ neighborhood | Rừng tre/bambu | Cây tre dày đặc (3 ô) | Lối mòn giữa rừng 1 ô tại y=7 | Rừng tre đứng sét giữa khu nhà và trường |
| 3 | ngoai_o ↔ neighborhood | Đỉnh đồi thấp + cỏ rậm | Đồi đá/cỏ dày (2–3 ô) | Đường đất qua đỉnh 1 ô tại x=20–21 | Đồi nhỏ cách xóm vườn và khu phố |
| 4 | neighborhood ↔ trung_tam | Đường chính deux bên desarroll | Vỏa cành hoa/xhebung | Đường continues qua 4 ô x=5–8 | Đường phố nối hai khu, không chặn |
| 5 | canh_dong ↔ truong_hoc | Ruộng lúa + ngả ruộng | Ruộng nước (2 ô) | Mái ruộng đất 1 ô tại x=-23 | Ngả ruộng lúa cách cánh đồng và trường |
| 6 | truong_hoc ↔ cong_vien | Tường trường + cây represents | Tường đá ngắn/cây 고려 | Cổng trường 1 ô tại x=-13 | Tường trường có cổng vào công viên |
| 7 | canh_dong ↔ ngoai_o | Kênh pour/ngòi | Nước kênh (2 ô) | Cầu nhỏ 1 ô tại y=-11 | Kênh ngòi giữa cánh đồng và xóm vườn |
| 8 | ngoai_o ↔ bo_song | Sông lớn + cầu gỗ | Nước sâu (3 ô) | Cầu gỗ 1 ô tại y=-13 | Sông lớn giữa xóm vườn và bờ sông |
| 9 | bo_song ↔ cho | Bờ kè đá + cảng nhỏ | Đá bờ kè (2–3 ô) | Bậc stone xuống nước 1 ô tại x=57–58 | Bờ kè đá cách nước và chợ |
| 10 | cho ↔ ben_xe | Đường mercado + hàng rong | Lại hàng rong (2 ô hai bên) | Đường continues qua 4 ô x=84–87 | Đường phố nối chợ và bến xe |
| 11 | cong_vien ↔ trung_tam | Đường công viên → quảng trường | Bồn hoa/cây улица | Đường continues qua 4 ô x=0–3 | Đường dạo công viên nối quảng trường |
| 12 | trung_tam ↔ ben_xe | Đường đến bến xe | Cây represent/đèn đường | Đường continues qua 4 ô y=43–46 | Đường phố dẫn vào bến xe |
| 13 | neighborhood ↔ trung_tam (unchartered) | Hẻm mercado | Bụi rậm/tang nửa | Lối hẻm 1 ô tại x=34–35 | Hẻm nhỏ nối khu phố và trung tâm |

Quy tắc chung:
- Mỗi ranh giới có độ rộng chặn 2–4 ô, không thẳng hàng dài quá 4 ô liên tiếp.
- Điểm nối duy nhất là ô đã khai báo trong `world.json` seams; không thêm/bớt.
- Vật chặn có va chạm thật (nước sâu, rừng rậm, tường, đồi).
- Chuyển tiếp mềm: cỏ → bụi → cây thưa → rừng/nước.

## Bước 3 · Thực hiện

File sẽ đổi:
- `data/areas/neighborhood.json` — ranh giới 1,2,3,4,13
- `data/areas/cho.json` — ranh giới 1,9,10
- `data/areas/truong_hoc.json` — ranh giới 2,5,6
- `data/areas/cong_vien.json` — ranh giới 6,11
- `data/areas/ngoai_o.json` — ranh giới 3,7,8
- `data/areas/canh_dong.json` — ranh giới 5,7
- `data/areas/bo_song.json` — ranh giới 8,9
- `data/areas/trung_tam.json` — ranh giới 4,11,12
- `data/world/world.json` — giữ nguyên ID seam, chỉ thay mô tả (nếu cần)
- `tools/generate_field_insects.py` — giữ nguyên (đã có)
- `docs/graphics/vietnam_neighborhood_atlas_map.md` — cập nhật nếu thêm tile mới

Asset mới: không tạo atlas mới, dùng lại Source 0, 4, 5, 6, 7 có sẵn. Thêm collision cho tile nước/rừng nếu chưa có.

Không đụng: logic gameplay, nhiệm vụ, save format, ID khu, ID điểm nối, hệ tọa độ.

## Bước 4 · Kiểm tra (bắt buộc)

- [ ] Biên dịch chunk: `godot --headless --path . --script tools/build_world_chunks.gd` → "World chunks generated: 15 chunks"
- [ ] Kiểm tra chunk: `tools/build_world_chunks.gd -- --check` → "World chunks verified: 15 chunks"
- [ ] Compile script: `tests/compile.gd` → 0 lỗi
- [ ] Phase 1 smoke: `tests/phase1_smoke.gd` → Failures: 0
- [ ] Phase 3 chunk streaming: `tests/chunk_streaming_smoke.gd` → Failures: 0
- [ ] Phase 4 entity streaming: `tests/entity_streaming_smoke.gd` → Failures: 0
- [ ] Phase 7 world map: `tests/world_map_smoke.gd` → Failures: 0
- [ ] Exploration smoke: `tests/exploration_smoke.gd` → Failures: 0
- [ ] Quét toàn bộ ranh giới: người chơi KHÔNG qua được ngoài các điểm nối đã khai báo

## BÁO CÁO CUỐI

Sẽ điền sau khi thực hiện xong Bước 3 và 4.
