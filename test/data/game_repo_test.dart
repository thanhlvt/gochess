import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gochess/core/board.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/data/database.dart';
import 'package:gochess/data/game_repo.dart';
import 'package:gochess/state/game_config.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late GameRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = GameRepository(db);
  });

  tearDown(() => db.close());

  const config = GameConfig(
    boardSize: 9,
    mode: GameMode.aiMedium,
    humanColor: Stone.white,
    scoringRule: ScoringRule.japanese,
  );

  test(
    'createGame stores an in_progress row with the right metadata',
    () async {
      final id = await repo.createGame(
        config: config,
        komi: 6.5,
        sgf: '(;GM[1]SZ[9])',
      );

      final row = await repo.latestInProgress();
      expect(row, isNotNull);
      expect(row!.id, id);
      expect(row.boardSize, 9);
      expect(row.gameMode, 'aiMedium');
      expect(row.humanColor, 'white');
      expect(row.komi, 6.5);
      expect(row.scoringRule, 'japanese');
      expect(row.status, 'in_progress');
      expect(row.result, isNull);
    },
  );

  test(
    'updateProgress overwrites the SGF and can mark a game finished',
    () async {
      final id = await repo.createGame(
        config: config,
        komi: 6.5,
        sgf: '(;GM[1]SZ[9])',
      );

      await repo.updateProgress(
        id: id,
        sgf: '(;GM[1]SZ[9];B[ee])',
        finished: false,
      );
      var row = await repo.latestInProgress();
      expect(row!.movesSgf, '(;GM[1]SZ[9];B[ee])');
      expect(row.status, 'in_progress');

      await repo.updateProgress(
        id: id,
        sgf: '(;GM[1]SZ[9];B[ee])',
        finished: true,
        result: 'B+3.5',
      );
      expect(await repo.latestInProgress(), isNull); // no longer in_progress

      final history = await repo.history();
      expect(history, hasLength(1));
      expect(history.single.result, 'B+3.5');
    },
  );

  test(
    'abandon() removes a game from latestInProgress without deleting it',
    () async {
      final id = await repo.createGame(
        config: config,
        komi: 6.5,
        sgf: '(;GM[1]SZ[9])',
      );
      await repo.abandon(id);

      expect(await repo.latestInProgress(), isNull);
      expect(await repo.history(), isEmpty); // abandoned, not finished
    },
  );

  test('latestInProgress prefers the most recently updated game', () async {
    final firstId = await repo.createGame(
      config: config,
      komi: 6.5,
      sgf: '(;GM[1]SZ[9])',
    );
    // drift's default DateTime column stores unix-seconds precision, so
    // the gap needs to cross a full second to guarantee distinct values.
    await Future<void>.delayed(const Duration(seconds: 1, milliseconds: 100));
    final secondId = await repo.createGame(
      config: config,
      komi: 6.5,
      sgf: '(;GM[1]SZ[13])',
    );

    final latest = await repo.latestInProgress();
    expect(latest!.id, secondId);
    expect(latest.id, isNot(firstId));
  });

  test(
    'configFromRow reconstructs the config a row was created with',
    () async {
      final id = await repo.createGame(
        config: config,
        komi: 6.5,
        sgf: '(;GM[1]SZ[9])',
      );
      final row = await repo.latestInProgress();
      final rebuilt = configFromRow(row!);

      expect(rebuilt.boardSize, config.boardSize);
      expect(rebuilt.mode, config.mode);
      expect(rebuilt.humanColor, config.humanColor);
      expect(rebuilt.scoringRule, config.scoringRule);
      expect(rebuilt.resumeGameId, id);
      expect(rebuilt.resumeSgf, row.movesSgf);
    },
  );

  test(
    'configFromRow defaults humanColor to black for pvp (null column)',
    () async {
      const pvpConfig = GameConfig(boardSize: 9);
      await repo.createGame(config: pvpConfig, komi: 6.5, sgf: '(;GM[1]SZ[9])');
      final row = await repo.latestInProgress();
      expect(row!.humanColor, isNull);
      expect(configFromRow(row).humanColor, Stone.black);
    },
  );
}
