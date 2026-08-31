import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/data/settings_repo.dart';
import 'package:gochess/ui/board/go_board_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('load() returns defaults when nothing has been saved yet', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = SettingsRepository(prefs);
    final settings = repo.load();

    expect(settings.theme, Settings.defaults.theme);
    expect(settings.showCoordinates, Settings.defaults.showCoordinates);
    expect(settings.tapMode, Settings.defaults.tapMode);
    expect(settings.defaultBoardSize, Settings.defaults.defaultBoardSize);
    expect(settings.defaultKomi, Settings.defaults.defaultKomi);
    expect(settings.scoringRule, Settings.defaults.scoringRule);
  });

  test('save() then load() round-trips every field', () async {
    final prefs = await SharedPreferences.getInstance();
    final repo = SettingsRepository(prefs);

    final custom = Settings.defaults.copyWith(
      theme: AppThemeMode.dark,
      showCoordinates: false,
      showLastMove: false,
      soundEnabled: false,
      hapticEnabled: false,
      tapMode: TapMode.drag,
      magnifier: MagnifierSetting.off,
      defaultBoardSize: 19,
      defaultKomi: 0.5,
      scoringRule: ScoringRule.japanese,
      tableMode: true,
    );
    await repo.save(custom);

    // A fresh repository instance backed by the same SharedPreferences
    // (simulating a new app launch) must see the saved values.
    final reloaded = SettingsRepository(prefs).load();
    expect(reloaded.theme, AppThemeMode.dark);
    expect(reloaded.showCoordinates, isFalse);
    expect(reloaded.showLastMove, isFalse);
    expect(reloaded.soundEnabled, isFalse);
    expect(reloaded.hapticEnabled, isFalse);
    expect(reloaded.tapMode, TapMode.drag);
    expect(reloaded.magnifier, MagnifierSetting.off);
    expect(reloaded.defaultBoardSize, 19);
    expect(reloaded.defaultKomi, 0.5);
    expect(reloaded.scoringRule, ScoringRule.japanese);
    expect(reloaded.tableMode, isTrue);
  });

  test('keys are namespaced under settings.* as documented', () async {
    final prefs = await SharedPreferences.getInstance();
    await SettingsRepository(prefs).save(Settings.defaults);
    for (final key in prefs.getKeys()) {
      expect(key, startsWith('settings.'));
    }
  });
}
