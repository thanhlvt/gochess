import 'package:gochess/core/scoring.dart';
import 'package:gochess/ui/board/go_board_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode { system, light, dark }

enum MagnifierSetting { auto, on, off }

/// All user-configurable settings in one immutable snapshot, per
/// CLAUDE.md's "Settings" section. UI reads this reactively via
/// `settingsControllerProvider` - never reads SharedPreferences directly.
class Settings {
  final AppThemeMode theme;
  final bool showCoordinates;
  final bool showLastMove;
  final bool soundEnabled;
  final bool hapticEnabled;
  final TapMode tapMode;
  final MagnifierSetting magnifier;
  final int defaultBoardSize;
  final double defaultKomi;
  final ScoringRule scoringRule;
  final bool tableMode;

  const Settings({
    required this.theme,
    required this.showCoordinates,
    required this.showLastMove,
    required this.soundEnabled,
    required this.hapticEnabled,
    required this.tapMode,
    required this.magnifier,
    required this.defaultBoardSize,
    required this.defaultKomi,
    required this.scoringRule,
    required this.tableMode,
  });

  static const defaults = Settings(
    theme: AppThemeMode.system,
    showCoordinates: true,
    showLastMove: true,
    soundEnabled: true,
    hapticEnabled: true,
    tapMode: TapMode.confirm,
    magnifier: MagnifierSetting.auto,
    defaultBoardSize: 9,
    defaultKomi: 6.5,
    scoringRule: ScoringRule.chinese,
    tableMode: false,
  );

  Settings copyWith({
    AppThemeMode? theme,
    bool? showCoordinates,
    bool? showLastMove,
    bool? soundEnabled,
    bool? hapticEnabled,
    TapMode? tapMode,
    MagnifierSetting? magnifier,
    int? defaultBoardSize,
    double? defaultKomi,
    ScoringRule? scoringRule,
    bool? tableMode,
  }) {
    return Settings(
      theme: theme ?? this.theme,
      showCoordinates: showCoordinates ?? this.showCoordinates,
      showLastMove: showLastMove ?? this.showLastMove,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticEnabled: hapticEnabled ?? this.hapticEnabled,
      tapMode: tapMode ?? this.tapMode,
      magnifier: magnifier ?? this.magnifier,
      defaultBoardSize: defaultBoardSize ?? this.defaultBoardSize,
      defaultKomi: defaultKomi ?? this.defaultKomi,
      scoringRule: scoringRule ?? this.scoringRule,
      tableMode: tableMode ?? this.tableMode,
    );
  }
}

/// Reads/writes [Settings] to shared_preferences under a single `settings.`
/// key prefix, centralized here so no string keys are scattered elsewhere.
class SettingsRepository {
  static const _keyTheme = 'settings.theme';
  static const _keyShowCoordinates = 'settings.showCoordinates';
  static const _keyShowLastMove = 'settings.showLastMove';
  static const _keySoundEnabled = 'settings.soundEnabled';
  static const _keyHapticEnabled = 'settings.hapticEnabled';
  static const _keyTapMode = 'settings.tapMode';
  static const _keyMagnifier = 'settings.magnifier';
  static const _keyDefaultBoardSize = 'settings.defaultBoardSize';
  static const _keyDefaultKomi = 'settings.defaultKomi';
  static const _keyScoringRule = 'settings.scoringRule';
  static const _keyTableMode = 'settings.tableMode';

  final SharedPreferences _prefs;

  const SettingsRepository(this._prefs);

  Settings load() {
    final d = Settings.defaults;
    return Settings(
      theme: _enumFromName(
        AppThemeMode.values,
        _prefs.getString(_keyTheme),
        d.theme,
      ),
      showCoordinates: _prefs.getBool(_keyShowCoordinates) ?? d.showCoordinates,
      showLastMove: _prefs.getBool(_keyShowLastMove) ?? d.showLastMove,
      soundEnabled: _prefs.getBool(_keySoundEnabled) ?? d.soundEnabled,
      hapticEnabled: _prefs.getBool(_keyHapticEnabled) ?? d.hapticEnabled,
      tapMode: _enumFromName(
        TapMode.values,
        _prefs.getString(_keyTapMode),
        d.tapMode,
      ),
      magnifier: _enumFromName(
        MagnifierSetting.values,
        _prefs.getString(_keyMagnifier),
        d.magnifier,
      ),
      defaultBoardSize:
          _prefs.getInt(_keyDefaultBoardSize) ?? d.defaultBoardSize,
      defaultKomi: _prefs.getDouble(_keyDefaultKomi) ?? d.defaultKomi,
      scoringRule: _enumFromName(
        ScoringRule.values,
        _prefs.getString(_keyScoringRule),
        d.scoringRule,
      ),
      tableMode: _prefs.getBool(_keyTableMode) ?? d.tableMode,
    );
  }

  Future<void> save(Settings s) async {
    await Future.wait([
      _prefs.setString(_keyTheme, s.theme.name),
      _prefs.setBool(_keyShowCoordinates, s.showCoordinates),
      _prefs.setBool(_keyShowLastMove, s.showLastMove),
      _prefs.setBool(_keySoundEnabled, s.soundEnabled),
      _prefs.setBool(_keyHapticEnabled, s.hapticEnabled),
      _prefs.setString(_keyTapMode, s.tapMode.name),
      _prefs.setString(_keyMagnifier, s.magnifier.name),
      _prefs.setInt(_keyDefaultBoardSize, s.defaultBoardSize),
      _prefs.setDouble(_keyDefaultKomi, s.defaultKomi),
      _prefs.setString(_keyScoringRule, s.scoringRule.name),
      _prefs.setBool(_keyTableMode, s.tableMode),
    ]);
  }
}

T _enumFromName<T extends Enum>(List<T> values, String? name, T fallback) {
  if (name == null) return fallback;
  for (final v in values) {
    if (v.name == name) return v;
  }
  return fallback;
}
