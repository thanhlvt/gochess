/* Implementation of gnugo_api.h - see that file for the contract. Built
 * against the vendored GNU Go 3.8 engine in ../gnugo-3.8/. */
#include "gnugo_api.h"

#include <time.h>

#include "gnugo.h"
#include "clock.h"

static int g_initialized = 0;

static int to_engine_color(int api_color) {
  return api_color == GNUGO_API_BLACK ? BLACK : WHITE;
}

void gnugo_api_init(void) {
  if (g_initialized) return;
  init_gnugo(-1, (unsigned int) time(NULL));
  g_initialized = 1;
}

void gnugo_api_new_game(int boardsize, double komi_value, int level) {
  gnugo_clear_board(boardsize);
  komi = (float) komi_value;
  set_level(level);
}

void gnugo_api_play_move(int color, int x, int y) {
  int engine_color = to_engine_color(color);
  int move = (x < 0 || y < 0) ? PASS_MOVE : POS(x, y);
  gnugo_play_move(move, engine_color);
}

void gnugo_api_add_stone(int color, int x, int y) {
  add_stone(POS(x, y), to_engine_color(color));
}

int gnugo_api_generate_move(int color, int *out_x, int *out_y) {
  int engine_color = to_engine_color(color);
  int resign = 0;
  int move = genmove(engine_color, NULL, &resign);

  if (resign || move == PASS_MOVE) {
    *out_x = -1;
    *out_y = -1;
    return resign ? 1 : 0;
  }

  gnugo_play_move(move, engine_color);
  *out_x = I(move);
  *out_y = J(move);
  return 0;
}
