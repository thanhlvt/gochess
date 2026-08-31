# PLAN — Go Game Mobile App (Flutter)

## Phase 1 — Core game logic (pure Dart) ✦ nền tảng, làm kỹ nhất

- [ ] `Board`: immutable, hỗ trợ 9/13/19, Zobrist hashing
- [ ] `rules.dart`: đặt quân, tìm nhóm & khí (liberties), capture, cấm tự sát, positional superko, pass, resign
- [ ] `game.dart`: state machine (playing → both-passed → scoring → finished), move history, undo/redo, handicap placement
- [ ] `scoring.dart`: xác định nhóm chết (thủ công đánh dấu ở UI + flood-fill lãnh thổ), đếm điểm Chinese & Japanese, komi
- [ ] `sgf.dart`: export/import SGF
- [ ] Unit tests đầy đủ: các thế cờ capture kinh điển, ko, snapback, tự sát, superko, đếm điểm mẫu
- **Exit criteria:** `flutter test test/core/` pass 100%, coverage phần rules > 90%

## Phase 2 — UI bàn cờ + Người vs Người

- [ ] `BoardPainter` (CustomPainter): lưới, sao (hoshi), quân, tọa độ, đánh dấu nước cuối
- [ ] Touch handling: tap-confirm 2 bước (tap chọn giao điểm → hiện ghost stone → tap lần 2 xác nhận); phóng đại vùng ngón tay che (magnifier) cho 19x19
- [ ] Màn hình game: hiển thị lượt, số quân bắt được, nút pass/undo/resign
- [ ] Chế độ PvP cùng máy (có tùy chọn xoay bàn 180° cho người ngồi đối diện)
- [ ] Màn hình đếm điểm: tap để đánh dấu nhóm chết, hiện lãnh thổ, kết quả
- **Exit criteria:** chơi trọn 1 ván PvP 9x9 từ đầu đến đếm điểm xong

## Phase 3 — AI Dễ & Trung bình

- [ ] `AiPlayer` interface: `Future<Move> genMove(GameState, TimeLimit)`
- [ ] Easy: legal random + heuristics (không tự lấp mắt, ưu tiên bắt/cứu nhóm 1 khí, tránh nước tự đưa vào atari)
- [ ] Medium: MCTS (UCT) thuần Dart, playout giới hạn theo thời gian (~2–3s), chạy `Isolate.run`
- [ ] UI: indicator "máy đang nghĩ", chọn màu quân, chọn mức độ khi tạo ván
- **Exit criteria:** Medium thắng Easy ≥ 80% trên 9x9 (script tự đấu)

## Phase 4 — AI Khó (GNU Go qua dart:ffi)

- [ ] Compile GNU Go thành shared lib: `.so` (Android NDK/CMake), `.xcframework` (iOS)
- [ ] `gnugo_ffi.dart`: bindings (dùng `package:ffigen`), wrapper chạy trong isolate riêng
- [ ] Map độ khó → GNU Go level; fallback: nếu build native gặp khó khăn, tăng MCTS playout + heuristics làm mức Khó tạm thời
- **Exit criteria:** Hard đánh bại Medium ổn định trên cả 3 cỡ bàn, không jank UI

## Phase 5 — Persistence & Settings

- [ ] `drift` (SQLite): bảng games (state hiện tại, history, metadata), auto-save mỗi nước
- [ ] Resume ván dở khi mở app; màn hình lịch sử ván + xem lại (replay từng nước)
- [ ] Export/share file SGF
- [ ] Settings screen: toàn bộ mục trong CLAUDE.md, lưu `shared_preferences`
- **Exit criteria:** kill app giữa ván → mở lại resume đúng; đổi settings có hiệu lực ngay

## Phase 6 — Polish

- [ ] Theme sáng/tối, âm thanh đặt quân/bắt quân, haptic feedback
- [ ] Animation đặt quân & bắt quân
- [ ] App icon, splash screen
- [ ] Test trên màn hình nhỏ (19x19 vẫn thao tác được), tablet
- [ ] `flutter analyze` sạch, chuẩn bị build release (ký app nếu phát hành)

## Rủi ro chính

| Rủi ro | Giảm thiểu |
|---|---|
| Build GNU Go cho iOS/Android phức tạp | Fallback MCTS mạnh cho mức Khó (Phase 4) |
| Xác định nhóm chết khi đếm điểm | Cho user đánh dấu thủ công + gợi ý tự động |
| 19x19 khó tap chính xác | Tap-confirm + magnifier (Phase 2) |
| MCTS Dart chậm trên 19x19 | Giới hạn thời gian, giảm kỳ vọng sức cờ ở medium 19x19 |
