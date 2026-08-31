import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Writes [sgf] to a temp file named `go_YYYYMMDD_HHmm_<boardSize>x<boardSize>.sgf`
/// and opens the platform share sheet for it, per local-persistence skill.
Future<void> exportSgf({required String sgf, required int boardSize}) async {
  final now = DateTime.now();
  String two(int n) => n.toString().padLeft(2, '0');
  final fileName =
      'go_${now.year}${two(now.month)}${two(now.day)}_'
      '${two(now.hour)}${two(now.minute)}_${boardSize}x$boardSize.sgf';

  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, fileName));
  await file.writeAsString(sgf);

  await Share.shareXFiles([XFile(file.path)], subject: fileName);
}
