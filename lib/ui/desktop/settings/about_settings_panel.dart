part of 'settings_page.dart';

/// 版本与更新、项目链接、错误日志、重置和互动彩蛋。
class AboutPanel extends StatefulWidget {
  /// 播放引擎（保留参数：宿主仍会传入；新版关于页不再展示引擎信息）
  final PlayerEngine? playerEngine;

  /// 更新相关行的构造器（宿主注入，保持设置页与更新控制器解耦）。
  /// 参数是要插在「当前版本」与「自动检查」之间的构建信息。
  /// 为空时（测试 / 未接入更新）只显示静态版本号。
  final Widget Function(Widget buildInfo)? updateSection;

  /// 重置所有设置（宿主注入：重置后重启应用）；为空时该行不显示。
  final Future<void> Function()? onResetAll;

  /// 打开外部链接 / 文件（可注入以便测试；缺省调系统默认程序）。
  final Future<bool> Function(String target)? openExternal;

  /// 错误日志（可注入以便测试；缺省 [ErrorLog.instance]）。
  final ErrorLog? errorLog;

  final VoidCallback? onBack;
  final FocusNode? headingFocusNode;
  final bool visible;

  const AboutPanel({
    super.key,
    this.playerEngine,
    this.updateSection,
    this.onResetAll,
    this.openExternal,
    this.errorLog,
    this.onBack,
    this.headingFocusNode,
    this.visible = true,
  });

  /// 上游项目地址：大叔TV 基于大叔TV 修改，按 GPL-3.0 保留来源与源码入口。
  static const String sourceCodeUrl = 'https://github.com/qfw66/xiugou-tv';
  static const String upstreamName = '大叔TV';
  static const String authorDouyin = 'LiKe851012';
  static const String licenseName = 'GPL-3.0';
  static const String licenseUrl = 'https://www.gnu.org/licenses/gpl-3.0.html';

  /// 大叔TV 官方站点（GitHub Pages）：下载入口与更新说明。
  static const String websiteUrl = 'https://yingkyojing.github.io/dashu-tv/';
  static const String websiteLabel = 'yingkyojing.github.io/dashu-tv';

  @override
  State<AboutPanel> createState() => _AboutPanelState();
}

class _AboutPanelState extends State<AboutPanel> {
  double get _contentWidth => context.isGlass ? 640 : 560;
  final _scroll = ScrollController(keepScrollOffset: false);

  String? _version;
  bool _versionFailed = false;
  bool _resetting = false;
  bool _loadingVersion = false;

  ErrorLog get _log => widget.errorLog ?? ErrorLog.instance;

  @override
  void initState() {
    super.initState();
    _loadVersionIfVisible();
  }

  @override
  void didUpdateWidget(AboutPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadVersionIfVisible();
  }

  void _loadVersionIfVisible() {
    if (!widget.visible ||
        _loadingVersion ||
        _version != null ||
        _versionFailed) {
      return;
    }
    _loadingVersion = true;
    unawaited(_load());
  }

  Future<void> _load() async {
    String? version;
    var versionFailed = false;
    try {
      // 版本来自构建注入的 exe 版本资源（package_info_plus 读取），不硬编码
      final info = await PackageInfo.fromPlatform();
      version = info.version;
    } catch (_) {
      versionFailed = true;
    }
    if (!mounted) return;
    setState(() {
      _loadingVersion = false;
      _version = version;
      _versionFailed = versionFailed;
    });
  }

  String get _versionText => _versionFailed ? '读取失败' : (_version ?? '…');

  Future<void> _open(String target) async {
    final open = widget.openExternal ?? _defaultOpen;
    final ok = await open(target);
    if (!ok && mounted) {
      showAppMessage('无法打开：$target', type: AppMessageType.error);
    }
  }

