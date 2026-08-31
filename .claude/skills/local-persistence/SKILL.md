---
name: local-persistence
description: Lưu trữ local cho app cờ Vây — auto-save ván bằng drift/SQLite, settings bằng shared_preferences, export SGF, resume ván, lịch sử & replay. Bắt buộc đọc trước khi làm bất cứ việc gì trong lib/data/, viết migration DB, thêm setting mới, hoặc sửa flow save/load/resume.
---

# Local Persistence

## Tổng quan

| Dữ liệu | Nơi lưu | Package |
|---|---|---|
| Settings (UI + gameplay) | key-value | `shared_preferences` |
| Ván đang chơi + lịch sử ván | SQLite | `drift` |
| Export chia sẻ | file .sgf | `share_plus` + `path_provider` |

Không dùng file JSON tự quản cho game data — SQLite qua drift cho query lịch sử, an toàn ghi dở (atomic), migration rõ ràng.

## Schema (drift)

```dart
class Games extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get boardSize => integer()();               // 9 | 13 | 19
  TextColumn get gameMode => text()();                  // 'pvp' | 'ai_easy' | 'ai_medium' | 'ai_hard'
  TextColumn get humanColor => text().nullable()();     // 'black'|'white', null nếu pvp
  RealColumn get komi => real()();
  IntColumn get handicap => integer().withDefault(const Constant(0))();
  TextColumn get scoringRule => text()();               // 'chinese' | 'japanese'
  TextColumn get status => text()();                    // 'in_progress' | 'finished'
  TextColumn get movesSgf => text()();                  // toàn bộ ván dạng SGF — nguồn sự thật duy nhất
  TextColumn get result => text().nullable()();         // 'B+3.5', 'W+R'...
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}
```

**Nguyên tắc: SGF là nguồn sự thật.** Không serialize BoardState — load = replay SGF qua core engine (nhanh, kể cả 300 nước 19x19). Nhờ vậy save format không bao giờ lệch với luật, và replay/undo miễn phí.

## Flow

### Auto-save
Sau MỖI nước đi/pass/resign: `gameRepo.save(gameId, sgf, status, updatedAt)`. Ghi trong repository, fire-and-forget với debounce KHÔNG cần thiết (1 write/nước là rẻ) — nhưng phải `await` trước khi cho AI đi (đảm bảo kill app lúc AI nghĩ vẫn không mất nước của người).

### Resume
App khởi động: query `status = 'in_progress'` mới nhất → nếu có, home screen hiện nút "Tiếp tục ván (13x13 vs Máy - Khó)". Vào game: replay SGF → GameState. Ván pvp hay ai đều resume được; nếu đến lượt AI thì trigger AI ngay sau khi load.

### Lịch sử & replay
Màn hình history: list ván finished (ngày, cỡ bàn, mode, kết quả). Xem lại: load SGF, UI có slider/nút ◀▶ bước qua từng nước (dùng history index của core, không đụng DB).

### Export SGF
Ghi file vào temp dir (`path_provider`) → `share_plus`. Tên file: `go_YYYYMMDD_HHmm_9x9.sgf`. Header SGF đủ: SZ, KM, HA, RE, DT, RU.

## Settings keys (shared_preferences)

Prefix `settings.` — định nghĩa tập trung trong `settings_repo.dart`, KHÔNG rải string key khắp code:

```
settings.theme            'system'|'light'|'dark'
settings.showCoordinates  bool
settings.showLastMove     bool
settings.soundEnabled     bool
settings.hapticEnabled    bool
settings.tapMode          'confirm'|'drag'
settings.magnifier        'auto'|'on'|'off'
settings.defaultBoardSize int
settings.defaultKomi      double
settings.scoringRule      'chinese'|'japanese'
settings.tableMode        bool
```

Expose qua Riverpod `settingsProvider` (StateNotifier/Notifier), UI đọc reactive; đổi setting có hiệu lực ngay không cần restart.

## Migration

- drift `schemaVersion` + `MigrationStrategy`. Mỗi lần đổi schema: tăng version, viết `onUpgrade` step, thêm test migration (drift hỗ trợ test schema).
- Vì SGF là text tự mô tả, thay đổi core engine không cần migrate data.

## Bẫy thường gặp

- Serialize BoardState thay vì SGF → format vỡ khi core đổi.
- Quên `await` save trước khi trigger AI.
- Hai ván `in_progress` cùng lúc: khi tạo ván mới mà đang có ván dở → hỏi user (hủy ván cũ hay tiếp tục), giữ tối đa 1 ván in_progress.
- Đọc SharedPreferences trực tiếp trong widget thay vì qua provider.
