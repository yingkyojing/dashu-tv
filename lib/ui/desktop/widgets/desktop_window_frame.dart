import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/settings/models/appearance_preferences.dart';
import '../window/desktop_window_manager.dart';
import '../../theme/app_palette.dart';
import '../../theme/liquid_glass.dart';
import '../../theme/app_appearance.dart';
import 'desktop_title_bar.dart';
import 'artwork_title_bar_style.dart';
import '../shell/desktop_floating_rail.dart'
    show FloatingShellScope, floatingRailInset, kFloatingRailGutter;
import 'home_search_bar_host.dart' show TitleBarControlScope;

/// The detail page measures its header; the frame owns the caption's palette.
class DetailArtworkChanged extends Notification {
  const DetailArtworkChanged(this.visible);

  final bool visible;
}

class DetailArtworkPaletteChanged extends Notification {
  const DetailArtworkPaletteChanged(this.sample, {this.regions});

  final Color? sample;
  final ArtworkTitleBarSample? regions;
}

class DesktopWindowFrame extends StatelessWidget {
  final DesktopWindowManager windowManager;
  final Widget child;
  final String? activeSiteName;
  final String? activeSiteIcon;
  final Map<String, String>? activeSiteHeaders;
  final Widget? configSourceMenu;
  final VoidCallback? onSettingsPressed;
  final AppThemeMode? themeMode;
  final ValueChanged<AppThemeMode>? onThemeChanged;
  final VoidCallback? onSiteSelectorPressed;
  final Widget? searchBar;
  final VoidCallback? onRefresh;
  final bool refreshBusy;
  final bool sidebarCollapsed;
  final VoidCallback? onSidebarToggle;
  final VoidCallback? onDetailBack;
  final Widget? navigation;
  final VoidCallback? onPush, onSettingsBack, onFocusSearch;
  final VoidCallback? onClassicCatalog;
  final bool welcome, underlay, overArtwork;

  /// 悬浮侧栏（第 8 批）：非空时不再渲染顶栏，正文按侧栏宽度让位。
  final Widget? floatingRail;
  final bool railOnLeft;

  /// 第十一批：首页要求「画面铺到侧栏底下」（壁画/海报全出血到窗口左缘），
  /// 这时窗口框不再给正文留出侧栏宽度，改由页面自己补齐文字内边距。
  final bool railContentBleed;

