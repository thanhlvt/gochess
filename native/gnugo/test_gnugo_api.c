/* Standalone smoke test for gnugo_api.c, built for the host (not Android)
 * so it can actually run here. Not part of the Flutter build. */
#include <stdio.h>
#include "gnugo_api.h"

static void print_move(const char *label, int x, int y, int resign) {
  if (resign) {
    printf("%s: RESIGN\n", label);
  } else if (x < 0 || y < 0) {
    printf("%s: PASS\n", label);
  } else {
    printf("%s: (%d, %d)\n", label, x, y);
  }
}

int main(void) {
  gnugo_api_init();
  gnugo_api_new_game(9, 6.5, 5);

  int x, y, resign;

  resign = gnugo_api_generate_move(GNUGO_API_BLACK, &x, &y);
  print_move("Black opening move", x, y, resign);

  gnugo_api_play_move(GNUGO_API_WHITE, 2, 2);
  printf("White played (2, 2)\n");

  resign = gnugo_api_generate_move(GNUGO_API_BLACK, &x, &y);
  print_move("Black move 2", x, y, resign);

  /* Set up a capturable white stone: black surrounds (4,4) on 3 sides,
   * leaving (5,4) as the last liberty, then plays it. */
  gnugo_api_new_game(9, 6.5, 10);
  gnugo_api_play_move(GNUGO_API_WHITE, 4, 4);
  gnugo_api_play_move(GNUGO_API_BLACK, 3, 4);
  gnugo_api_play_move(GNUGO_API_WHITE, 8, 8); /* elsewhere */
  gnugo_api_play_move(GNUGO_API_BLACK, 4, 3);
  gnugo_api_play_move(GNUGO_API_WHITE, 8, 7); /* elsewhere */
  gnugo_api_play_move(GNUGO_API_BLACK, 4, 5);
  /* White's stone at (4,4) now has exactly one liberty at (5,4). */
  resign = gnugo_api_generate_move(GNUGO_API_BLACK, &x, &y);
  print_move("Black should capture at (5,4)", x, y, resign);
  if (x == 5 && y == 4) {
    printf("PASS: engine found the capturing move\n");
  } else {
    printf("FAIL: expected (5, 4)\n");
    return 1;
  }

  /* Handicap stone setup via add_stone, then a normal move. */
  gnugo_api_new_game(9, 0.5, 5);
  gnugo_api_add_stone(GNUGO_API_BLACK, 2, 2);
  gnugo_api_add_stone(GNUGO_API_BLACK, 6, 6);
  resign = gnugo_api_generate_move(GNUGO_API_WHITE, &x, &y);
  print_move("White move after handicap setup", x, y, resign);

  printf("ALL OK\n");
  return 0;
}
