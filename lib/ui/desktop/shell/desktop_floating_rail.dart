import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/app_palette.dart';
import '../../theme/app_tokens.dart';
import '../components/curtain_button.dart';
import '../dialogs/app_dialog.dart';
import '../widgets/focus_ring.dart';
import '../window/desktop_window_manager.dart';
import 'curtain_navigation.dart';

/// 悬浮侧栏宽度，与正文让位宽度（[floatingRailInset]）。
const double kFloatingRailWidth = 56;
const double kFloatingRailGutter = 8;

/// 两组胶囊之间的间距（第十批：侧栏拆成「导航组 + 设置组」两段）。
const double kFloatingRailGroupGap = 10;

/// 正文需要让出的横向空间（栏宽 + 外边距 + 呼吸位）。
double floatingRailInset() => kFloatingRailWidth + kFloatingRailGutter * 2;

/// 告诉正文「当前页面没有顶栏」：`desktopTitleBarHeightOf` 返回 0，
/// 页面不再为顶栏预留高度。
///
/// 第十批：除了悬浮侧栏的页面，剧集详情页也去掉了顶栏（改成左上角圆形返回
/// 按钮），两者都属于「无顶栏」，因此都通过这里上报。
class FloatingShellScope extends InheritedWidget {
  const FloatingShellScope({
    super.key,
    required this.chromeFree,
    this.railInset = 0,
    required super.child,
  });

  final bool chromeFree;

  /// 第十一批：页面为了「画面铺到侧栏底下」而不再由窗口框让位时，
  /// 把侧栏占用的横向空间下发，页面自己给文字/海报行补上这段内边距，
  /// 保证内容位置与让位时完全一致。0 表示无需补偿。
  final double railInset;

  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<FloatingShellScope>()
          ?.chromeFree ??
      false;

  static double railInsetOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<FloatingShellScope>()
          ?.railInset ??
      0;

  @override
  bool updateShouldNotify(FloatingShellScope oldWidget) =>
      chromeFree != oldWidget.chromeFree || railInset != oldWidget.railInset;
}

/// 浮在画面上的竖排导航栏：导航、搜索、站源、推送、设置与窗口三键。
///
/// 第十批：整条栏的背景改成**完全透明**，图标收进两段半透明胶囊里
/// （上段导航 + 内容工具，下段设置 + 窗口三键），壁画/海报可以透过侧栏
/// 直接看到；同时去掉了「深浅色切换」和「换到另一侧」两个按钮。
class DesktopFloatingRail extends StatefulWidget {
  const DesktopFloatingRail({
    super.key,
    required this.destination,
    required this.onNavigate,
    this.onSearch,
    this.onSiteSelector,
    this.onSettings,
    this.onPush,
    required this.windowManager,
  });

  final CurtainDestination destination;
  final ValueChanged<CurtainDestination> onNavigate;
  final ValueChanged<String>? onSearch;
  final VoidCallback? onSiteSelector;
  final VoidCallback? onSettings;
  final VoidCallback? onPush;
  final DesktopWindowManager windowManager;

  @override
  State<DesktopFloatingRail> createState() => _DesktopFloatingRailState();
}

class _DesktopFloatingRailState extends State<DesktopFloatingRail> {
  /// 第九批：去掉「悬停展开」。
  ///
  /// 展开会让整列图标的位置上下跳动：鼠标原本指着「片库」，面板一展开指针下
  /// 变成了「首页」，点一下就跳到别的页面（片库点海报跳首页、点站源没反应都是
  /// 这个原因）。现在侧栏宽度恒定，名称改由悬停 tooltip 显示，点哪就是哪。
  static IconData _destinationIcon(CurtainDestination destination) =>
      switch (destination) {
        CurtainDestination.home => Icons.home_rounded,
        CurtainDestination.catalog => Icons.video_library_rounded,
        CurtainDestination.live => Icons.live_tv_rounded,
        CurtainDestination.library => Icons.bookmark_rounded,
      };

  Future<void> _openSearch() async {
    final onSearch = widget.onSearch;
    if (onSearch == null) return;
    final keyword = await showAppDialog<String>(
      context: context,
      barrierLabel: '关闭搜索',
      builder: (_) => const _RailSearchDialog(),
    );
    if (!mounted || keyword == null) return;
    onSearch(keyword);
  }

