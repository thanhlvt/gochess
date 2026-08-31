---
name: go-ai-engine
description: Cách implement 3 mức độ AI cho app cờ Vây — heuristic (dễ), MCTS thuần Dart trong Isolate (trung bình), GNU Go qua dart:ffi (khó). Bắt buộc đọc trước khi làm bất cứ việc gì trong lib/ai/, native/gnugo/, khi viết MCTS, FFI bindings, isolate cho AI, hoặc script tự đấu giữa các AI.
---

# Go AI Engine

## Interface chung

```dart
abstract class AiPlayer {
  /// Trả về move hoặc pass. PHẢI được gọi từ isolate, không phải main.
  Future<GoMove> genMove(GameState state, Duration timeLimit);
  void dispose();
}
```
Không AI nào được chạy trên main isolate. Medium: `Isolate.run`. Hard (FFI): 1 long-lived isolate riêng giữ engine state, giao tiếp qua SendPort.

## Easy — Heuristic

Chọn ngẫu nhiên trong các nước hợp lệ, sau khi lọc/ưu tiên:
1. **Không lấp mắt thật của mình** (điểm trống mà 4 hướng + chéo đủ điều kiện eye) — thiếu rule này AI tự giết nhóm của nó.
2. Ưu tiên (theo thứ tự): bắt được nhóm đối phương đang 1 khí → cứu nhóm mình đang 1 khí (nếu cứu được thật, tức sau khi nối/chạy có ≥2 khí) → nước gần nước cuối của đối thủ (khoảng cách Manhattan ≤ 2) → random.
3. Tránh nước tự đưa nhóm vào 1 khí trừ khi nó bắt quân.
4. Pass khi không còn nước nào không tự hại (điểm mọi nước đều lấp mắt/dâng quân).

## Medium — MCTS (UCT)

- UCT chuẩn: selection (UCB1, c ≈ 1.4) → expansion → random playout → backprop.
- Playout dùng chính heuristic của Easy (nhanh, không lấp mắt) — playout thuần random trên Go cho kết quả kém.
- Kết thúc playout: 2 pass hoặc quá `boardSize² × 3` nước → chấm điểm Chinese (Chinese dễ chấm tự động, luôn dùng Chinese trong playout kể cả khi ván thật đếm Japanese).
- Budget theo thời gian (không theo số playout): 9x9 ~2s, 13x13 ~3s, 19x19 ~4s.
- Tối ưu quan trọng: board mutable RIÊNG cho playout (copy 1 lần, mutate trong playout) — dùng immutable board của core trong playout sẽ chậm không chấp nhận được. Viết `FastBoard` trong lib/ai/, có test đối chiếu kết quả với core Board.
- Chạy trong `Isolate.run`, truyền state serialize được (List<int> board + metadata), không truyền object phức tạp.

## Hard — GNU Go qua dart:ffi

GNU Go (GPL — lưu ý license nếu phát hành: app phải tuân thủ GPL hoặc tách engine thành process/lib riêng và công bố source phần đó).

### Build
- Android: CMake + NDK trong `native/gnugo/`, output `libgnugo.so` cho arm64-v8a, armeabi-v7a, x86_64; khai báo trong `android/app/build.gradle` (externalNativeBuild).
- iOS: build static lib / xcframework, thêm vào Runner qua podspec.
- GNU Go là chương trình CLI — cần patch entry: expose các hàm `gnugo_init(boardsize, komi, level)`, `gnugo_play(color, x, y)`, `gnugo_genmove(color) -> encoded move`, `gnugo_clear()` thành C API trong 1 file wrapper `gnugo_api.c` (dựa trên engine/ + interface/play_gtp.c của source GNU Go).

### Bindings
- Dùng `package:ffigen` sinh bindings từ header `gnugo_api.h`.
- Engine giữ global state → mọi call phải đi qua 1 isolate duy nhất, tuần tự. Wrapper Dart: queue các request.
- Map độ khó: Hard = GNU Go level 10 (max); có thể expose thêm slider level 1–10 trong settings sau.

### Fallback bắt buộc
Nếu build native chưa xong hoặc fail trên 1 platform: mức Khó = MCTS với time budget ×3 + heuristic mở rộng. Code UI không được biết engine nào đứng sau — chỉ biết `AiPlayer`.

## Script tự đấu (tool/selfplay.dart)

CLI Dart chạy N ván giữa 2 AiPlayer, in win-rate. Dùng để verify: Medium > Easy ≥ 80% (9x9, 100 ván), Hard > Medium. Chạy bằng `dart run tool/selfplay.dart --a medium --b easy --n 100 --size 9`.

## Bẫy thường gặp

- MCTS dùng immutable board trong playout → chậm 100x.
- Quên rule "không lấp mắt" trong playout → playout không bao giờ kết thúc tự nhiên / kết quả rác.
- Gọi FFI từ main isolate → UI đơ vài giây mỗi nước.
- Truyền GameState chưa serialize qua isolate boundary → lỗi hoặc copy đắt.
