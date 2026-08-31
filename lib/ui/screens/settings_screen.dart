import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gochess/core/scoring.dart';
import 'package:gochess/data/settings_repo.dart';
import 'package:gochess/state/settings_controller.dart';
import 'package:gochess/ui/board/go_board_widget.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsControllerProvider);
    final controller = ref.read(settingsControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Cài đặt')),
      body: ListView(
        children: [
          const _SectionHeader('Giao diện'),
          ListTile(
            title: const Text('Giao diện sáng/tối'),
            trailing: DropdownButton<AppThemeMode>(
              value: settings.theme,
              onChanged: (v) => v != null ? controller.setTheme(v) : null,
              items: const [
                DropdownMenuItem(
                  value: AppThemeMode.system,
                  child: Text('Theo hệ thống'),
                ),
                DropdownMenuItem(
                  value: AppThemeMode.light,
                  child: Text('Sáng'),
                ),
                DropdownMenuItem(value: AppThemeMode.dark, child: Text('Tối')),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('Hiện tọa độ'),
            value: settings.showCoordinates,
            onChanged: controller.setShowCoordinates,
          ),
          SwitchListTile(
            title: const Text('Đánh dấu nước đi cuối'),
            value: settings.showLastMove,
            onChanged: controller.setShowLastMove,
          ),
          SwitchListTile(
            title: const Text('Âm thanh'),
            value: settings.soundEnabled,
            onChanged: controller.setSoundEnabled,
          ),
          SwitchListTile(
            title: const Text('Rung phản hồi (haptic)'),
            value: settings.hapticEnabled,
            onChanged: controller.setHapticEnabled,
          ),
          const _SectionHeader('Thao tác chạm'),
          ListTile(
            title: const Text('Kiểu đặt quân'),
            subtitle: const Text('Chạm 2 lần để xác nhận, hoặc giữ và kéo thả'),
            trailing: DropdownButton<TapMode>(
              value: settings.tapMode,
              onChanged: (v) => v != null ? controller.setTapMode(v) : null,
              items: const [
                DropdownMenuItem(
                  value: TapMode.confirm,
                  child: Text('Chạm 2 lần'),
                ),
                DropdownMenuItem(value: TapMode.drag, child: Text('Kéo thả')),
              ],
            ),
          ),
          ListTile(
            title: const Text('Kính lúp (bàn lớn)'),
            trailing: DropdownButton<MagnifierSetting>(
              value: settings.magnifier,
              onChanged: (v) => v != null ? controller.setMagnifier(v) : null,
              items: const [
                DropdownMenuItem(
                  value: MagnifierSetting.auto,
                  child: Text('Tự động'),
                ),
                DropdownMenuItem(
                  value: MagnifierSetting.on,
                  child: Text('Luôn bật'),
                ),
                DropdownMenuItem(
                  value: MagnifierSetting.off,
                  child: Text('Tắt'),
                ),
              ],
            ),
          ),
          const _SectionHeader('Ván mới mặc định'),
          ListTile(
            title: const Text('Cỡ bàn mặc định'),
            trailing: DropdownButton<int>(
              value: settings.defaultBoardSize,
              onChanged: (v) =>
                  v != null ? controller.setDefaultBoardSize(v) : null,
              items: const [
                DropdownMenuItem(value: 9, child: Text('9x9')),
                DropdownMenuItem(value: 13, child: Text('13x13')),
                DropdownMenuItem(value: 19, child: Text('19x19')),
              ],
            ),
          ),
          ListTile(
            title: const Text('Komi mặc định'),
            trailing: DropdownButton<double>(
              value: settings.defaultKomi,
              onChanged: (v) => v != null ? controller.setDefaultKomi(v) : null,
              items: const [
                DropdownMenuItem(value: 0.5, child: Text('0.5')),
                DropdownMenuItem(value: 6.5, child: Text('6.5')),
                DropdownMenuItem(value: 7.5, child: Text('7.5')),
              ],
            ),
          ),
          ListTile(
            title: const Text('Luật đếm điểm mặc định'),
            trailing: DropdownButton<ScoringRule>(
              value: settings.scoringRule,
              onChanged: (v) => v != null ? controller.setScoringRule(v) : null,
              items: const [
                DropdownMenuItem(
                  value: ScoringRule.chinese,
                  child: Text('Trung Quốc'),
                ),
                DropdownMenuItem(
                  value: ScoringRule.japanese,
                  child: Text('Nhật Bản'),
                ),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('Chế độ ngồi đối diện (table mode) mặc định'),
            value: settings.tableMode,
            onChanged: controller.setTableMode,
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
