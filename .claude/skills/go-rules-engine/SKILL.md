---
name: go-rules-engine
description: Luật cờ Vây (Go) và cách implement trong lib/core/. Bắt buộc đọc trước khi viết hoặc sửa bất kỳ code nào trong board.dart, rules.dart, scoring.dart, game.dart, sgf.dart, hoặc khi viết test cho game logic, xử lý capture, ko, suicide, đếm điểm, handicap, SGF.
---

# Go Rules Engine

## Kiến trúc bắt buộc

- Pure Dart, không import Flutter. Immutable `Board` — mỗi move trả về Board mới.
- Tọa độ: `(col, row)` 0-indexed; SGF dùng chữ cái a-s, chú ý SGF bỏ qua chữ 'i' KHÔNG áp dụng cho tọa độ (SGF dùng liên tục a,b,c... kể cả i) — chỉ hiển thị UI mới bỏ 'I'.

## Thuật toán core

### Nhóm & khí (liberties)
Flood-fill từ 1 quân → tập quân cùng màu liền kề (4 hướng) = group. Khí = tập giao điểm trống kề group. Cache group theo board nếu cần performance, nhưng chỉ optimize sau khi có test.

### Thứ tự xử lý 1 nước đi (QUAN TRỌNG — sai thứ tự là sai luật)
1. Giao điểm phải trống.
2. Đặt quân tạm.
3. **Bắt quân đối phương trước:** mọi group đối phương kề quân vừa đặt có 0 khí → remove.
4. **Sau đó** mới check tự sát: nếu group của quân vừa đặt có 0 khí → nước đi bất hợp lệ (suicide). (Nhờ bước 3 chạy trước, nước "bắt để tự cứu" là hợp lệ.)
5. **Positional superko:** Zobrist hash của board mới không được trùng bất kỳ hash nào trong lịch sử ván. Lưu `Set<int>` hashes trong GameState. (Superko bao luôn ko đơn giản, không cần code ko riêng.)

### Zobrist hashing
Bảng random 64-bit `zobrist[pos][color]` sinh 1 lần với seed cố định (để test deterministic). Hash cập nhật incremental khi đặt/bắt quân.

### Pass & kết thúc
2 pass liên tiếp → chuyển state `scoring`. Trong scoring, user đánh dấu nhóm chết (toggle group). Resign kết thúc ngay.

### Handicap
Bàn 19: các điểm sao chuẩn theo số quân 2–9 (thứ tự chuẩn: góc đối, góc còn lại, ...). Bàn 13 và 9 có bảng điểm sao riêng — tra bảng, đừng tự suy. Có handicap → trắng đi trước sau khi đặt, komi thường giảm còn 0.5.

## Đếm điểm

- **Chinese (area):** điểm = số quân sống trên bàn + lãnh thổ. Đơn giản hơn, ít tranh chấp → làm mặc định.
- **Japanese (territory):** điểm = lãnh thổ + tù binh (quân bắt được + quân chết bị đánh dấu). Cần track prisoners suốt ván.
- Lãnh thổ: sau khi remove nhóm chết, flood-fill vùng trống; vùng chỉ chạm 1 màu → lãnh thổ màu đó; chạm 2 màu → dame (trung lập).
- Kết quả = Black − (White + komi).

## Test cases bắt buộc (test/core/)

Mỗi case viết board bằng ASCII helper để dễ đọc:
```dart
final board = parseBoard('''
. . . .
. B W .
. B W .
. . . .
''');
```
1. Bắt 1 quân, bắt nhóm nhiều quân, bắt ở góc/cạnh (ít khí hơn).
2. Suicide 1 quân & suicide nhóm → reject.
3. Nước đặt vào 0 khí nhưng bắt được đối phương → hợp lệ.
4. Ko đơn giản: đánh lại ngay → reject; đánh chỗ khác 1 nước rồi quay lại → hợp lệ.
5. Snapback (không phải ko — được phép bắt lại ngay).
6. Superko dài (triple ko setup đơn giản hóa).
7. Đếm điểm: ván 9x9 mẫu có đáp án biết trước, cả Chinese lẫn Japanese.
8. SGF round-trip: game → SGF → game giữ nguyên history.

## Bẫy thường gặp

- Quên rằng capture chạy TRƯỚC suicide check.
- So sánh ko bằng "nước đi trước đó" thay vì board hash → sai với snapback/superko.
- Đếm khí của cả group thay vì từng quân — từng quân là SAI.
- Undo: không rebuild board từ đầu mỗi lần; giữ history list các BoardState (immutable nên rẻ) + con trỏ index.
