---
name: flutter-board-ui
description: Cách vẽ bàn cờ Vây và xử lý touch trong Flutter — CustomPainter, tap-confirm, pinch-to-zoom, responsive cho 9x9/13x13/19x19. Bắt buộc đọc trước khi làm bất cứ việc gì trong lib/ui/board/, lib/ui/screens/, animation đặt quân, theme, hoặc khi sửa trải nghiệm chạm trên bàn cờ.
---

# Flutter Board UI

## Vẽ bàn cờ — CustomPainter

- 1 widget `GoBoardWidget` nhận `BoardState` + callbacks; bên trong `CustomPaint` với `BoardPainter`.
- `shouldRepaint`: chỉ true khi board/ghost-stone/marker đổi. Không repaint theo mọi state change của app.
- Layout: board luôn vuông, `size = min(width, height khả dụng)`. `cell = boardPixel / (n + 1)` (chừa nửa cell mép); tọa độ giao điểm `(i,j)` → pixel `((i+1)*cell, (j+1)*cell)`.
- Vẽ theo thứ tự: nền gỗ (màu phẳng theo theme, không cần texture ảnh ở v1) → lưới → điểm sao (hoshi: bàn 19 có 9 điểm, bàn 13 có 5, bàn 9 có 5) → tọa độ (A–T bỏ I, 1–19; ẩn/hiện theo setting) → quân → marker nước cuối (chấm/vòng tròn màu tương phản) → ghost stone (opacity 0.5).
- Quân: gradient radial nhẹ cho cảm giác 3D, bán kính `0.47 * cell` để quân không chạm nhau.
- Số quân bắt được + lượt đi hiển thị NGOÀI CustomPainter (widget thường).

## Touch — phần quyết định trải nghiệm

### Tap-confirm 2 bước (mặc định, tắt được trong settings)
1. Tap → snap về giao điểm gần nhất → hiện ghost stone.
2. Tap đúng giao điểm đó lần nữa (hoặc nút ✓) → đặt quân. Tap chỗ khác → dời ghost.

### Pinch-to-zoom (thay cho magnifier)
`GoBoardWidget` bọc `CustomPaint`/`GestureDetector` trong một `InteractiveViewer`
(`minScale: 1.0`, `maxScale: 4.0`) — người chơi tự chụm/mở hai ngón tay để phóng
to/thu nhỏ và kéo xem các góc bàn, thay vì hiện popup kính lúp tự động. Đây là
giải pháp cho vấn đề "bàn 19x19 khó chạm chính xác trên màn hình nhỏ" mà trước
đây dùng magnifier để giải quyết. Vì `InteractiveViewer` dùng chung con trỏ
(pointer) với gesture pan của chế độ kéo-thả bên dưới, `panEnabled` phải tắt
khi `tapMode == TapMode.drag` (chỉ giữ `scaleEnabled`) để một ngón tay kéo luôn
dời ghost stone thay vì pan cả bàn; pinch 2 ngón vẫn zoom được bình thường.

### Drag-to-place (chế độ thay thế)
Chạm giữ → ghost stone hiện phía TRÊN ngón tay ~1.5 cell (offset để không bị che) → thả để đặt. Cho user chọn giữa 2 chế độ trong settings.

### Snap & vùng chạm
Hit test: nhận tap trong bán kính `0.5 * cell` quanh giao điểm. Nước bất hợp lệ → rung nhẹ (HapticFeedback.lightImpact) + shake ghost, không đặt.

## Responsive

- Portrait: board trên, control panel dưới. Landscape/tablet: board trái, panel phải.
- `MediaQuery` + `LayoutBuilder`; không hardcode kích thước.
- Chế độ PvP: option "table mode" — panel người đen xoay 180° đặt phía trên board.

## Animation & feedback

- Đặt quân: scale 0.8→1.0, 120ms, `Curves.easeOut`.
- Bắt quân: fade-out 150ms các quân bị bắt (painter cần nhận danh sách quân vừa bị bắt từ state diff).
- Âm thanh: `audioplayers`, file click.wav/capture.wav trong assets; tôn trọng setting tắt tiếng.
- AI đang nghĩ: overlay indicator nhỏ ở panel (không che bàn), disable input.

## Màn hình đếm điểm

- Sau 2 pass: chuyển mode scoring. Tap vào quân → toggle sống/chết cả group (gọi core). Vẽ overlay: quân chết mờ 40%, lãnh thổ đen/trắng tô ô vuông nhỏ màu tương ứng, dame không tô.
- Panel: điểm từng bên realtime, nút "Xác nhận kết quả" / "Chơi tiếp" (quay lại nếu đánh dấu nhầm và muốn đánh tiếp).

## Theme

- Light/dark qua `ThemeExtension` riêng `BoardTheme` (màu nền board, lưới, quân, marker) — không rải màu hardcode trong painter.
- Mọi giá trị user chỉnh (hiện tọa độ, chế độ chạm, kích thước quân...) đọc từ settings provider, painter nhận qua constructor.
