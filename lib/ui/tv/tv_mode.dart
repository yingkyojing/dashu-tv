import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../desktop/keyboard/player_shortcuts.dart';

/// 大叔TV 电视模式。
///
/// 电视盒子 / 遥控器 / 手柄场景下，桌面端那套键位不够用：遥控器只发
/// `Select`、`GoBack`、`MediaPlayPause` 这类按键，也没有鼠标。这里做三件事：
/// 1. 键位归一：遥控器与手柄按键翻译成 Flutter / 播放器已有的意图；
/// 2. 10-foot 尺寸：按倍率放大全局字号，三米外也看得清；
/// 3. 大屏体验：启动进全屏，静止后自动隐藏鼠标指针。
///
/// 默认关闭，可用 `--tv` 打开；打包电视版时用
/// `--dart-define=DASHU_TV_MODE=true` 作为默认值。
class TvModeConfig {
  /// 是否启用电视模式。
  final bool enabled;

  /// 全局字号倍率（1.0 表示保持桌面端原尺寸）。
  final double uiScale;

  /// 启动后是否直接进入全屏。
  final bool autoFullScreen;

  const TvModeConfig({
    required this.enabled,
    required this.uiScale,
    required this.autoFullScreen,
  });

  static const TvModeConfig disabled = TvModeConfig(
    enabled: false,
    uiScale: 1,
    autoFullScreen: false,
  );

  /// 编译期默认值：电视版打包时打开。
  static const bool compileDefaultEnabled =
      bool.fromEnvironment('DASHU_TV_MODE', defaultValue: false);

  /// 编译期默认字号倍率（Dart 只有 String/int/bool 的 fromEnvironment，
  /// 倍率以字符串注入后在运行期解析）。
  static const String compileDefaultScaleRaw =
      String.fromEnvironment('DASHU_TV_UI_SCALE', defaultValue: '1.12');

  static double get compileDefaultScale {
    final parsed = double.tryParse(compileDefaultScaleRaw);
    if (parsed == null || parsed < 1.0 || parsed > 2.0) return 1.12;
    return parsed;
  }

  /// 从启动参数解析，参数优先于编译期默认值：
  /// - `--tv` 强制启用；`--no-tv` 强制关闭
  /// - `--tv-scale=1.2` 指定字号倍率（1.0–2.0）
  /// - `--tv-windowed` 启用电视模式但不自动全屏
  static TvModeConfig fromArguments(List<String> arguments) {
    var enabled = compileDefaultEnabled;
    var scale = compileDefaultScale;
    var fullScreen = true;
    for (final argument in arguments) {
      if (argument == '--tv') {
        enabled = true;
      } else if (argument == '--no-tv') {
        enabled = false;
      } else if (argument == '--tv-windowed') {
        fullScreen = false;
      } else if (argument.startsWith('--tv-scale=')) {
        final parsed =
            double.tryParse(argument.substring('--tv-scale='.length));
        if (parsed != null && parsed >= 1.0 && parsed <= 2.0) scale = parsed;
      }
    }
    if (!enabled) return disabled;
    return TvModeConfig(
      enabled: true,
      uiScale: scale,
      autoFullScreen: fullScreen,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TvModeConfig &&
      other.enabled == enabled &&
      other.uiScale == uiScale &&
      other.autoFullScreen == autoFullScreen;

  @override
  int get hashCode => Object.hash(enabled, uiScale, autoFullScreen);
}

/// 向下暴露电视模式配置，界面层可按需（例如隐藏鼠标专属提示）读取。
class TvModeScope extends InheritedWidget {
  final TvModeConfig config;

  const TvModeScope({super.key, required this.config, required super.child});

  static TvModeConfig? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TvModeScope>()?.config;

  static bool enabledOf(BuildContext context) =>
      maybeOf(context)?.enabled ?? false;

  @override
  bool updateShouldNotify(TvModeScope oldWidget) =>
      oldWidget.config != config;
}

/// 电视模式的宿主：只做键位归一，必须挂在 MaterialApp 之外，
/// 这样任何页面、任何弹窗获得焦点后都能收到归一化后的按键。
class TvModeHost extends StatelessWidget {
  final TvModeConfig config;
  final Widget child;

  const TvModeHost({super.key, required this.config, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!config.enabled) {
      return TvModeScope(config: config, child: child);
    }
    return TvModeScope(config: config, child: TvKeyNormalizer(child: child));
  }
}

/// 电视模式的显示适配：字号倍率 + 光标自动隐藏。
/// 要挂在 MaterialApp 的 builder 里（那里才有可用的 MediaQuery）。
class TvDisplayAdapter extends StatelessWidget {
  final TvModeConfig config;
  final Widget child;

  const TvDisplayAdapter({super.key, required this.config, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!config.enabled) return child;
    return TvUiScaler(
      scale: config.uiScale,
      child: TvCursorAutoHide(child: child),
    );
  }
}

// ---------------------------------------------------------------------------
// 键位归一
// ---------------------------------------------------------------------------

class _TvActivateIntent extends Intent {
  const _TvActivateIntent();
}

class _TvDismissIntent extends Intent {
  const _TvDismissIntent();
}

enum _TvMediaAction {
  playPause,
  seekForward,
  seekBackward,
  nextEpisode,
  previousEpisode,
}

class _TvMediaIntent extends Intent {
  final _TvMediaAction action;
  const _TvMediaIntent(this.action);
}

Intent _playerIntentFor(_TvMediaAction action) => switch (action) {
      _TvMediaAction.playPause => const PlayPauseIntent(),
      _TvMediaAction.seekForward => const SeekIntent(Duration(seconds: 30)),
      _TvMediaAction.seekBackward => const SeekIntent(Duration(seconds: -30)),
      _TvMediaAction.nextEpisode => const NextEpisodeIntent(),
      _TvMediaAction.previousEpisode => const PrevEpisodeIntent(),
    };

bool _hasEditableFocus() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  return context.widget is EditableText ||
      context.findAncestorStateOfType<EditableTextState>() != null;
}

/// 把意图投递给当前焦点控件，走它上层的 Actions
/// （例如播放页自己注册的快捷键处理器）。
bool _dispatchToFocus(Intent intent) {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  Actions.maybeInvoke(context, intent);
  return true;
}

class TvKeyNormalizer extends StatelessWidget {
  final Widget child;

