import 'package:flutter/material.dart';

import '../../theme/app_palette.dart';
import '../../theme/app_tokens.dart';

/// 起播 / 切源时的加载动图。
///
/// v0.1.7 起换成「大叔跳舞」：一张透明底的跳舞大叔，配合轻微的左右摆动与
/// 上下起伏，看着像真在跳；系统开启「减少动态效果」时退回静态图 + 沙漏图标。
class DesktopGifLoading extends StatefulWidget {
  const DesktopGifLoading({super.key, required this.label});

  static const firstAsset = 'assets/config_loading/dashu_dance.png';
  final String label;

  @override
  State<DesktopGifLoading> createState() => _DesktopGifLoadingState();
}

class _DesktopGifLoadingState extends State<DesktopGifLoading>
    with SingleTickerProviderStateMixin {
  static const _asset = DesktopGifLoading.firstAsset;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.palette.t2;
    final still = Icon(Icons.hourglass_empty_rounded, color: color);
    final reduced = AppMotion.reduced(context);
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: 96,
            child: reduced
                ? Image.asset(
                    _asset,
                    fit: BoxFit.contain,
                    cacheWidth: 192,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => still,
                  )
                : AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      // 摆动 ±7°，配合 3px 起伏：像跟着节拍在跳。
                      final t = Curves.easeInOut.transform(_controller.value);
                      return Transform.translate(
                        offset: Offset(0, -3 * t),
                        child: Transform.rotate(
                          angle: (t - 0.5) * 0.24,
                          child: child,
                        ),
                      );
                    },
                    child: Image.asset(
                      _asset,
                      fit: BoxFit.contain,
                      cacheWidth: 192,
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => still,
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            widget.label,
            textAlign: TextAlign.center,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}
