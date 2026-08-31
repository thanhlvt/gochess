/* Thin C API wrapping the GNU Go engine (GPL-licensed, see
 * native/gnugo-3.8/COPYING) for use via dart:ffi. GNU Go keeps all engine
 * state in process globals, so exactly one game may be active at a time and
 * every call here must be made sequentially from a single thread/isolate -
 * see lib/ai/gnugo_ffi.dart. */
#ifndef GNUGO_API_H
#define GNUGO_API_H

#ifdef __cplusplus
extern "C" {
#endif

#define GNUGO_API_BLACK 1
#define GNUGO_API_WHITE 2

/* Must be called exactly once per process, before any other function here. */
void gnugo_api_init(void);

/* (Re)starts a game on a boardsize x boardsize board (9-19) with the given
 * komi and playing strength level (1-10, GNU Go's own scale). Safe to call
 * again to start a new game without reinitializing the process. */
void gnugo_api_new_game(int boardsize, double komi, int level);

/* Plays a stone for `color` (GNUGO_API_BLACK/WHITE) at the zero-indexed
 * point (x, y), or a pass if x < 0 or y < 0. Applies full Go rules
 * (captures etc.) - use this for every move actually taken in turn order. */
void gnugo_api_play_move(int color, int x, int y);

/* Places a stone for `color` at (x, y) directly, without applying capture
 * rules - for setting up handicap stones before play starts (mirrors SGF's
 * AB/AW properties). Call this (repeatedly, once per stone) right after
 * gnugo_api_new_game and before any gnugo_api_play_move/generate_move. */
void gnugo_api_add_stone(int color, int x, int y);

/* Generates GNU Go's move for `color` *and applies it* to the engine's own
 * board (so the caller must NOT also call gnugo_api_play_move with it).
 * Writes the chosen point to *out_x/*out_y (both set to -1 for a pass or a
 * resignation). Returns 1 if GNU Go recommends resigning, 0 otherwise. */
int gnugo_api_generate_move(int color, int *out_x, int *out_y);

#ifdef __cplusplus
}
#endif

#endif /* GNUGO_API_H */
