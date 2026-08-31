# CLAUDE.md — Go Game (Cờ Vây) Mobile App

## Tổng quan dự án

App chơi cờ Vây (Go) trên mobile, **offline hoàn toàn** — không backend, không network.

- **Framework:** Flutter (Dart) — build cho Android & iOS từ 1 codebase.
- **Chế độ chơi:** Người vs Máy (Dễ / Trung bình / Khó), Người vs Người (cùng máy).
- **Cỡ bàn:** 9x9, 13x13, 19x19.
- **AI Engine:**
  - Dễ / Trung bình: MCTS thuần Dart chạy trong `Isolate` (không block UI).
  - Khó: engine C (GNU Go) compile native cho từng platform, gọi qua `dart:ffi`.
    Lưu ý: trên mobile, native FFI cho performance tốt hơn nhúng WASM runtime — đây là
    lựa chọn thay thế tương đương "engine WASM" mà user yêu cầu về mặt hiệu năng.
- **Lưu trữ:** hoàn toàn local — `shared_preferences` (settings) + SQLite qua `drift`
  (ván đang chơi, lịch sử ván, SGF export).

## Cấu trúc thư mục

```
lib/
├── main.dart
├── core/              # Game logic thuần Dart, KHÔNG phụ thuộc Flutter
│   ├── board.dart         # Board state, immutable
│   ├── rules.dart         # Luật: capture, ko, suicide, pass, end game
│   ├── scoring.dart       # Đếm điểm (Chinese & Japanese)
│   ├── game.dart          # Game state machine, move history, undo/redo
│   └── sgf.dart           # SGF parse/serialize
├── ai/
│   ├── ai_player.dart     # Interface chung cho mọi mức độ
│   ├── easy_ai.dart       # Heuristic đơn giản
│   ├── mcts_ai.dart       # MCTS thuần Dart (medium), chạy trong Isolate
│   └── gnugo_ffi.dart     # Binding dart:ffi tới GNU Go (hard)
├── data/
│   ├── settings_repo.dart # shared_preferences
│   └── game_repo.dart     # drift/SQLite: save/load/resume ván
├── ui/
│   ├── screens/           # home, game, settings, history
│   ├── board/             # BoardPainter (CustomPainter), touch handling
│   └── theme/
└── state/                 # Riverpod providers
native/gnugo/              # C source + build scripts (CMake, Android/iOS)
test/                      # Unit tests — BẮT BUỘC cho core/
```

## Nguyên tắc bắt buộc

1. **`lib/core/` là pure Dart** — không import Flutter. Toàn bộ luật Go phải có unit test.
2. **Board state immutable** — mỗi nước đi tạo state mới; undo/redo = con trỏ trên history list.
3. **AI không bao giờ chạy trên main isolate.** MCTS → `Isolate.run`; FFI → gọi từ isolate riêng.
4. **Ko rule:** dùng positional superko (so sánh Zobrist hash của các board state trước đó).
5. **Auto-save sau mỗi nước đi** — app bị kill vẫn resume được ván.
6. Mọi thay đổi vào `core/rules.dart` hoặc `core/scoring.dart` phải chạy `flutter test` trước khi coi là xong.

## State management

- **Riverpod** (không dùng setState cho game state).
- Game state flow: `UI tap → GameController.playMove() → rules validate → new BoardState → auto-save → nếu vs AI thì trigger AI isolate → AI move → lặp lại`.

## Settings (lưu shared_preferences)

- UI: theme sáng/tối, hiển thị tọa độ, hiển thị nước đi cuối, âm thanh, kích thước quân.
- Gameplay: cỡ bàn mặc định, komi (mặc định 6.5), luật đếm điểm (Chinese/Japanese), handicap 0–9, xác nhận nước đi (tap 2 lần — quan trọng cho bàn 19x19 trên màn hình nhỏ).

## Lệnh thường dùng

```bash
flutter pub get
flutter test                 # chạy toàn bộ unit tests
flutter test test/core/      # chỉ test game logic
flutter run                  # chạy trên device/emulator
flutter analyze              # lint — phải sạch trước khi commit
```

## Skills

Đọc skill tương ứng TRƯỚC khi làm việc trên các phần sau:

| Công việc | Skill |
|---|---|
| Luật Go, capture, ko, scoring | `.claude/skills/go-rules-engine/SKILL.md` |
| AI (heuristic, MCTS, GNU Go FFI) | `.claude/skills/go-ai-engine/SKILL.md` |
| Vẽ bàn cờ, touch, responsive | `.claude/skills/flutter-board-ui/SKILL.md` |
| Save/load, settings, SGF | `.claude/skills/local-persistence/SKILL.md` |

## Thứ tự phát triển (xem PLAN.md chi tiết)

Phase 1: core rules + tests → Phase 2: UI bàn cờ + PvP → Phase 3: AI dễ/trung bình →
Phase 4: GNU Go FFI (khó) → Phase 5: persistence + settings → Phase 6: polish.
Không nhảy phase khi phase trước chưa có test pass.
