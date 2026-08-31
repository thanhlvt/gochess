import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/state/game_config.dart';
import 'package:gochess/ui/board/go_board_widget.dart';
import 'package:gochess/ui/screens/game_screen.dart';

import 'package:gochess/main.dart';

import 'test_helpers.dart';

void main() {
  testWidgets('home screen shows board size options and a start button', (
    WidgetTester tester,
  ) async {
    final overrides = await testProviderOverrides();
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const GoChessApp()),
    );

    expect(find.text('9x9'), findsOneWidget);
    expect(find.text('13x13'), findsOneWidget);
    expect(find.text('19x19'), findsOneWidget);
    expect(find.text('Bắt đầu ván mới'), findsOneWidget);
  });

  testWidgets('starting a game opens the board screen', (
    WidgetTester tester,
  ) async {
    final overrides = await testProviderOverrides();
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const GoChessApp()),
    );

    await tester.ensureVisible(find.text('Bắt đầu ván mới'));
    await tester.tap(find.text('Bắt đầu ván mới'));
    await tester.pumpAndSettle();

    expect(find.text('9x9 Go'), findsOneWidget);
    expect(find.textContaining('Lượt: Đen'), findsOneWidget);
  });

  testWidgets(
    'tap-confirm: first tap shows a ghost (no move yet), second tap on '
    'the same point plays it',
    (WidgetTester tester) async {
      final overrides = await testProviderOverrides();
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const GoChessApp()),
      );
      await tester.ensureVisible(find.text('Bắt đầu ván mới'));
      await tester.tap(find.text('Bắt đầu ván mới'));
      await tester.pumpAndSettle();

      // The center of a 9x9 board's paint area is exactly intersection (4,4)
      // (cell = width/10, offset = (4+1)*cell = width/2).
      final boardCenter = tester.getCenter(find.byType(GoBoardWidget));

      await tester.tapAt(boardCenter);
      await tester.pump();
      // First tap only places a ghost stone; it's still Black's turn.
      expect(find.textContaining('Lượt: Đen'), findsOneWidget);

      await tester.tapAt(boardCenter);
      await tester.pump();
      // Second tap on the same intersection confirms the move.
      expect(find.textContaining('Lượt: Trắng'), findsOneWidget);
    },
  );

  testWidgets(
    'vs Easy AI: the AI replies automatically after the human moves',
    (WidgetTester tester) async {
      final overrides = await testProviderOverrides();
      const config = GameConfig(
        boardSize: 9,
        mode: GameMode.aiEasy,
        humanColor: Stone.black,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: overrides,
          child: const MaterialApp(home: GameScreen(config: config)),
        ),
      );
      await tester.pumpAndSettle();

      final boardCenter = tester.getCenter(find.byType(GoBoardWidget));
      await tester.tapAt(boardCenter); // ghost
      await tester.pump();
      await tester.tapAt(boardCenter); // confirm black's move
      // Let the AI's (async but not isolate-bound) reply resolve.
      await tester.pumpAndSettle();

      // Turn is back to Black, meaning White (the Easy AI) already replied.
      expect(find.textContaining('Lượt: Đen'), findsOneWidget);
    },
  );
}
