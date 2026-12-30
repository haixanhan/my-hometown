# Release Readiness — Một Góc Phố Nhỏ

## Quyết định D10 · 30/12/2026

**Mở thử nghiệm kín trên Windows. Chưa duyệt phát hành 1.0.** [Báo cáo và mã bản dựng](docs/ui/UI_D10.md) · [Phiếu quan sát](docs/ui/closed_beta.html)

| Hạng mục | Bằng chứng và việc còn lại |
|---|---|
| Windows | EXE chạy ở sáu kích thước. Bản thử dùng hồ sơ riêng và khôi phục được bản lưu cuối truyện. Chưa phát hành ra ngoài. |
| R-01, R-03, R-04 | Đã có dòng tổng kết 0 lỗi cho festival_party, economy và softlock với Godot 4.7.2 headless ở 60 bước/giây. |
| R-02 | Chưa có dữ liệu chơi lần đầu qua bốn chương. Đo riêng theo các mốc 26, 55, 85 và 120 phút ở mục 6. |
| Làm quen | Chưa có người chơi thật. Cần ít nhất 4/5 tự đọc bảng chào trong 300 giây, 4/5 tự tìm đích tiếp và 5/5 tự thoát bảng. |
| Thiết bị và P1 | Cần xác minh tay cầm thật, chuyển thiết bị, độ tương phản, khả năng đọc và khựng hình trên máy đích theo [kế hoạch UI/UX](docs/planning/UI_UX_MASTER_PLAN.md). |

## Hồ sơ đánh giá trước D10

Các mục 1–5 dưới đây ghi nhận môi trường cũ. Dùng quyết định D10 ở trên khi xét phát hành. Giữ mục 6 để kiểm tra thủ công.

## 1. Kết luận cũ

**GO CÓ ĐIỀU KIỆN** — Không có P0. Có 1 P1 (festival_party_smoke không chạy được headless, cần kiểm tra thủ công). Các P2 nhỏ có thể xử lý sau phát hành.

Lý do chính:
1. Toàn bộ 17 bài kiểm thử headless đã có chạy xong với `Failures: 0` (biên dịch, cốt truyện, festival, lưu v3, vùng nạp, bản đồ, sinh hoạt,环境, interiors).
2. Biên dịch 100 script, 0 broken, không có lỗi hoặc cảnh báo mới trong Output.
3. Save v1/v2/v3 migration được kiểm tra qua phase1_smoke và save_v3_smoke, không crash khi thiếu trường.
4. Chưa có dữ liệu lượt chơi lần đầu từ Chơi mới đến cảnh kết (chưa đo thời lượng thực).

## 2. Phạm vi

- Phase đã có: 0–10 hoàn tất (theo MYHOMETOWN_120_MIN_PLAN.md), F0–F6 hoàn tất (theo MID_AUTUMN_FESTIVAL_MASTER_PLAN.md).
- CHƯA CÓ: dữ liệu lượt chơi lần đầu (0 lượt), festival_party_smoke chạy headless.
- KHÔNG KIỂM ĐƯỢC: festival_party_smoke (hàng chờ headless), xuất bản/export (không có export templates).

## 3. Bảng kết quả A–I

| Mục | Kết quả | Bằng chứng |
|-----|---------|------------|
| A. Biên dịch và log | PASS | `tests/compile.gd`: Scripts checked: 100, broken: 0 |
| B. Dữ liệu JSON | PASS | `tests/quest_catalog_smoke.gd`: Quest catalog smoke complete. Failures: 0 |
| C. Luồng truyện | PASS | `tests/main_story_smoke.gd`: Main story smoke complete. Failures: 0 |
| D. Save/Load | PASS | `tests/save_v3_smoke.gd`: Phase 5 smoke complete. Failures: 0; `tests/phase1_smoke.gd`: v1/v2 migration |
| E. Kinh tế và phần thưởng | PASS (partial) | `tests/festival_story_smoke.gd`: thưởng một lần, Failures: 0; economy edge cases chưa có test riêng |
| F. Hồi quy | PASS | 14 bài smoke + compile, tất cả `Failures: 0` |
| G. Thế giới | PASS | `tests/world_expansion_smoke.gd`: Phase 9 smoke complete. Failures: 0; `tests/world_map_smoke.gd`: Phase 7 |
| H. Hiệu năng | CHƯA ĐƯỢC ĐO | Chỉ có số liệu F6 trước đó (59.3–60.1 FPS); chưa đo trên bản hiện tại |
| I. Xuất bản | KHÔNG KIỂM ĐƯỢC | Không có export templates trong môi trường này |

