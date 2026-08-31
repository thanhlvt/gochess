import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/data/settings_repo.dart';
import 'package:gochess/ui/board/go_board_widget.dart';

/// Overridden in main.dart once SharedPreferences.getInstance() resolves.
final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  throw UnimplementedError('settingsRepositoryProvider must be overridden');
});

class SettingsController extends StateNotifier<Settings> {
  final SettingsRepository _repo;

  SettingsController(this._repo) : super(_repo.load());

  void _update(Settings Function(Settings) f) {
    state = f(state);
    _repo.save(state);
  }

  void setTheme(AppThemeMode value) => _update((s) => s.copyWith(theme: value));

  void setShowCoordinates(bool value) =>
      _update((s) => s.copyWith(showCoordinates: value));

  void setShowLastMove(bool value) =>
      _update((s) => s.copyWith(showLastMove: value));

  void setSoundEnabled(bool value) =>
      _update((s) => s.copyWith(soundEnabled: value));

  void setHapticEnabled(bool value) =>
      _update((s) => s.copyWith(hapticEnabled: value));

  void setTapMode(TapMode value) => _update((s) => s.copyWith(tapMode: value));

  void setMagnifier(MagnifierSetting value) =>
      _update((s) => s.copyWith(magnifier: value));

  void setDefaultBoardSize(int value) =>
      _update((s) => s.copyWith(defaultBoardSize: value));

  void setDefaultKomi(double value) =>
      _update((s) => s.copyWith(defaultKomi: value));

  void setScoringRule(ScoringRule value) =>
      _update((s) => s.copyWith(scoringRule: value));

  void setTableMode(bool value) => _update((s) => s.copyWith(tableMode: value));
}

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, Settings>((ref) {
      return SettingsController(ref.watch(settingsRepositoryProvider));
    });
