part of '../dialogs/live_channels_dialog.dart';

/// Optional controls and measured quality for the host's inline video session.
class LiveWorkspacePreviewControls {
  const LiveWorkspacePreviewControls({
    this.playing = false,
    this.muted = false,
    this.onTogglePlayback,
    this.onToggleMute,
    this.onPictureInPicture,
    this.quality,
  });

  final bool playing, muted;
  final VoidCallback? onTogglePlayback, onToggleMute, onPictureInPicture;
  final String? quality;
}

extension on _LiveChannelsDialogState {
  Widget _buildWorkspace(
    AppPalette p,
    List<LiveGroupItem> groups,
    Map<Live, int> numbers,
  ) {
    final filtered = numbers.keys.toList(growable: false);
    final channel = _channelInView(filtered);
    final identity = channel == null ? null : _epgIdentity(channel);
    final overflow = _workspaceOverflow(p);
    final onPlay = channel == null ? null : () => _play(channel);
    final onFullscreen = channel == null || widget.onFullscreen == null
        ? null
        : () => _requestPlayback(channel, widget.onFullscreen!);
    final onPreview = channel == null || widget.onPreview == null ||
            widget.previewChannel?.key == channel.key
        ? null
        : () => _requestPlayback(channel, widget.onPreview!);

    return LayoutBuilder(
      builder: (context, bounds) {
        final glass = context.isGlass;
        final width = bounds.maxWidth;
        final stacked = glass
            ? width <= 720 || bounds.maxHeight < 330
            : width < 760 || bounds.maxHeight < 240;
        final gutter = width <= 575 ? 12.0 : width <= 979 ? 18.0 : width * .028;
        // 第十五批：按 Marco Movie 的直播排版重排——顶部命令栏 + 左「剧场」+ 右「频道导航」。
        // 页面统一由外面这层给左右留白，剧场/导航各自不再重复缩进。
        final detail = Padding(
          padding: EdgeInsets.only(top: glass ? 8 : 6, bottom: glass ? 34 : 20),
          child: Focus(
            key: _detailsAnchor,
            focusNode: _detailsFocus,
            child: Column(
              key: const ValueKey('live-workspace-details'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LiveWorkspaceHeader(
                  channel: channel,
                  number: numbers[channel],
                ),
                SizedBox(height: glass ? 14 : 12),
                _LiveEpgPanel(
                  channel: channel,
                  identity: identity,
                  repository: widget.epgRepository,
                  clock: widget.epgClock,
                  onTodayChanged: (schedule, now) => _reportOnAir(identity!, schedule, now),
                  stage: (now, current, upcoming) {
                    final previewChannel = widget.previewChannel;
                    final previewIsOtherChannel = previewChannel != null && previewChannel.key != channel?.key;
                    final previewProgram = previewIsOtherChannel
                        ? _currentProgram(previewChannel, now)
                        : current;
                    return _LiveStage(
                      preview: _LivePreview(
                        channel: channel,
                        previewChannel: previewChannel,
                        preview: widget.preview,
                        surfaceKey: _previewSurfaceKey,
                        controls: widget.previewControls,
                        program: previewProgram,
                        now: now,
                        onPreview: onPreview,
                        onWatch: onFullscreen != null ? onPlay : null,
                        onFullscreen: previewIsOtherChannel ? null : onFullscreen,
                      ),
                      info: (tall) => _LiveProgramInfo(
                        tall: tall,
                        current: current,
                        now: now,
                        upcoming: upcoming,
                        onWatch: onFullscreen ?? onPlay,
                        fullscreen: onFullscreen != null,
                        onFavorite: channel == null || widget.onToggleFavorite == null
                            ? null
                            : () => unawaited(_toggleFavorite(channel)),
                        favorited: channel != null && _isFavorited(channel),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
        final browser = DecoratedBox(
          key: const ValueKey('live-workspace-sidebar'),
          decoration: glass ? GlassTokens.decoration(context, radius: 26) : BoxDecoration(
            border: stacked
                ? Border(bottom: BorderSide(color: p.line))
                : Border(right: BorderSide(color: p.line)),
          ),
          child: Padding(
            padding: glass
                ? const EdgeInsets.only(bottom: 12)
                : EdgeInsets.only(right: stacked ? 0 : 1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: glass && width <= 979
                      ? const EdgeInsets.fromLTRB(11, 11, 11, 0)
                      : const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 直播源选择器已经搬到顶部命令栏，这里只保留导航标题与搜索。
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '频道选择',
                              style: TextStyle(
                                color: p.t1,
                                fontSize: AppType.label,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            '${filtered.length} / ${_channels.length}',
                            style: TextStyle(
                              color: p.t3,
                              fontSize: AppType.caption,
                              fontFeatures: AppType.numbers,
                            ),
                          ),
                          if (stacked) ...[
                            const SizedBox(width: 4),
                            overflow,
                          ],
                        ],
                      ),
                      SizedBox(height: glass ? 10 : 8),
                      _channelSearch(p),
                      if (LocalLiveServices.isSupported && widget.repository != null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            key: const ValueKey('live-workspace-scripts'),
                            onPressed: _busy ? null : _localScripts,
                            icon: const Icon(Icons.code_rounded, size: 18),
                            label: const Text('部署 JS / Python / PHP'),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (_layout != LiveChannelsLayout.columns) _groupTabsBar(p, groups),
                const SizedBox(height: 8),
                if (_messages.isNotEmpty)
                  Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 8), child: _messageBar(p)),
                if (_busy)
                  LinearProgressIndicator(
                    color: p.ink,
                    minHeight: 2,
                    semanticsLabel: '正在加载直播频道',
                  ),
                Expanded(child: _browser(p, groups, filtered, numbers, selected: channel, stacked: stacked)),
              ],
            ),
          ),
        );
        // 右侧频道导航宽度按 Marco Movie 的 380–430 收窄，避免在窄窗口下把右边缘顶出留白。
        final navigatorWidth = (width * .30).clamp(320.0, 430.0);
        final commandBar = _liveCommandBar(p);
        if (stacked) {
          return SingleChildScrollView(
            key: const ValueKey('live-workspace-stacked'),
            primary: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(gutter, glass ? 16 : 12, gutter, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  commandBar,
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: _messages.isEmpty ? 330 : 370,
                    child: browser,
                  ),
                  detail,
                ],
              ),
            ),
          );
        }
        return Padding(
          key: const ValueKey('live-workspace-wide'),
          padding: EdgeInsets.fromLTRB(gutter, glass ? 16 : 12, gutter, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              commandBar,
              const SizedBox(height: 14),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        key: const ValueKey('live-workspace-detail-scroll'),
                        primary: false,
                        child: detail,
                      ),
                    ),
                    const SizedBox(width: 16),
                    SizedBox(width: navigatorWidth, child: browser),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 顶部命令栏（Marco Movie 排版的第一层）：直播源选择 + 频道数 + 导入 / 刷新 / 更多 / 管理。
  Widget _liveCommandBar(AppPalette p) {
    final glass = context.isGlass;
    final canEdit = !_busy && widget.repository != null;
    final actions = <Widget>[
      CurtainButton(
        key: const ValueKey('live-command-import'),
        label: '导入直播源',
        icon: Icons.playlist_add_rounded,
        size: CurtainButtonSize.small,
        variant: CurtainButtonVariant.secondary,
        onPressed: canEdit ? _import : null,
      ),
      _LiveIconButton(
        key: const ValueKey('live-command-refresh'),
        tooltip: _selectedSource?.canRefresh == false ? '此来源没有独立刷新地址' : '刷新直播源',
        icon: Icons.refresh_rounded,
        onPressed: _canRefresh && !_busy
            ? () => unawaited(_reload(refresh: true))
            : null,
      ),
      _workspaceOverflow(p),
      if (widget.onManage != null)
        CurtainButton(
          key: const ValueKey('live-command-manage'),
          label: '管理直播源',
          icon: Icons.tune_rounded,
          size: CurtainButtonSize.small,
          variant: CurtainButtonVariant.secondary,
          onPressed: widget.onManage,
        ),
    ];
    final actionWrap = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: actions,
    );
    return DecoratedBox(
      key: const ValueKey('live-workspace-command-bar'),
      decoration: glass
          ? GlassTokens.decoration(context, radius: 22)
          : BoxDecoration(
              color: p.s1,
              border: Border.all(color: p.line),
              borderRadius: BorderRadius.circular(AppRadii.md),
            ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, glass ? 11 : 10, 14, glass ? 11 : 10),
        child: LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < 700) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sourcePicker(),
                  const SizedBox(height: 8),
                  actionWrap,
                ],
              );
            }
            return Row(
              children: [
                Icon(Icons.live_tv_rounded, size: 18, color: p.ink),
                const SizedBox(width: 8),
                Text(
                  '直播',
                  style: TextStyle(
                    color: p.t1,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.2,
                  ),
                ),
                const SizedBox(width: 12),
                Container(width: 1, height: 20, color: p.line),
                const SizedBox(width: 12),
                Expanded(child: _sourcePicker()),
                const SizedBox(width: 10),
                Text(
                  '${_channels.length} 个频道',
                  style: TextStyle(
                    color: p.t3,
                    fontSize: AppType.caption,
                    fontFeatures: AppType.numbers,
                  ),
                ),
                const SizedBox(width: 12),
                actionWrap,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _workspaceOverflow(AppPalette p) {
    final canEdit = !_busy && widget.repository != null;
    final sources = _customSources.toList(growable: false);
    const layouts = {
      LiveChannelsLayout.prototype: '幕布列表',
      LiveChannelsLayout.columns: '两栏',
      LiveChannelsLayout.tabs: '标签卡片',
    };
    return FocusOutline(
      radius: context.isGlass ? AppRadii.pill : AppRadii.sm,
      child: PopupMenuButton<VoidCallback>(
        key: const ValueKey('live-workspace-overflow'),
        tooltip: '更多直播操作',
        position: PopupMenuPosition.under,
        padding: EdgeInsets.zero,
        splashRadius: 18,
        icon: Icon(Icons.more_horiz_rounded, color: p.t2, size: 20),
        iconSize: 20,
        style: _LiveIconButton.style(p, 36, glass: context.isGlass),
        color: p.pop,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(context.isGlass ? 20 : AppRadii.md), side: BorderSide(color: p.line)),
        onSelected: (action) => action(),
        itemBuilder: (_) => [
          PopupMenuItem(
            key: const ValueKey('live-workspace-import'),
            enabled: canEdit,
            value: _import,
            child: const Text('导入直播源'),
          ),
          PopupMenuItem(value: _direct, child: const Text('播放直链')),
          PopupMenuItem(
            key: const ValueKey('live-workspace-manual'),
            enabled: canEdit,
            value: _manual,
            child: const Text('手动添加'),
          ),
          PopupMenuItem(
            enabled: _canRefresh,
            value: () => unawaited(_reload(refresh: true)),
            child: Text(_selectedSource?.canRefresh == false ? '此来源没有独立刷新地址' : '刷新直播源'),
          ),
          if (sources.isNotEmpty) ...[
            const PopupMenuDivider(),
            for (final source in sources)
              PopupMenuItem(
                enabled: canEdit,
                value: () => unawaited(_removeSource(source)),
                child: Text('移除：${source.name}（${source.channels.length} 个频道）'),
              ),
          ],
          const PopupMenuDivider(),
          for (final entry in layouts.entries)
            CheckedPopupMenuItem(
              key: ValueKey('live-layout-${entry.key.name}'),
              checked: entry.key == _layout,
              value: () => _changeLayout(entry.key),
              child: Text(entry.value),
            ),
        ],
      ),
    );
  }
}

class _LiveWorkspaceHeader extends StatelessWidget {
  // 第十六批：剧场顶部只留台名与编号·分组，「更多」菜单与「管理直播源」
  // 统一收到页面顶部命令栏，屏幕上沿不再挂按钮。
  const _LiveWorkspaceHeader({required this.channel, required this.number});

  final Live? channel;
  final int? number;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final name = Semantics(
      header: true,
      child: Text(
        channel?.name ?? '直播预览',
        key: const ValueKey('live-workspace-title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: p.t1, fontSize: context.isGlass && MediaQuery.sizeOf(context).width > 575 ? 22 : AppType.h2, fontWeight: FontWeight.w600),
      ),
    );
    final metadata = channel == null
        ? null
        : Text(
            '${number.toString().padLeft(3, '0')} · ${channel!.groupName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.t3, fontSize: AppType.label, fontFeatures: AppType.numbers),
          );
    return ConstrainedBox(
      key: const ValueKey('live-workspace-header'),
      constraints: const BoxConstraints(minHeight: 36),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 390;
          return Row(
            children: [
              Expanded(
                child: compact && metadata != null
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [name, metadata])
                    : Row(children: [Flexible(child: name), if (metadata != null) ...[const SizedBox(width: 12), Flexible(child: metadata)]]),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LiveStage extends StatelessWidget {
  const _LiveStage({required this.preview, required this.info});

  final Widget preview;
  final Widget Function(bool tall) info;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      const infoWidth = 212.0;
      final scaled = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (context.isGlass || bounds.maxWidth < 820 * scaled.clamp(1.0, double.infinity)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [preview, const SizedBox(height: 16), info(false)],
        );
      }
      final width = bounds.maxWidth - infoWidth - 16;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: width, child: preview),
          const SizedBox(width: 16),
          SizedBox(width: infoWidth, height: width * 9 / 16, child: info(true)),
        ],
      );
    },
  );
}

class _LivePreview extends StatelessWidget {
  const _LivePreview({
    required this.channel,
    required this.previewChannel,
    required this.preview,
    required this.surfaceKey,
    required this.controls,
    required this.program,
    required this.now,
    required this.onPreview,
    required this.onWatch,
    required this.onFullscreen,
  });