  static Future<bool> _defaultOpen(String target) async {
    try {
      await Process.start('rundll32.exe', [
        'url.dll,FileProtocolHandler',
        target,
      ], mode: ProcessStartMode.detached);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _copyWebsite() async {
    try {
      await Clipboard.setData(
        const ClipboardData(text: AboutPanel.websiteUrl),
      );
      if (mounted) {
        showAppMessage('官网地址已复制：${AboutPanel.websiteUrl}');
      }
    } catch (_) {
      if (mounted) {
        showAppMessage('官网地址复制失败，请重试', type: AppMessageType.error);
      }
    }
  }

  Future<void> _copyAuthorDouyin() async {
    try {
      await Clipboard.setData(
        const ClipboardData(text: AboutPanel.authorDouyin),
      );
      if (mounted) {
        showAppMessage('抖音号已复制：${AboutPanel.authorDouyin}');
      }
    } catch (_) {
      if (mounted) {
        showAppMessage('抖音号复制失败，请重试', type: AppMessageType.error);
      }
    }
  }

  /// 点击：应用内查看本次运行的错误日志（关闭软件即清空，不落盘）。
  void _openErrorLog() => unawaited(showErrorLogDialog(context, _log));

  Future<void> _confirmReset() async {
    final onResetAll = widget.onResetAll;
    if (onResetAll == null || _resetting) return;
    final confirmed = await confirmSettingsAction(
      context,
      title: '重置所有设置',
      message:
          '将清空大叔TV 的全部数据并恢复到刚安装的状态：所有设置、播放历史、收藏、配置源、直播源、'
          '片头片尾记录、壁纸、本地备份与缓存，以及各站源里的网盘登录状态（需重新扫码）都会被删除，且无法恢复。\n应用随后自动重启。是否继续？',
      confirmLabel: '全部清空并重启',
      confirmKey: const ValueKey('about-reset-confirm'),
    );
    if (!confirmed || !mounted) return;
    setState(() => _resetting = true);
    try {
      await onResetAll();
    } catch (e) {
      if (mounted) showAppMessage('重置失败：$e', type: AppMessageType.error);
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _buildInfo(BuildContext context) {
    final style = TextStyle(
      fontSize: AppType.body,
      color: context.palette.textSub,
      fontFeatures: const [FontFeature.tabularFigures()],
      height: 1.6,
    );
    return Padding(
      // 分组内每行已由 SettingsGroup 给横向内边距，这里不再追加，避免比标签多缩进一截。
      padding: const EdgeInsets.only(bottom: 6),
      child: SelectableText(
        'Build Time: ${BuildInfo.buildTime}\nCommit Hash: ${BuildInfo.commit}',
        key: const ValueKey('about-build-info'),
        style: style,
      ),
    );
  }

  Widget _heading(Widget child) =>
      context.isGlass ? _GlassHeading(child: child) : child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: context.isGlass ? const EdgeInsets.symmetric(horizontal: 16) : const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.sm,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: _contentWidth),
            child: _heading(Row(
              children: [
                if (widget.onBack case final onBack?) ...[
                  FocusOutline(
                    color: context.palette.focus,
                    child: IconButton(
                      key: const ValueKey('settings-about-back'),
                      tooltip: '返回设置',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: onBack,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: _PanelTitle('关于', focusNode: widget.headingFocusNode),
                ),
              ],
            )),
          ),
        ),
      ),
      Expanded(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const inset = AppSpacing.lg;
            return Padding(
              padding: EdgeInsets.zero,
              child: _SettingsScrollbar(
                controller: _scroll,
                child: SingleChildScrollView(
                  key: const ValueKey('settings-about-scroll'),
                  controller: _scroll,
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(
                    inset,
                    AppSpacing.sm,
                    inset,
                    AppSpacing.xl,
                  ),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: _contentWidth),
                      child: _buildContent(context),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ],
  );

  Widget _buildContent(BuildContext context) {
    final palette = context.palette;
    final buildInfo = _buildInfo(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: context.isGlass
              ? GlassTokens.decoration(context)
              : BoxDecoration(
                  color: palette.s1,
                  border: Border.all(color: palette.line),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
          child: Padding(
            padding: EdgeInsets.all(context.isGlass ? (SettingsPane.narrow(context) ? 12 : 20) : AppSpacing.xl),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: context.isGlass ? GlassTokens.wash(context) : palette.s2,
                    border: Border.all(color: palette.lineStrong),
                    borderRadius: BorderRadius.circular(AppRadii.md),
                  ),
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Image.asset(appIconAsset, excludeFromSemantics: true),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '大叔TV',
                        style: TextStyle(
                          fontSize: context.isGlass ? 21 : AppType.h2,
                          fontWeight: FontWeight.w600,
                          color: palette.t1,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        Theme.of(context).platform == TargetPlatform.macOS
                            ? '面向电视大屏的影视客户端（macOS 版）'
                            : '面向电视大屏的影视客户端（Windows 大屏版）',
                        style: TextStyle(
                          fontSize: AppType.label,
                          color: palette.t2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: context.isGlass ? 15 : AppSpacing.xl),
        if (widget.updateSection != null)
          // 第十四批：更新区块自己带「版本与更新」分组，三行之间由分组补分割线。
          widget.updateSection!(buildInfo)
        else
          SettingsGroup(
            title: '版本与更新',
            children: [
              AboutLine(
                label: '当前版本',
                trailing: Text(
                  _versionFailed || _version == null
                      ? _versionText
                      : 'v$_versionText',
                  key: const ValueKey('about-version'),
                  style: TextStyle(
                    fontSize: AppType.label,
                    color: palette.t1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              buildInfo,
            ],
          ),
        SettingsGroup(
          title: '支持与维护',
          children: [
            AboutLine(
              key: const ValueKey('about-website'),
              label: '官网',
              leadingIcon: Icons.public_rounded,
              description: '免费下载、版本说明与安装包校验值。',
              onTap: () => unawaited(_open(AboutPanel.websiteUrl)),
              onSecondaryTap: () => unawaited(_copyWebsite()),
              trailing: Text(
                AboutPanel.websiteLabel,
                style: TextStyle(
                  fontSize: AppType.body,
                  color: palette.textSub,
                ),
              ),
              tooltip: AboutPanel.websiteUrl,
            ),
            AboutLine(
              key: const ValueKey('about-source-code'),
              label: '软件基于',
              leadingIcon: Icons.code_rounded,
              description: '本软件基于上游开源项目修改，遵循 GPL-3.0。',
              onTap: () => unawaited(_open(AboutPanel.sourceCodeUrl)),
              trailing: Text(
                AboutPanel.upstreamName,
                style: TextStyle(
                  fontSize: AppType.body,
                  color: palette.textSub,
                ),
              ),
              tooltip: AboutPanel.sourceCodeUrl,
            ),
            AboutLine(
              key: const ValueKey('about-author'),
              label: '作者',
              leadingIcon: Icons.person_outline_rounded,
              description: '左键打开抖音，右键复制抖音号',
              onTap: () => unawaited(_open(
                  'https://www.douyin.com/search/${AboutPanel.authorDouyin}')),
              onSecondaryTap: () => unawaited(_copyAuthorDouyin()),
              trailing: Text(
                AboutPanel.authorDouyin,
                style: TextStyle(
                  fontSize: AppType.body,
                  color: palette.textSub,
                ),
              ),
              tooltip: '抖音号 ${AboutPanel.authorDouyin}',
            ),
            AboutLine(
              key: const ValueKey('about-license'),
              label: '许可协议',
              leadingIcon: Icons.gavel_rounded,
              onTap: () => unawaited(_open(AboutPanel.licenseUrl)),
              trailing: Text(
                AboutPanel.licenseName,
                style: TextStyle(
                  fontSize: AppType.body,
                  color: palette.textSub,
                ),
              ),
              tooltip: AboutPanel.licenseUrl,
            ),
            SettingsRow(
              title: '错误日志',
              description: '仅记录本次运行，关闭软件后清空。',
              trailing: ListenableBuilder(
                listenable: _log,
                builder: (context, _) => Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(
                      _log.isEmpty ? '无' : '${_log.entries.length} 条',
                      key: const ValueKey('about-error-log-count'),
                      style: TextStyle(
                        fontSize: AppType.body,
                        color: _log.isEmpty ? palette.t2 : palette.warning,
                        fontFeatures: AppType.numbers,
                      ),
                    ),
                    CurtainButton(
                      key: const ValueKey('about-error-log-clear'),
                      label: '清除日志',
                      size: CurtainButtonSize.small,
                      variant: CurtainButtonVariant.text,
                      onPressed: _log.isEmpty
                          ? null
                          : () =>
                                unawaited(confirmClearErrorLog(context, _log)),
                    ),
                    CurtainButton(
                      key: const ValueKey('about-error-log'),
                      label: '查看',
                      size: CurtainButtonSize.small,
                      variant: CurtainButtonVariant.secondary,
                      onPressed: _openErrorLog,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        // 第十二批：捐赠支持 —— 说明一行 + 微信 / 支付宝收款码，扫码即可打赏。
        SettingsGroup(
          title: '捐赠支持',
          searchDescription: '大叔TV 完全免费开源，捐赠全凭自愿，不影响任何功能',
          searchLabels: const ['捐赠', '打赏', '赞助', '收款码', '收款二维码', '微信', '支付宝'],
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.favorite_outline_rounded,
                    size: 18,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    '大叔TV 完全免费开源，捐赠全凭自愿，不影响任何功能。感谢你的支持。',
                    key: const ValueKey('about-donation-note'),
                    style: TextStyle(
                      fontSize: AppType.body,
                      height: 1.6,
                      color: palette.t1,
                    ),
                  ),
                ),
              ],
            ),
            Center(
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.lg,
                children: const [
                  _DonationQr(
                    key: ValueKey('about-donation-wechat'),
                    asset: 'assets/donation/wechat.jpg',
                    label: '微信收款码',
                    hint: '微信扫一扫',
                  ),
                  _DonationQr(
                    key: ValueKey('about-donation-alipay'),
                    asset: 'assets/donation/alipay.jpg',
                    label: '支付宝收款码',
                    hint: '打开支付宝扫一扫',
                  ),
                ],
              ),
            ),
          ],
        ),
        if (widget.onResetAll != null)
          SettingsGroup(
            title: '重置',
            children: [
              SettingsRow(
                title: '重置所有设置',
                description: '清空全部数据并恢复到刚安装的状态，应用随后自动重启',
                titleColor: palette.danger,
                trailing: CurtainButton(
                  key: const ValueKey('about-reset-all'),
                  label: '重置…',
                  variant: CurtainButtonVariant.secondary,
                  loading: _resetting,
                  onPressed: _resetting
                      ? null
                      : () => unawaited(_confirmReset()),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// 关于页里的一张收款码：白底相框 + 说明，点开可放大方便手机扫。
class _DonationQr extends StatelessWidget {
  const _DonationQr({
    super.key,
    required this.asset,
    required this.label,
    required this.hint,
  });

  final String asset;
  final String label;
  final String hint;

  // 新版两张收款码都是方图（406×399 / 878×880），相框改成正方形贴合，不留大片白边。
  static const double _size = 196;
  static const double _frameHeight = 196;

  Future<void> _enlarge(BuildContext context) => showAppDialog<void>(
    context: context,
    builder: (context) => CurtainDialog(
      title: label,
      width: 520,
      onClose: () => Navigator.of(context).maybePop(),
      scroll: false,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 520),
              child: Image.asset(
                asset,
                width: 440,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.high,
                excludeFromSemantics: true,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            hint,
            style: TextStyle(fontSize: AppType.label, color: context.palette.t3),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: () => unawaited(_enlarge(context)),
          borderRadius: BorderRadius.circular(AppRadii.sm),
          child: Container(
            width: _size,
            height: _frameHeight,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadii.sm),
              border: Border.all(color: palette.lineStrong),
            ),
            child: Image.asset(
              asset,
              width: _size - 10,
              height: _frameHeight - 10,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          label,
          style: TextStyle(fontSize: AppType.label, color: palette.t2),
        ),
        const SizedBox(height: 2),
        Text(
          '点击放大',
          style: TextStyle(fontSize: AppType.caption, color: palette.t3),
        ),
      ],
    );
  }
}
