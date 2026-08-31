# PLAN — Go Game Mobile App (Flutter)

## Phase 1 — Core game logic (pure Dart) ✦ nền tảng, làm kỹ nhất

- [x] `Board`: immutable, hỗ trợ 9/13/19, Zobrist hashing
- [x] `rules.dart`: đặt quân, tìm nhóm & khí (liberties), capture, cấm tự sát, positional superko, pass, resign
- [x] `game.dart`: state machine (playing → both-passed → scoring → finished), move history, undo/redo, handicap placement
- [x] `scoring.dart`: xác định nhóm chết (thủ công đánh dấu ở UI + flood-fill lãnh thổ), đếm điểm Chinese & Japanese, komi
- [x] `sgf.dart`: export/import SGF
- [x] Unit tests đầy đủ: các thế cờ capture kinh điển, ko, snapback, tự sát, superko, đếm điểm mẫu
- **Exit criteria:** `flutter test test/core/` pass 100%, coverage phần rules > 90% ✅ (55/55 test pass)

## Phase 2 — UI bàn cờ + Người vs Người

- [x] `BoardPainter` (CustomPainter): lưới, sao (hoshi), quân, tọa độ, đánh dấu nước cuối
- [x] Touch handling: tap-confirm 2 bước (tap chọn giao điểm → hiện ghost stone → tap lần 2 xác nhận); pinch-to-zoom/pan (`InteractiveViewer`) để tap chính xác trên 19x19
- [x] Màn hình game: hiển thị lượt, số quân bắt được, nút pass/undo/resign
- [x] Chế độ PvP cùng máy (có tùy chọn xoay bàn 180° cho người ngồi đối diện)
- [x] Màn hình đếm điểm: tap để đánh dấu nhóm chết, hiện lãnh thổ, kết quả
- **Exit criteria:** chơi trọn 1 ván PvP 9x9 từ đầu đến đếm điểm xong ✅ (verified via widget tests: tap-confirm placement, capture, scoring flow)

## Phase 3 — AI Dễ & Trung bình

- [x] `AiPlayer` interface: `Future<Move> genMove(GameState, TimeLimit)`
- [x] Easy: legal random + heuristics (không tự lấp mắt, ưu tiên bắt/cứu nhóm 1 khí, tránh nước tự đưa vào atari)
- [x] Medium: MCTS (UCT) thuần Dart, playout giới hạn theo thời gian (~2–3s), chạy `Isolate.run`
- [x] UI: indicator "máy đang nghĩ", chọn màu quân, chọn mức độ khi tạo ván
- **Exit criteria:** Medium thắng Easy ≥ 80% trên 9x9 (script tự đấu) ✅ (12/12 = 100% via `tool/selfplay.dart` at the real ~2s/move budget)

## Phase 4 — AI Khó (GNU Go qua dart:ffi)

- [x] Compile GNU Go thành shared lib: `.so` (Android NDK/CMake) — Android only
- [ ] `.xcframework` (iOS) — **chưa làm**: không có macOS trong môi trường dev này để build/ký/test iOS
- [x] `gnugo_ffi.dart`: bindings tay (`package:ffigen` không chạy được do thiếu `libclang` khả dụng trong môi trường này), wrapper chạy trong isolate riêng
- [x] Map độ khó → GNU Go level; fallback: `createHardAi()` tự chuyển sang MCTS budget×3 khi không phải Android hoặc engine native lỗi
- **Exit criteria:** Hard đánh bại Medium ổn định trên cả 3 cỡ bàn, không jank UI — **chưa verify bằng selfplay thật**: đã xác nhận engine C hoạt động đúng (capture, handicap) qua test độc lập và `libgnugo.so` build/đóng gói đúng cho cả 3 ABI + chạy được trong APK debug/release, nhưng chưa chạy được ván thật trên thiết bị/emulator Android để so Hard vs Medium (máy dev này không dựng emulator)
- ⚠️ **GPL**: GNU Go là GPLv3+ — xem `native/gnugo/README.md` trước khi phát hành app có bật tính năng này

## Phase 5 — Persistence & Settings

- [x] `drift` (SQLite): bảng games (state hiện tại, history, metadata), auto-save mỗi nước
- [x] Resume ván dở khi mở app; màn hình lịch sử ván + xem lại (replay từng nước)
- [x] Export/share file SGF
- [x] Settings screen: toàn bộ mục trong CLAUDE.md, lưu `shared_preferences`
- **Exit criteria:** kill app giữa ván → mở lại resume đúng; đổi settings có hiệu lực ngay ✅ (verified via `test/resume_flow_test.dart`: plays a move, rebuilds the whole widget tree against the same database to simulate a restart, confirms resume)

## Phase 6 — Polish

- [x] Theme sáng/tối, âm thanh đặt quân/bắt quân, haptic feedback
- [x] Animation đặt quân & bắt quân
- [x] App icon, splash screen
- [x] Test trên màn hình nhỏ (19x19 vẫn thao tác được), tablet — qua `test/responsive_test.dart` (không có thiết bị/emulator thật trong môi trường này); phát hiện và sửa 1 lỗi overflow thật ở landscape 19x19
- [x] `flutter analyze` sạch, chuẩn bị build release — `flutter build apk --debug` và `--release` đều build thành công; **release hiện ký bằng debug keystore** (xem TODO trong `android/app/build.gradle.kts`) — cần keystore riêng trước khi phát hành thật

## Rủi ro chính

| Rủi ro | Giảm thiểu | Trạng thái |
|---|---|---|
| Build GNU Go cho iOS/Android phức tạp | Fallback MCTS mạnh cho mức Khó (Phase 4) | Android: build thành công. iOS: chưa làm (thiếu macOS); fallback hoạt động |
| Xác định nhóm chết khi đếm điểm | Cho user đánh dấu thủ công + gợi ý tự động | Đã làm: đánh dấu thủ công qua tap; chưa có gợi ý tự động |
| 19x19 khó tap chính xác | Tap-confirm + pinch-to-zoom/pan (Phase 2, 2026-08-31) | Đã làm, có test xác nhận tap vẫn chính xác ở màn hình nhỏ |
| MCTS Dart chậm trên 19x19 | Giới hạn thời gian, giảm kỳ vọng sức cờ ở medium 19x19 | Đã giới hạn theo thời gian (budget tăng theo cỡ bàn); chưa benchmark riêng cho 19x19 |

## Việc còn lại nếu muốn hoàn thiện thêm

- Build/test thật trên thiết bị Android (máy dev này không có emulator/thiết bị vật lý sẵn sàng)
- Selfplay thật cho Hard (GNU Go) vs Medium (MCTS) để xác nhận exit criteria Phase 4
- Build iOS (cần máy Mac)
- Keystore ký release riêng, không dùng debug keystore
- Quyết định hướng xử lý GPL (GNU Go) trước khi phát hành