  final Live? channel, previewChannel;
  final Widget? preview;
  final Key surfaceKey;
  final LiveWorkspacePreviewControls? controls;
  final EpgProgram? program;
  final DateTime now;
  final VoidCallback? onPreview, onWatch, onFullscreen;

  @override
  Widget build(BuildContext context) {
    final active = preview != null;
    final video = previewChannel ?? channel;
    final media = active ? controls : null;
    final quality = media?.quality;
    final p = context.palette;
    final glass = context.isGlass;
    final radius = BorderRadius.circular(glass ? 27 : AppRadii.md);
    const light = TextStyle(color: AppOverlay.foreground, fontSize: AppType.caption);
    const title = TextStyle(color: AppOverlay.foreground, fontSize: AppType.title, fontWeight: FontWeight.w600);
    final onAir = program;
    return AspectRatio(
      aspectRatio: glass ? 16 / 8.45 : 16 / 9,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: AppShadows.level2(Theme.of(context).brightness),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: ColoredBox(
            key: const ValueKey('live-workspace-preview'),
            color: glass ? const Color(0xFF050912) : AppOverlay.ink,
            child: LayoutBuilder(builder: (context, bounds) {
              final compact = bounds.maxHeight < 170;
              final surface = Stack(
                fit: StackFit.expand,
                children: [
                  if (active) KeyedSubtree(key: surfaceKey, child: preview!),
                  if (active)
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            stops: const [0, .26, .56, 1],
                            colors: glass
                                ? const [Color(0xBB010916), Color(0x00010916), Color(0x00010916), Color(0xD6010916)]
                                : [AppOverlay.ink.withValues(alpha: .70), Colors.transparent, Colors.transparent, AppOverlay.ink.withValues(alpha: .88)],
                          ),
                        ),
                      ),
                    ),
                  if (active && video != null)
                    Positioned(
                      left: 16, right: 16, top: 12,
                      child: Row(
                        children: [
                          if (previewChannel != null) ...[
                            DecoratedBox(
                              decoration: BoxDecoration(color: glass ? const Color(0xD0D12D46) : p.live, borderRadius: BorderRadius.circular(glass ? AppRadii.pill : AppRadii.xs)),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                child: Row(children: [const Icon(Icons.circle, size: 6, color: AppOverlay.foreground), const SizedBox(width: 5), Text('LIVE', style: light.copyWith(fontWeight: FontWeight.w600))]),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Expanded(
                            child: Semantics(
                              label: '预览中 · ${video.name}',
                              excludeSemantics: true,
                              child: Text(video.name, key: const ValueKey('live-workspace-preview-title'), style: title, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ),
                          ),
                          if (quality != null) ...[
                            const SizedBox(width: 8),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: glass ? const Color(0x800B1521) : AppOverlay.chip,
                                border: glass ? Border.all(color: const Color(0x30FFFFFF)) : null,
                                borderRadius: BorderRadius.circular(glass ? AppRadii.pill : AppRadii.xs),
                              ),
                              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), child: Text(quality, style: light)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  if (onPreview != null)
                    Center(
                      child: CurtainButton(
                        key: const ValueKey('live-workspace-start-preview'),
                        label: '开始预览',
                        icon: Icons.play_arrow_rounded,
                        variant: glass ? CurtainButtonVariant.primary : CurtainButtonVariant.secondary,
                        size: CurtainButtonSize.small,
                        onPressed: onPreview,
                      ),
                    )
                  else if (!active)
                    Center(child: Text(channel == null ? '未选择频道' : '尚未预览', style: light)),
                  if (channel != null || active)
                    Positioned(
                      left: 16, right: 16, bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (onAir != null && !compact) ...[
                            Text(onAir.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: title),
                            Text('${_liveTimeRange(onAir)} · 已播 ${now.difference(onAir.start).inMinutes} 分钟', maxLines: 1, overflow: TextOverflow.ellipsis, style: light.copyWith(fontFeatures: AppType.numbers)),
                            const SizedBox(height: 8),
                            _LiveProgramProgress(program: onAir, now: now, overlay: true),
                            const SizedBox(height: 8),
                          ],
                          Row(
                            children: [
                              if (media?.onTogglePlayback != null)
                                _LiveIconButton(tooltip: media!.playing ? '暂停' : '继续播放', icon: media.playing ? Icons.pause_rounded : Icons.play_arrow_rounded, onPressed: media.onTogglePlayback, overlay: true),
                              if (media?.onToggleMute != null)
                                _LiveIconButton(tooltip: media!.muted ? '取消静音' : '静音', icon: media.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, onPressed: media.onToggleMute, overlay: true),
                              const Expanded(
                                child: SizedBox.shrink(),
                              ),
                              if (active && bounds.maxWidth >= 268)
                                const Expanded(
                                  flex: 4,
                                  child: Text('直播不支持拖动进度', style: light, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ),
                              if (media?.onPictureInPicture != null)
                                _LiveIconButton(tooltip: '画中画', icon: Icons.picture_in_picture_alt_outlined, onPressed: media!.onPictureInPicture, overlay: true),
                              if (onWatch != null)
                                _LiveIconButton(key: const ValueKey('live-workspace-watch'), tooltip: '观看直播', icon: Icons.ondemand_video_rounded, onPressed: onWatch, overlay: true),
                              if (onFullscreen != null)
                                _LiveIconButton(tooltip: '全屏播放', icon: Icons.fullscreen_rounded, onPressed: onFullscreen, overlay: true),
                            ],
                          ),
                        ],
                      ),
                    ),
                  if (glass)
                    IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0x30FFFFFF)),
                          borderRadius: radius,
                        ),
                      ),
                    ),
                ],
              );
              // 第十六批：双击画面直接全屏（单击不改变原有按钮行为）。
              return GestureDetector(
                key: const ValueKey('live-workspace-double-tap-fullscreen'),
                behavior: HitTestBehavior.translucent,
                onDoubleTap: onFullscreen,
                child: surface,
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _LiveProgramInfo extends StatelessWidget {
  const _LiveProgramInfo({required this.tall, required this.current, required this.now, required this.upcoming, required this.onWatch, required this.fullscreen, required this.onFavorite, required this.favorited});

  final bool tall, fullscreen, favorited;
  final EpgProgram? current;
  final DateTime now;
  final Iterable<EpgProgram> upcoming;
  final VoidCallback? onWatch, onFavorite;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final caption = TextStyle(color: p.t3, fontSize: AppType.caption, height: 1.3);
    final program = current;
    final currentDetails = <Widget>[
        Text('正在播出', style: caption),
        const SizedBox(height: 4),
        Text(
          program?.title ?? '暂无节目信息',
          key: const ValueKey('live-workspace-current-program'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: p.t1, fontSize: AppType.title, fontWeight: FontWeight.w600, height: 1.3),
        ),
        if (program != null) ...[
          const SizedBox(height: 4),
          Text(_liveTimeRange(program), style: caption.copyWith(fontFeatures: AppType.numbers), maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 12),
          _LiveProgramProgress(progressKey: const ValueKey('live-epg-progress'), program: program, now: now),
        ],
    ];
    final nextDetails = <Widget>[
        Text('接下来', style: caption),
        if (upcoming.isEmpty)
          Text('暂无预告', style: caption)
        else
          for (final next in upcoming)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Text(_liveEpgTime(next.start), style: caption.copyWith(fontSize: AppType.label, fontFeatures: AppType.numbers)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(next.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.t1, fontSize: AppType.label, height: 1.3))),
                ],
              ),
            ),
    ];
    final actions = <Widget>[
        if (onWatch != null)
          CurtainButton(
            key: ValueKey(fullscreen ? 'live-workspace-fullscreen' : 'live-workspace-watch'),
            label: fullscreen ? '全屏观看' : '观看直播',
            icon: fullscreen ? Icons.fullscreen_rounded : Icons.play_arrow_rounded,
            onPressed: onWatch,
          ),
        if (onFavorite != null)
          Semantics(
            toggled: favorited,
            child: Tooltip(
              message: favorited ? '取消收藏' : '收藏频道',
              child: CurtainButton(
                key: const ValueKey('live-workspace-detail-favorite'),
                label: favorited ? '已收藏频道' : '收藏频道',
                icon: favorited ? Icons.star_rounded : Icons.star_border_rounded,
                variant: CurtainButtonVariant.secondary,
                onPressed: onFavorite,
              ),
            ),
          ),
    ];
    if (context.isGlass) {
      Widget details(List<Widget> items) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: items,
      );
      return Padding(
        key: const ValueKey('live-workspace-program-info'),
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
        child: LayoutBuilder(builder: (context, bounds) {
          final scale = MediaQuery.textScalerOf(context).scale(13) / 13;
          final buttons = Wrap(spacing: 8, runSpacing: 8, children: actions);
          if (bounds.maxWidth < 390 * scale) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [details(currentDetails), details(nextDetails), buttons],
            );
          }
          final wide = bounds.maxWidth >= 720 * scale;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                spacing: wide ? 28 : 16,
                children: [
                  Expanded(child: details(currentDetails)),
                  Expanded(child: details(nextDetails)),
                  if (wide && actions.isNotEmpty) buttons,
                ],
              ),
              if (!wide && actions.isNotEmpty) ...[const SizedBox(height: 12), buttons],
            ],
          );
        }),
      );
    }
    final content = Column(
      mainAxisSize: tall ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...currentDetails,
        SizedBox(height: program != null ? 16 : 12),
        ...nextDetails,
        if (tall) const Spacer(),
        for (final action in actions) ...[const SizedBox(height: 12), action],
      ],
    );
    return Container(
      key: const ValueKey('live-workspace-program-info'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: p.s1, border: Border.all(color: p.line), borderRadius: BorderRadius.circular(AppRadii.md)),
      child: LayoutBuilder(
        builder: (context, bounds) {
          final style = TextButtonTheme.of(context).style ?? const ButtonStyle();
          return TextButtonTheme(
            data: TextButtonThemeData(
              style: style.copyWith(
                // A stretched focus outline alone does not widen the button.
                fixedSize: WidgetStatePropertyAll(Size.fromWidth(bounds.maxWidth)),
              ),
            ),
            child: content,
          );
        },
      ),
    );
  }
}

class _LiveIconButton extends StatelessWidget {
  const _LiveIconButton({super.key, required this.tooltip, required this.icon, required this.onPressed, this.size = 36, this.overlay = false});

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;
  final double size;
  final bool overlay;

  static ButtonStyle style(AppPalette p, double size, {required bool glass, bool overlay = false}) => IconButton.styleFrom(
    fixedSize: Size.square(size),
    minimumSize: Size.square(size),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.standard,
    foregroundColor: overlay ? AppOverlay.foreground : p.t2,
    hoverColor: overlay ? AppOverlay.fill : p.s3,
    shape: glass ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadii.sm)),
    backgroundColor: glass ? (overlay ? const Color(0x1FFFFFFF) : p.t1.withValues(alpha: .08)) : null,
    padding: EdgeInsets.zero,
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return FocusOutline(
      radius: context.isGlass ? AppRadii.pill : AppRadii.sm,
      color: overlay ? AppOverlay.foreground : p.focus,
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 18),
        style: style(p, size, glass: context.isGlass, overlay: overlay),
        onPressed: onPressed,
      ),
    );
  }
}
