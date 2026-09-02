import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/data/settings_repo.dart';
import 'package:gochess/state/data_providers.dart';
import 'package:gochess/state/game_config.dart';
import 'package:gochess/state/game_controller.dart';
import 'package:gochess/state/settings_controller.dart';
import 'package:gochess/ui/board/go_board_widget.dart';
import 'package:gochess/ui/screens/game_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression test for a bug where, in an AI mode, a single Undo only
/// rewound the AI's own reply - which immediately re-triggered the AI to
/// move again, so the human's move was never actually undone.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'undo against an AI reverts the human move, not just the AI reply',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final overrides = [
        settingsRepositoryProvider.overrideWithValue(SettingsRepository(prefs)),
        appDatabaseProvider.overrideWithValue(
          AppDatabase.forTesting(NativeDatabase.memory()),
        ),
      ];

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

      // Human (Black) plays a move; let the AI (White) reply.
      final boardCenter = tester.getCenter(find.byType(GoBoardWidget));
      await tester.tapAt(boardCenter);
      await tester.pump();
      await tester.tapAt(boardCenter);
      await tester.pumpAndSettle();

      // It should now be Black's turn again, with both stones on the board.
      expect(find.textContaining('Lượt: Đen'), findsOneWidget);
      expect(find.textContaining('Bắt: Đen 0 - Trắng 0'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      // A single Undo should return to the empty board with Black to move
      // again - not just swap the AI's stone for a freshly generated one.
      expect(find.textContaining('Lượt: Đen'), findsOneWidget);
      final view = ProviderScope.containerOf(
        tester.element(find.byType(GameScreen)),
      ).read(gameControllerProvider(config));
      expect(view.state.board.countStones(Stone.black), 0);
      expect(view.state.board.countStones(Stone.white), 0);
      expect(view.canUndo, isFalse);
    },
  );
}
