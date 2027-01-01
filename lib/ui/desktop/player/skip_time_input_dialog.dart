import 'package:flutter/material.dart';

import '../../theme/app_palette.dart';
import '../../theme/app_tokens.dart';
import '../components/curtain_button.dart';
import '../dialogs/app_dialog.dart';
import '../widgets/focus_ring.dart';

/// 「片头 / 片尾」手动输入时长：返回秒数，取消返回 null。
///
/// 输入规则：`90`（纯秒）、`1:30`（分:秒）、`01:02:03`（时:分:秒）、
/// `90s` / `90秒` / `1分30秒` 都认；超过 [maxSeconds] 时按 [maxSeconds] 截断。
Future<int?> showSkipTimeInputDialog({
  required BuildContext context,
  required String title,
  required String description,
  required int initialSeconds,
  int? maxSeconds,
  List<int> presets = const [30, 60, 90, 120, 300],
}) => showAppDialog<int>(
  context: context,
  barrierLabel: '关闭时间输入',
  builder: (dialog) => _SkipTimeInputDialog(
    title: title,
    description: description,
    initialSeconds: initialSeconds,
    maxSeconds: maxSeconds,
    presets: presets,
  ),
);

/// 解析时长文本为秒；无法识别返回 null。
int? parseSkipTimeInput(String raw) {
  var text = raw.trim().replaceAll('：', ':').replaceAll(' ', '');
  if (text.isEmpty) return null;
  text = text.replaceAll(RegExp(r'[，,]+$'), '');
  // 中文写法：1时2分3秒 / 2分30秒 / 90秒
  if (text.contains('时') || text.contains('分') || text.endsWith('秒')) {
    final hour = RegExp(r'(\d+(?:\.\d+)?)\s*(?:小时|时|h)', caseSensitive: false)
        .firstMatch(text);
    final minute = RegExp(r'(\d+(?:\.\d+)?)\s*(?:分钟|分|m)', caseSensitive: false)
        .firstMatch(text);
    final second = RegExp(r'(\d+(?:\.\d+)?)\s*(?:秒钟|秒|s)', caseSensitive: false)
        .firstMatch(text);
    if (hour == null && minute == null && second == null) return null;
    final total =
        (double.tryParse(hour?.group(1) ?? '0') ?? 0) * 3600 +
        (double.tryParse(minute?.group(1) ?? '0') ?? 0) * 60 +
        (double.tryParse(second?.group(1) ?? '0') ?? 0);
    return total <= 0 ? null : total.round();
  }
  text = text.replaceAll(RegExp(r'(?:s|秒)$', caseSensitive: false), '');
  final parts = text.split(':');
  if (parts.length > 3) return null;
  var total = 0.0;
  for (final part in parts) {
    final value = part.isEmpty ? 0.0 : double.tryParse(part);
    if (value == null || value < 0) return null;
    total = total * 60 + value;
  }
  return total <= 0 ? null : total.round();
}

/// 秒数转为输入框里的 `mm:ss` / `h:mm:ss` 文本。
String formatSkipTimeInput(int seconds) {
  final safe = seconds < 0 ? 0 : seconds;
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final rest = safe % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = rest.toString().padLeft(2, '0');
  return hours > 0 ? '$hours:$mm:$ss' : '$mm:$ss';
}

class _SkipTimeInputDialog extends StatefulWidget {
  const _SkipTimeInputDialog({
    required this.title,
    required this.description,
    required this.initialSeconds,
    required this.maxSeconds,
    required this.presets,
  });

  final String title, description;
  final int initialSeconds;
  final int? maxSeconds;
  final List<int> presets;

  @override
  State<_SkipTimeInputDialog> createState() => _SkipTimeInputDialogState();
}

class _SkipTimeInputDialogState extends State<_SkipTimeInputDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialSeconds > 0
          ? formatSkipTimeInput(widget.initialSeconds)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit([int? overrideSeconds]) {
    final seconds = overrideSeconds ?? parseSkipTimeInput(_controller.text);
    if (seconds == null || seconds <= 0) {
      setState(() => _error = '请填写时长，例如 90、1:30 或 01:02:03');
      return;
    }
    final max = widget.maxSeconds;
    if (max != null && max > 0 && seconds >= max) {
      setState(() => _error = '不能超过影片总时长 ${formatSkipTimeInput(max)}');
      return;
    }
    Navigator.of(context).pop(seconds);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return CurtainDialog(
      title: widget.title,
      width: 460,
      onClose: () => Navigator.of(context).pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.description,
            style: TextStyle(color: p.textSub, fontSize: AppType.label, height: 1.5),
          ),
          const SizedBox(height: AppSpacing.md),
          CurtainDialogField(
            label: '跳过时长',
            controller: _controller,
            hint: '例如 90、1:30、01:02:03',
            helper: '支持纯秒数、分:秒、时:分:秒；回车确认',
            icon: Icons.schedule_rounded,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final preset in widget.presets)
                FocusOutline(
                  radius: AppRadii.pill,
                  child: ActionChip(
                    label: Text(_presetLabel(preset)),
                    onPressed: () {
                      _controller.text = formatSkipTimeInput(preset);
                      _submit(preset);
                    },
                  ),
                ),
            ],
          ),
          if (_error case final error?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              error,
              key: const ValueKey('skip-time-error'),
              style: TextStyle(color: p.danger, fontSize: AppType.caption),
            ),
          ],
        ],
      ),
      actions: [
        CurtainButton(
          label: '取消',
          variant: CurtainButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        CurtainButton(
          key: const ValueKey('skip-time-confirm'),
          label: '确定',
          onPressed: _submit,
        ),
      ],
    );
  }

  String _presetLabel(int seconds) =>
      seconds % 60 == 0 ? '${seconds ~/ 60} 分钟' : '$seconds 秒';
}