  const TvKeyNormalizer({super.key, required this.child});

  static final Map<ShortcutActivator, Intent> _shortcuts = {
    // 遥控器「OK / 确认」与手柄 A：激活当前焦点控件
    const SingleActivator(LogicalKeyboardKey.select): const _TvActivateIntent(),
    const SingleActivator(LogicalKeyboardKey.gameButtonA):
        const _TvActivateIntent(),
    // 遥控器「返回」与手柄 B：先退一层路由，再交给当前页的 DismissIntent
    const SingleActivator(LogicalKeyboardKey.goBack): const _TvDismissIntent(),
    const SingleActivator(LogicalKeyboardKey.browserBack):
        const _TvDismissIntent(),
    const SingleActivator(LogicalKeyboardKey.gameButtonB):
        const _TvDismissIntent(),
    // 播放键
    const SingleActivator(LogicalKeyboardKey.mediaPlayPause):
        const _TvMediaIntent(_TvMediaAction.playPause),
    const SingleActivator(LogicalKeyboardKey.mediaPlay):
        const _TvMediaIntent(_TvMediaAction.playPause),
    const SingleActivator(LogicalKeyboardKey.mediaPause):
        const _TvMediaIntent(_TvMediaAction.playPause),
    const SingleActivator(LogicalKeyboardKey.mediaStop):
        const _TvDismissIntent(),
    const SingleActivator(LogicalKeyboardKey.mediaTrackNext):
        const _TvMediaIntent(_TvMediaAction.nextEpisode),
    const SingleActivator(LogicalKeyboardKey.mediaTrackPrevious):
        const _TvMediaIntent(_TvMediaAction.previousEpisode),
    const SingleActivator(LogicalKeyboardKey.mediaFastForward):
        const _TvMediaIntent(_TvMediaAction.seekForward),
    const SingleActivator(LogicalKeyboardKey.mediaRewind):
        const _TvMediaIntent(_TvMediaAction.seekBackward),
  };

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: _shortcuts,
      child: Actions(
        actions: <Type, Action<Intent>>{
          _TvActivateIntent: CallbackAction<_TvActivateIntent>(
            onInvoke: (_) {
              if (_hasEditableFocus()) return null;
              _dispatchToFocus(const ActivateIntent());
              return null;
            },
          ),
          _TvDismissIntent: CallbackAction<_TvDismissIntent>(
            onInvoke: (_) {
              if (_hasEditableFocus()) {
                // 输入框里的返回键交给控件自己处理（例如收起软键盘）。
                return null;
              }
              if (!_dispatchToFocus(const DismissIntent())) {
                final navigator = Navigator.maybeOf(context);
                if (navigator != null && navigator.canPop()) {
                  navigator.maybePop();
                }
              }
              return null;
            },
          ),
          _TvMediaIntent: CallbackAction<_TvMediaIntent>(
            onInvoke: (intent) {
              if (_hasEditableFocus()) return null;
              _dispatchToFocus(_playerIntentFor(intent.action));
              return null;
            },
          ),
        },
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 10-foot 尺寸
// ---------------------------------------------------------------------------

/// 按倍率放大全局字号；布局按可用空间自适应，不做像素级拉伸。
class TvUiScaler extends StatelessWidget {
  final double scale;
  final Widget child;

  const TvUiScaler({super.key, required this.scale, required this.child});

  @override
  Widget build(BuildContext context) {
    if (scale == 1) return child;
    final media = MediaQuery.maybeOf(context) ??
        MediaQueryData.fromView(View.of(context));
    return MediaQuery(
      data: media.copyWith(
        textScaler:
            media.textScaler.clamp(minScaleFactor: scale, maxScaleFactor: scale),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// 光标自动隐藏
// ---------------------------------------------------------------------------

/// 鼠标静止 3 秒后隐藏指针，一动就恢复：电视上键盘/遥控器操作时
/// 不会有一支箭头停在画面中间。
class TvCursorAutoHide extends StatefulWidget {
  final Widget child;
  final Duration idleTimeout;

  const TvCursorAutoHide({
    super.key,
    required this.child,
    this.idleTimeout = const Duration(seconds: 3),
  });

  @override
  State<TvCursorAutoHide> createState() => _TvCursorAutoHideState();
}

class _TvCursorAutoHideState extends State<TvCursorAutoHide> {
  Timer? _timer;
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    if (_hidden) setState(() => _hidden = false);
    _timer = Timer(widget.idleTimeout, () {
      if (!mounted) return;
      setState(() => _hidden = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerHover: (_) => _restart(),
      onPointerMove: (_) => _restart(),
      onPointerDown: (_) => _restart(),
      child: MouseRegion(
        cursor: _hidden ? SystemMouseCursors.none : MouseCursor.defer,
        child: widget.child,
      ),
    );
  }
}
