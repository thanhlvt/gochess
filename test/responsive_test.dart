import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/state/game_config.dart';
import 'package:gochess/ui/board/go_board_widget.dart';
import 'package:gochess/ui/screens/game_screen.dart';

import 'test_helpers.dart';

/// PLAN.md's Phase 6 calls for checking small phones and tablets. There's
/// no real device/emulator available in this environment, so this at least
/// verifies the responsive layout (LayoutBuilder-driven board sizing, the
/// portrait/landscape split in GameScreen) renders 9x9 through 19x19
/// without overflow at a small-phone size, a large tablet size, and in
/// landscape, for every game mode's panel layout.
void main() {
  Future<void> pumpAt(WidgetTester tester, Size size, GameConfig config) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final overrides = await testProviderOverrides();
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: MaterialApp(home: GameScreen(config: config)),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final boardSize in [9, 13, 19]) {
    testWidgets(
      '${boardSize}x$boardSize renders without overflow on a small phone '
      '(320x568, portrait)',
      (tester) async {
        await pumpAt(
          tester,
          const Size(320, 568),
          GameConfig(boardSize: boardSize),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(GoBoardWidget), findsOneWidget);
      },
    );

    testWidgets('${boardSize}x$boardSize renders without overflow on a tablet '
        '(1024x1366, portrait)', (tester) async {
      await pumpAt(
        tester,
        const Size(1024, 1366),
        GameConfig(boardSize: boardSize),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(GoBoardWidget), findsOneWidget);
    });
  }

  testWidgets('19x19 renders without overflow in landscape on a phone '
      '(667x375)', (tester) async {
    await pumpAt(tester, const Size(667, 375), const GameConfig(boardSize: 19));
    expect(tester.takeException(), isNull);
    expect(find.byType(GoBoardWidget), findsOneWidget);
  });

  testWidgets('table mode strip renders without overflow at a small size', (
    tester,
  ) async {
    await pumpAt(
      tester,
      const Size(320, 568),
      const GameConfig(boardSize: 19, tableMode: true),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'AI mode control panel renders without overflow on a small phone',
    (tester) async {
      // Easy specifically (not Medium/Hard): those run a real multi-second
      // search, which pumpAndSettle can't wait out (it advances Flutter's
      // fake test clock, not the wall-clock time an Isolate actually
      // computes on) - this test is only about the panel layout anyway.
      await pumpAt(
        tester,
        const Size(320, 568),
        const GameConfig(
          boardSize: 9,
          mode: GameMode.aiEasy,
          humanColor: Stone.white,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    '19x19 is still actually tappable (not just laid out) on a small phone',
    (tester) async {
      await pumpAt(
        tester,
        const Size(320, 568),
        const GameConfig(boardSize: 19),
      );

      final boardCenter = tester.getCenter(find.byType(GoBoardWidget));
      await tester.tapAt(boardCenter);
      await tester.pump();
      expect(find.textContaining('Lượt: Đen'), findsOneWidget);

      await tester.tapAt(boardCenter);
      await tester.pump();
      // Tiny cells (19x19 on a 320px-wide phone) must still register the
      // tap-confirm sequence correctly, per PLAN's "19x19 vẫn thao tác
      // được" exit criterion.
      expect(find.textContaining('Lượt: Trắng'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