  /// 第十批：剧集详情页也不再显示顶栏，改成左上角圆形返回按钮 +
  /// 右上角悬浮窗口三键（悬浮侧栏这一套外观下才为 true）。
  final bool detailChromeFloating;
  final Color? artworkSample;
  final ArtworkTitleBarSample? artworkRegions;
  final ValueListenable<ArtworkTitleBarSample?>? detailArtworkRegions;
  const DesktopWindowFrame({
    super.key,
    required this.windowManager,
    required this.child,
    this.activeSiteName,
    this.activeSiteIcon,
    this.activeSiteHeaders,
    this.configSourceMenu,
    this.onSettingsPressed,
    this.themeMode,
    this.onThemeChanged,
    this.onSiteSelectorPressed,
    this.searchBar,
    this.onRefresh,
    this.refreshBusy = false,
    this.sidebarCollapsed = false,
    this.onSidebarToggle,
    this.onDetailBack,
    this.navigation,
    this.onPush,
    this.onClassicCatalog,
    this.onSettingsBack,
    this.onFocusSearch,
    this.welcome = false,
    this.underlay = false,
    this.overArtwork = false,
    this.floatingRail,
    this.railOnLeft = true,
    this.railContentBleed = false,
    this.detailChromeFloating = false,
    this.artworkSample,
    this.artworkRegions,
    this.detailArtworkRegions,
  });
  static bool hasDetailBackButton(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DetailBackScope>()?.active ??
      false;

  /// 第十批：详情页的顶栏已经被去掉，返回键改由窗口框画在左上角。
  static bool detailChromeFloatingOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_DetailBackScope>()
          ?.floating ??
      false;

  /// Keep the obscured page at its usual viewport size while detail uses the full frame.
  static double detailOriginInsetOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_DetailBackScope>()
          ?.originInset ??
      0;
  Widget _titleBar(VoidCallback? detailBack, ArtworkTitleBarSample? regions) => DesktopTitleBar(
    key: const ValueKey('desktop-title-bar'),
    onDetailBack: detailBack,
    windowManager: windowManager,
    activeSiteName: activeSiteName,
    activeSiteIcon: activeSiteIcon,
    activeSiteHeaders: activeSiteHeaders,
    configSourceMenu: configSourceMenu,
    onSettingsPressed: onSettingsPressed,
    themeMode: themeMode,
    onThemeChanged: onThemeChanged,
    onSiteSelectorPressed: onSiteSelectorPressed,
    searchBar: searchBar,
    onRefresh: onRefresh,
    refreshBusy: refreshBusy,
    sidebarCollapsed: sidebarCollapsed,
    onSidebarToggle: onSidebarToggle,
    navigation: navigation,
    onPush: onPush,
    onClassicCatalog: onClassicCatalog,
    onSettingsBack: onSettingsBack,
    welcome: welcome,
    overArtwork: overArtwork,
    artworkSample: artworkSample,
    artworkRegions: regions,
  );

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final contentUnderlay = !AppAppearance.of(context).isClassic && underlay;
    // 悬浮侧栏只在主浏览界面上生效：设置 / 详情 / 欢迎页仍有顶栏（需要返回键）。
    final railActive =
        floatingRail != null &&
        onSettingsBack == null &&
        onDetailBack == null &&
        !welcome;
    final height = railActive ? 0.0 : desktopTitleBarHeightOf(context);
    final frame = Scaffold(
      backgroundColor: palette.background,
      body: ValueListenableBuilder<bool>(
        valueListenable: windowManager.isPipNotifier,
        builder: (context, pip, _) => ValueListenableBuilder<bool>(
          valueListenable: windowManager.isImmersiveNotifier,
          builder: (context, immersive, _) {
            // §38：PiP 与「沉浸播放」都隐藏自绘标题栏（无边框）。
            //
            // 沉浸期间**不再**用「顶部热区滑出标题栏」：浮出的标题栏正好压在
            // 播放页顶栏的返回按钮上，用户点不到返回（2026-10-27 实机反馈）。
            // 现在标题栏彻底不渲染，窗口三键与拖动由播放页顶栏接管。
            // 第十批：详情页也走「无顶栏」这一套 —— 顶栏整条不渲染，
            // 返回键与窗口三键改成浮在画面上的圆形控件。
            // 第十一批：设置页也改成「无顶栏」——左上角圆形返回键 +
            // 右上角半透明窗口胶囊，与剧集详情页完全一致。
            final floatingBack = onSettingsBack ?? onDetailBack;
            final detailFloating =
                detailChromeFloating &&
                floatingBack != null &&
                !welcome;
            final hideTitleBar =
                (onSettingsBack == null && (pip || immersive)) ||
                detailFloating;
            // 顶栏去掉后，正文不能再画自己的小箭头（窗口框负责圆形返回键），
            // 所以 detailBack 仍然保持非空：Esc 与「有无返回键」判断都还在。
            final detailBack = hideTitleBar && !detailFloating
                ? null
                : floatingBack;
            final rail = railActive && !hideTitleBar;
            final inset = floatingRailInset();
            // 第十一批：侧栏在左边时，首页把画面铺到侧栏底下（全出血），
            // 窗口框不再让位，改由页面自己补 railInset 的内边距。
            final bleedRail =
                rail && railContentBleed && railOnLeft;
            // 第九批：正文让位改成「恒定 Padding + 零内边距」，不再按 rail 有/无
            // 决定是否插入 Padding。以前进出详情/沉浸会切换 rail，树形一变形，
            // 整个 DesktopShell（含主视图 State）被销毁重建，主视图回到默认首页
            // —— 这正是「片库点海报直接跳首页」的根因。
            final content = Padding(
              padding: rail && !bleedRail
                  ? (railOnLeft
                      ? EdgeInsets.only(left: inset)
                      : EdgeInsets.only(right: inset))
                  : EdgeInsets.zero,
              child: child,
            );
            return FloatingShellScope(
              chromeFree: rail || hideTitleBar,
              railInset: bleedRail ? inset : 0,
              child: CallbackShortcuts(
                bindings: {
                  if (detailBack != null)
                    const SingleActivator(LogicalKeyboardKey.escape): detailBack,
                  if (!hideTitleBar &&
                      onFocusSearch != null &&
                      Theme.of(context).platform != TargetPlatform.macOS)
                    const SingleActivator(LogicalKeyboardKey.keyK, control: true):
                        onFocusSearch!,
                },
                child: Focus(
                  autofocus: true,
                  skipTraversal: true,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // 固定内容槽位，切换普通顶栏、悬浮顶栏或沉浸模式时不重新挂载页面。
                      Column(
                        children: [
                          SizedBox(
                            height:
                                hideTitleBar ||
                                    detailBack != null ||
                                    contentUnderlay ||
                                    rail
                                ? 0
                                : height,
                          ),
                          Expanded(
                            child: _DetailBackScope(
                              active: detailBack != null,
                              floating: detailFloating,
                              originInset: detailBack != null && !contentUnderlay
                                  ? height
                                  : 0,
                              child: content,
                            ),
                          ),
                        ],
                      ),
                      Positioned.fill(
                        child: Visibility(
                          visible: !hideTitleBar && !rail,
                          maintainState: true,
                          child: ExcludeFocus(
                            excluding: hideTitleBar || rail,
                            child: Semantics(
                              container: true,
                              explicitChildNodes: true,
                              child: Overlay.wrap(
                                child: Align(
                                  alignment: Alignment.topCenter,
                                  child: TitleBarControlScope(
                                    enabled: !hideTitleBar && !rail,
                                    child: ValueListenableBuilder<
                                        ArtworkTitleBarSample?>(
                                      valueListenable: detailArtworkRegions ??
                                          AlwaysStoppedAnimation(artworkRegions),
                                      builder: (_, regions, _) =>
                                          _titleBar(detailBack, regions),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (rail)
                        // 第九批：侧栏模式没有顶栏，正片上方留一条 26px 的拖动带，
                        // 按住左键即可移动窗口、双击切换最大化（透传点击给下面的正文）。
                        Positioned(
                          left: railOnLeft ? inset : 0,
                          right: railOnLeft ? 0 : inset,
                          top: 0,
                          height: 26,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.move,
                            child: GestureDetector(
                              key: const ValueKey('rail-top-drag-region'),
                              behavior: HitTestBehavior.translucent,
                              onPanStart: (_) =>
                                  windowManager.startDragging(),
                              onDoubleTap: windowManager.toggleMaximize,
                            ),
                          ),
                        ),
                      if (rail)
                        Positioned.fill(
                          child: Align(
                            // 第十一批：改回垂直居中 —— 两段胶囊居中摆放，
                            // 上下都不贴边，画面上下留白对称。
                            alignment: railOnLeft
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: kFloatingRailGutter,
                                vertical: 10,
                              ),
                              child: floatingRail,
                            ),
                          ),
                        ),
                      if (detailFloating) ...[
                        // 顶栏去掉后仍要能拖动窗口：留一条避开返回键与窗口三键的
                        // 拖动带（按住左键移动、双击切换最大化）。
                        Positioned(
                          left: 72,
                          right: 156,
                          top: 0,
                          height: 32,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.move,
                            child: GestureDetector(
                              key: const ValueKey('detail-top-drag-region'),
                              behavior: HitTestBehavior.translucent,
                              onPanStart: (_) =>
                                  windowManager.startDragging(),
                              onDoubleTap: windowManager.toggleMaximize,
                            ),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: _DetailRoundBackButton(onTap: floatingBack),
                        ),
                        Positioned(
                          right: 12,
                          top: 12,
                          child: _DetailWindowCapsule(
                            windowManager: windowManager,
                          ),
                        ),
                      ],
                      _WindowChromeSync(windowManager: windowManager),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    return context.isGlass ? GlassScene(child: frame) : frame;
  }
}

/// 正文只在窗口没有接管返回时显示自己的按钮，独立弹窗仍可退出。
class _DetailBackScope extends InheritedWidget {
  const _DetailBackScope({
    required this.active,
    required this.floating,
    required this.originInset,
    required super.child,
  });
  final bool active;

  /// 详情页顶栏已去掉，返回键与窗口三键浮在画面左上 / 右上。
  final bool floating;
  final double originInset;

  @override
  bool updateShouldNotify(_DetailBackScope oldWidget) =>
      active != oldWidget.active ||
      floating != oldWidget.floating ||
      originInset != oldWidget.originInset;
}

/// 详情页左上角的圆形返回键（第十批去顶栏后接手「返回」）。
class _DetailRoundBackButton extends StatefulWidget {
  const _DetailRoundBackButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_DetailRoundBackButton> createState() =>
      _DetailRoundBackButtonState();
}

class _DetailRoundBackButtonState extends State<_DetailRoundBackButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '返回',
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: const ValueKey('detail-round-back'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: _hovered ? 0.64 : 0.42),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: _hovered ? 0.3 : 0.16),
                width: 0.9,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              size: 21,
              color: Color(0xFFF7F2EA),
            ),
          ),
        ),
      ),
    );
  }
}

/// 详情页右上角的窗口三键：一整颗半透明胶囊，三个圆形按钮。
class _DetailWindowCapsule extends StatelessWidget {
  const _DetailWindowCapsule({required this.windowManager});

  final DesktopWindowManager windowManager;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.14),
          width: 0.9,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _DetailWindowButton(
            key: const ValueKey('detail-window-minimize'),
            icon: Icons.remove_rounded,
            tooltip: '最小化',
            onTap: windowManager.minimize,
          ),
          _DetailWindowButton(
            key: const ValueKey('detail-window-maximize'),
            icon: Icons.crop_square_rounded,
            tooltip: '最大化 / 还原',
            onTap: windowManager.toggleMaximize,
          ),
          _DetailWindowButton(
            key: const ValueKey('detail-window-close'),
            icon: Icons.close_rounded,
            tooltip: '关闭',
            danger: true,
            onTap: windowManager.close,
          ),
        ],
      ),
    );
  }
}

class _DetailWindowButton extends StatefulWidget {
  const _DetailWindowButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool danger;

  @override
  State<_DetailWindowButton> createState() => _DetailWindowButtonState();
}

class _DetailWindowButtonState extends State<_DetailWindowButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final hoverFill = widget.danger
        ? const Color(0xFFE81123)
        : Colors.white.withValues(alpha: 0.18);
    return Tooltip(
      message: widget.tooltip,
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 30,
            height: 30,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: _hovered ? hoverFill : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              widget.icon,
              size: 16,
              color: const Color(0xFFF7F2EA),
            ),
          ),
        ),
      ),
    );
  }
}

/// 把当前主题的窗口底色同步给原生窗口（避免浅色下缩放窗口时闪黑边）。
class _WindowChromeSync extends StatefulWidget {
  final DesktopWindowManager windowManager;

  const _WindowChromeSync({required this.windowManager});

  @override
  State<_WindowChromeSync> createState() => _WindowChromeSyncState();
}

class _WindowChromeSyncState extends State<_WindowChromeSync> {
  Color? _applied;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final color = AppPalette.of(context).background;
    if (_applied != color) {
      _applied = color;
      widget.windowManager.applyBackgroundColor(color);
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