  @override
  Widget build(BuildContext context) {
    final nav = <Widget>[
      for (final destination in CurtainDestination.values)
        _RailItem(
          key: ValueKey('rail-nav-${destination.name}'),
          icon: _destinationIcon(destination),
          label: destination.label,
          selected: widget.destination == destination,
          onTap: () => widget.onNavigate(destination),
        ),
    ];

    final tools = <Widget>[
      if (widget.onSearch != null)
        _RailItem(
          key: const ValueKey('rail-search'),
          icon: Icons.search_rounded,
          label: '搜索',
          tooltip: '搜索影视（Ctrl+K 也可）',
          onTap: _openSearch,
        ),
      if (widget.onSiteSelector != null)
        _RailItem(
          key: const ValueKey('rail-site-selector'),
          icon: Icons.dns_rounded,
          label: '站源',
          tooltip: '切换影视源 / 直播源',
          onTap: widget.onSiteSelector!,
        ),
      if (widget.onPush != null)
        _RailItem(
          key: const ValueKey('rail-push'),
          icon: Icons.send_rounded,
          label: '推送',
          tooltip: '直链推送与 WebDAV',
          onTap: widget.onPush!,
        ),
    ];

    final utilities = <Widget>[
      if (widget.onSettings != null)
        _RailItem(
          key: const ValueKey('rail-settings'),
          icon: Icons.settings_rounded,
          label: '设置',
          tooltip: '设置中心',
          onTap: widget.onSettings!,
        ),
    ];

    final windowButtons = <Widget>[
      _RailItem(
        key: const ValueKey('rail-window-minimize'),
        icon: Icons.remove_rounded,
        label: '最小化',
        onTap: () => widget.windowManager.minimize(),
      ),
      _RailItem(
        key: const ValueKey('rail-window-maximize'),
        icon: Icons.crop_square_rounded,
        label: '最大化 / 还原',
        onTap: () => widget.windowManager.toggleMaximize(),
      ),
      _RailItem(
        key: const ValueKey('rail-window-close'),
        icon: Icons.close_rounded,
        label: '关闭',
        danger: true,
        onTap: () => widget.windowManager.close(),
      ),
    ];

    // 第十一批：去掉侧栏顶部的 TV 标识，只留一条窄拖动带 ——
    // 按住可移动窗口，双击切换最大化。
    final dragHandle = MouseRegion(
      cursor: SystemMouseCursors.move,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) => widget.windowManager.startDragging(),
        onDoubleTap: () => widget.windowManager.toggleMaximize(),
        child: const SizedBox(height: 10, width: double.infinity),
      ),
    );

    final palette = context.palette;
    Widget divider() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      child: Divider(
        height: 1,
        thickness: 0.7,
        color: palette.lineStrong.withValues(alpha: 0.5),
      ),
    );

    return SizedBox(
      width: kFloatingRailWidth,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: (MediaQuery.sizeOf(context).height - 40).clamp(
            260.0,
            920.0,
          ),
        ),
        // 第十一批：侧栏改成垂直居中后，这里必须「按内容收缩」而不是撑满
        // 可用高度 —— 单子滚动视图会吃掉整列高度，内容仍贴顶，看起来就偏上。
        // 换成 shrinkWrap 的列表：够高时按内容收缩（外层 Align 才能真居中），
        // 窗口太矮时照旧可滚动。
        child: ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const ClampingScrollPhysics(),
          children: [
            _RailCapsule(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  dragHandle,
                  ...nav,
                  divider(),
                  ...tools,
                  const SizedBox(height: 5),
                ],
              ),
            ),
            const SizedBox(height: kFloatingRailGroupGap),
            _RailCapsule(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 5),
                  ...utilities,
                  divider(),
                  ...windowButtons,
                  const SizedBox(height: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 侧栏的分组胶囊：一层半透明底色 + 细描边，没有整条栏的实底，
/// 后面的画面（壁画 / 海报）可以直接透出来。
class _RailCapsule extends StatelessWidget {
  const _RailCapsule({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final light = Theme.of(context).brightness == Brightness.light;
    return Container(
      decoration: BoxDecoration(
        color: palette.panel.withValues(alpha: light ? 0.58 : 0.46),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: palette.lineStrong.withValues(alpha: 0.55),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: light ? 0.10 : 0.26),
            blurRadius: 22,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: child,
    );
  }
}

class _RailItem extends StatefulWidget {
  const _RailItem({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.tooltip,
    this.selected = false,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final String? tooltip;
  final VoidCallback onTap;
  final bool selected;
  final bool danger;

  @override
  State<_RailItem> createState() => _RailItemState();
}

class _RailItemState extends State<_RailItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final active = widget.selected;
    final foreground = widget.danger
        ? (_hovered ? Colors.white : palette.danger)
        : active
        ? palette.onAccent
        : _hovered
        ? palette.textTitle
        : palette.textBody;

    final background = active
        ? palette.ink
        : widget.danger && _hovered
        ? palette.dangerFill
        : _hovered
        ? palette.hover.withValues(alpha: 0.55)
        : Colors.transparent;

    final content = AnimatedContainer(
      duration: AppMotion.durationOf(context, AppMotion.fast),
      height: 40,
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(active ? 20 : 14),
      ),
      child: Icon(widget.icon, size: 20, color: foreground),
    );

    final label = widget.tooltip ?? widget.label;
    Widget body = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: content,
      ),
    );
    body = Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 600),
      child: body,
    );
    return FocusRing(
      borderRadius: BorderRadius.circular(AppRadii.md),
      onTap: widget.onTap,
      semanticLabel: widget.label,
      child: body,
    );
  }
}

/// 侧栏的搜索入口：填片名回车即搜（默认聚焦输入框）。
class _RailSearchDialog extends StatefulWidget {
  const _RailSearchDialog();

  @override
  State<_RailSearchDialog> createState() => _RailSearchDialogState();
}

class _RailSearchDialogState extends State<_RailSearchDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final keyword = _controller.text.trim();
    if (keyword.isEmpty) return;
    Navigator.of(context).pop(keyword);
  }

  @override
  Widget build(BuildContext context) {
    return CurtainDialog(
      title: '搜索影视',
      width: 520,
      onClose: () => Navigator.of(context).pop(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const ValueKey('rail-search-field'),
            controller: _controller,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            style: TextStyle(
              color: AppPalette.of(context).textMain,
              fontSize: AppType.label,
            ),
            decoration: InputDecoration(
              hintText: '输入片名，回车搜索',
              prefixIcon: Icon(
                Icons.search_rounded,
                size: 18,
                color: AppPalette.of(context).textSub,
              ),
              isDense: true,
              filled: true,
              fillColor: AppPalette.of(context).card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadii.md),
              ),
            ),
          ),
        ],
      ),
      actions: [
        CurtainButton(
          label: '取消',
          variant: CurtainButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        CurtainButton(
          key: const ValueKey('rail-search-submit'),
          label: '搜索',
          autofocus: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}
