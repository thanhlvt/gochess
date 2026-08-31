import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/data/settings_repo.dart';
import 'package:gochess/main.dart';
import 'package:gochess/state/data_providers.dart';
import 'package:gochess/state/settings_controller.dart';
import 'package:gochess/ui/board/go_board_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Exercises the actual promise of Phase 5's auto-save: a move made before
/// the app "dies" must still be there after a fresh app launch. This backs
/// the two provider scopes below with the *same* underlying AppDatabase
/// (an in-memory one, so the test doesn't touch the real filesystem) to
/// simulate that restart, rather than relying on the real sqlite file.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  testWidgets(
    'a move played is still there after simulating an app restart, and the '
    'home screen offers to resume it',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      final overrides = [
        settingsRepositoryProvider.overrideWithValue(SettingsRepository(prefs)),
        appDatabaseProvider.overrideWithValue(db),
      ];

      // "Session 1": start the app, start a PvP game, play one move.
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const GoChessApp()),
      );
      await tester.ensureVisible(find.text('Bắt đầu ván mới'));
      await tester.tap(find.text('Bắt đầu ván mới'));
      await tester.pumpAndSettle();

      final boardCenter = tester.getCenter(find.byType(GoBoardWidget));
      await tester.tapAt(boardCenter);
      await tester.pump();
      await tester.tapAt(boardCenter);
      await tester.pump();
      expect(find.textContaining('Lượt: Trắng'), findsOneWidget);
      // Let the fire-and-forget auto-save future actually complete.
      await tester.pumpAndSettle();

      // "Session 2": a brand new widget tree/ProviderScope, same database -
      // simulating the app having been killed and relaunched.
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const GoChessApp()),
      );
      await tester.pumpAndSettle();

      final resumeCard = find.textContaining('Tiếp tục ván');
      expect(resumeCard, findsOneWidget);

      await tester.tap(resumeCard);
      await tester.pumpAndSettle();

      // The resumed game should show White to move (the one move survived)
      // rather than starting over from an empty board with Black to move.
      expect(find.text('9x9 Go'), findsOneWidget);
      expect(find.textContaining('Lượt: Trắng'), findsOneWidget);
    },
  );
}
