import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/data/game_repo.dart';

/// Overridden in main.dart with the single app-wide [AppDatabase] instance.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('appDatabaseProvider must be overridden');
});

final gameRepositoryProvider = Provider<GameRepository>((ref) {
  return GameRepository(ref.watch(appDatabaseProvider));
});