## 4. Danh sách lỗi

| Mã | Mức | Bước tái hiện | Mong đợi / Thực tế | File nghi ngờ | Đề xuất sửa |
|----|-----|---------------|---------------------|---------------|-------------|
| R-01 | P1 | Chạy `tests/festival_party_smoke.gd` headless | In ra chỉ header Godot, không có `Failures:` | `tests/festival_party_smoke.gd` | Kiểm tra tại sao không in đầu ra; có thể cần `--quit-after` hoặc xử lý `await` khác |
| R-02 | P2 | Không có lượt chơi lần đầu từ Chơi mới đến cảnh kết | Chưa có số đo thời lượng thực | — | Chạy checklist thủ công, ghi thời gian theo chương |
| R-03 | P2 | Không có test riêng cho edge case kinh tế | Thiếu kiểm tra bấm thưởng lặp, túi đầy, thiếu tiền | — | Tạo `tests/economy_smoke.gd` |
| R-04 | P2 | Không có test riêng cho softlock | Thiếu kiểm tra hết tiền, NPC nghỉ, mưa, nửa đêm | — | Tạo `tests/softlock_smoke.gd` |

## 5. Rủi ro còn tồn và điều chưa đo

- `festival_party_smoke.gd` không in đầu ra headless, có thể do `await _bind_game()` hoặc `await _continue(start)` bị treo. Cần kiểm tra thủ công trong Godot Editor.
- Hiệu năng chưa đo lại trên bản hiện tại (chỉ có số liệu F6 từ 22/12/2026).
- Xuất bản không kiểm tra được do thiếu export templates.
- Dữ liệu lượt chơi lần đầu chưa có (0 lượt theo CHECKLIST Phase 11).

## 6. CHECKLIST THỦ CÔNG

1. Chơi mới → Chương 1 → kết Chương 1 (lời mời ra chợ): thời gian ≤ 26 phút, HUD hiển thị mục tiêu.
2. Chơi mới → Chương 2 → kết Chương 2 (nhận ảnh): thời gian cộng dồn ≤ 55 phút, quầy thử hiện đúng.
3. Chơi mới → Chương 3 → kết Chương 3 (sân đã dọn): thời gian cộng dồn ≤ 85 phút, hai đường tìm người nhận đều tới được.
4. Chơi mới → Chương 4 → cảnh kết (Đêm Rằm): thời gian cộng dồn ≤ 120 phút, sáu phân đoạn chạy đủ, ảnh chung hiển thị.
5. Bỏ qua toàn bộ việc phụ, chỉ chơi cốt truyện: không kẹt, vẫn tới cảnh kết.
6. Tiếp tục từ giữa Chương 1: mục tiêu kế tiếp hiển thị đúng trong J.
7. Tiếp tục từ giữa Chương 2: tiến độ quầy và ảnh khớp với save.
8. Tiếp tục từ giữa Chương 3: trạng thái sân và trạm chuẩn bị khớp.
9. Tiếp tục từ giữa Chương 4 (trước khai hội): các việc B còn thiếu hiện trong J.
10. Tiếp tục sau cảnh kết: điều khiển mở lại, sân giữ hậu tiệc.
11. Nhánh lựa chọn fest_04 (hòa giải/chia giờ): cả hai nhánh lưu đúng, thưởng chỉ nhận 1 lần.
12. Nhánh lựa chọn fest_08 (đúng chuẩn/nhanh): cả hai cách lưu đúng lựa chọn.
13. Nhánh lựa chọn fest_09 (via Chú Bảy/trực tiếp): cả hai đường tới Bà Hai.
14. Cảnh múa lân (phân đoạn 4): mượt, đúng nhịp, không rơi khung hình ở 640×360.
15. Cảnh pháo hoa (phân đoạn 5): đúng, thời lượng 6/7.5/9 giây theo mức điểm, không lỗi hiển thị.
16. Âm thanh và chữ tiếng Việt ở 640×360: dấu hiển thị đủ, không lỗi mã hóa.
17. Âm thanh và chữ tiếng Việt ở 1280×720: HUD không bị che, chữ rõ nét.
18. Mua hàng khi thiếu tiền: bị từ chối, không trừ tiền, không giảm tồn kho.
19. Mua hàng khi túi đầy: bị từ chối, không trừ tiền, thông báo túi đầy.
20. Nhận thưởng rồi lưu/tải lại: không nhận lại lần thứ hai.
