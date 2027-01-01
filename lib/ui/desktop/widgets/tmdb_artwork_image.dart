import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../../../core/api/tmdb_episode_cache.dart';
import '../../../core/artwork/poster_byte_cache.dart';
import '../../../core/net/tmdb_image_router.dart';
import '../../../core/settings/models/tmdb_preferences.dart';

ImageProvider tmdbArtworkImage(
  String url, {
  TmdbRouteScope? scope,
  int? targetWidth,
}) {
  final path = TmdbImageEndpoint.requestPath(url);
  return path == null && !TmdbImageEndpoint.ownsUrl(url)
      ? NetworkImage(url)
      : _RoutedImage(
          path == null ? url : '${TmdbImageEndpoint.automatic.baseUrl}$path',
          scope ?? TmdbImageRouter.shared.openScope(),
          targetWidth,
        );
}

class _RoutedImage extends ImageProvider<_RoutedImage> {
  const _RoutedImage(this.url, this.scope, [this.decodeWidth]);

  final String url;
  final TmdbRouteScope scope;

  /// 解码宽度（复刻 Marco 的 `cacheWidth`）：同一张图无论被多少处、
  /// 多少种尺寸请求，字节只下载一次，解码按尺寸各取所需。
  final int? decodeWidth;

  @override
  Future<_RoutedImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _RoutedImage key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: key._load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      // 字节层走 [PosterByteCache]：内存 → 磁盘 → 线路取图（并发合并）。
      final bytes = await PosterByteCache.load(
        'tmdb:$url',
        fetch: () => TmdbImageRouter.shared.readBytes(url, scope: scope),
      );
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final target = decodeWidth;
      if (target == null || target <= 0) return await decode(buffer);
      return await decode(
        buffer,
        getTargetSize: (width, height) => ui.TargetImageSize(
          width: target < width ? target : width,
          height: target < width
              ? (height * target / width).round()
              : height,
        ),
      );
    } catch (_) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is _RoutedImage &&
      other.url == url && identical(other.scope, scope) &&
      other.decodeWidth == decodeWidth;

  @override
  int get hashCode => Object.hash(url, scope, decodeWidth);
}

ImageProvider tmdbEpisodeStillImage(
  String url,
  TmdbEpisodeCache cache, {
  TmdbRouteScope? scope,
}) {
  final path = TmdbImageEndpoint.requestPath(url);
  if (path == null || !path.startsWith('w300/')) {
    return tmdbArtworkImage(url, scope: scope);
  }
  return _CachedEpisodeStill(path.substring(4),
      scope ?? TmdbImageRouter.shared.openScope(), cache);
}

class _CachedEpisodeStill extends ImageProvider<_CachedEpisodeStill> {
  const _CachedEpisodeStill(this.path, this.scope, this.cache);

  final String path;
  final TmdbRouteScope scope;
  final TmdbEpisodeCache cache;

  @override
  Future<_CachedEpisodeStill> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    _CachedEpisodeStill key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: key._load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    Future<ui.Codec> decodeBytes(Uint8List bytes) async =>
        decode(await ui.ImmutableBuffer.fromUint8List(bytes));

    try {
      final saved = await cache.readStill(path);
      if (saved != null) {
        try {
          return await decodeBytes(saved);
        } catch (_) {
          // A corrupt disk entry is a miss, so replace it from the selected route.
        }
      }
      final bytes = await TmdbImageRouter.shared.readBytes(
        '${TmdbImageEndpoint.automatic.baseUrl}w300$path', scope: scope,
      );
      final codec = await decodeBytes(bytes);
      unawaited(cache.writeStill(path, bytes));
      return codec;
    } catch (_) {
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) => other is _CachedEpisodeStill &&
      other.path == path && identical(other.scope, scope) && identical(other.cache, cache);

  @override
  int get hashCode => Object.hash(path, scope, cache);
}
