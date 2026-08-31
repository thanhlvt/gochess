import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/data/settings_repo.dart';
import 'package:gochess/state/data_providers.dart';
import 'package:gochess/state/settings_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Provider overrides for widget tests: an in-memory SQLite database and
/// mocked (empty) SharedPreferences, so tests never touch the real device
/// filesystem/prefs. Every widget test that pumps `GoChessApp` or any
/// screen depending on `gameControllerProvider`/`settingsControllerProvider`
/// needs these.
Future<List<Override>> testProviderOverrides() async {
  // Each test intentionally builds its own fresh in-memory AppDatabase;
  // drift's "opened more than once" heuristic is meant to catch real
  // accidental-multiple-connections bugs in production, not this.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  return [
    settingsRepositoryProvider.overrideWithValue(SettingsRepository(prefs)),
    appDatabaseProvider.overrideWithValue(
      AppDatabase.forTesting(NativeDatabase.memory()),
    ),
  ];
}
