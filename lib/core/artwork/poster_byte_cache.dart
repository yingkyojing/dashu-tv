import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../net/http_client_factory.dart';
import '../storage/data_directory_manager.dart';

/// 海报字节缓存：复刻 Marco Movie `PosterLoader` 的取图链路。
///
/// 原版（`flutter/lib/ui/poster_image.dart`）的顺序是：
/// 1. **内存 LRU**（`_memory`，112MiB 上限）命中就直接返回，连网络请求都不发；
/// 2. **并发合并**（`_inflight`）：同一地址被一屏十几张卡片同时请求时只下载一次；
/// 3. **磁盘缓存**（`.img` 文件、`FNV1a64` 命名、先写 `.tmp` 再 `rename`、
///    按最旧修改时间淘汰到上限）；
/// 4. **网络**：`HttpClient` 连接超时 4.5s、单图 15MiB 上限、按文件头判断是不是图。
///
/// 这里把 1–4 原样搬过来，作为大叔TV 所有海报 / 剧照 / 头图的字节层：
/// 组件层（`tmdb_artwork_image`、`douban_poster_image`、`SitePosterImage`）只保留
/// 各自的取图策略（路由线路、UA/Referer、webp 优先、回落地址），命中不到时再来要字节。
/// 好处是同一张图无论被请求多少次、分成多少个尺寸、隔了多少次重启，都只下载一次。
class PosterByteCache {
  PosterByteCache._();

  /// 内存上限（对齐 Marco 的 112MiB，按桌面端略降）。
  static const int maxMemoryBytes = 96 * 1024 * 1024;

  /// 磁盘上限（对齐 Marco 的 100MiB，桌面磁盘更宽裕，放到 256MiB）。
  static const int maxDiskBytes = 256 * 1024 * 1024;

  /// 单张图字节上限，超过就不当图处理（对应 Marco `_maxImageBytes`）。
  static const int maxImageBytes = 16 * 1024 * 1024;

  /// 缓存目录名，落在数据目录下（`设置 → 存储` 里能跟着一起搬走）。
  static const String directoryName = 'poster_cache';

  static final LinkedHashMap<String, Uint8List> _memory = LinkedHashMap();
  static int _memoryBytes = 0;

  static final Map<String, Future<Uint8List>> _inflight = {};

  static final HttpClient _client = HttpClientFactory.createHttpClient(
    connectionTimeout: const Duration(milliseconds: 4500),
    idleTimeout: const Duration(seconds: 25),
  );

  static Directory? _directory;
  static Future<Directory?>? _directoryFuture;
  static bool _startupPruned = false;
  static int _writesSincePrune = 0;
  static Future<void>? _pruneInFlight;

  /// 同步读内存：命中时组件层可以直接画，不用等一帧下载。
  static Uint8List? peek(String key) {
    final cached = _memory.remove(key);
    if (cached == null) return null;
    _memory[key] = cached;
    return cached;
  }

  /// 取图：内存 → 磁盘 → [fetch]（并发合并）。
  ///
  /// [fetch] 由调用方提供（TMDB 线路选择、豆瓣 webp 尝试、站源请求头都在里面），
  /// 只负责把字节拿回来；缓存、去重、落盘、淘汰全部由这里统一处理。
  static Future<Uint8List> load(
    String key, {
    required Future<Uint8List> Function() fetch,
    bool persist = true,
  }) {
    final memoryHit = peek(key);
    if (memoryHit != null) return SynchronousFuture<Uint8List>(memoryHit);

    final pending = _inflight[key];
    if (pending != null) return pending;

    late final Future<Uint8List> future;
    future = () async {
      if (persist) {
        final diskBytes = await _readDisk(key);
        if (diskBytes != null) {
          _remember(key, diskBytes);
          return diskBytes;
        }
      }
      final bytes = await fetch();
      if (bytes.isEmpty || !looksLikeImage(bytes)) {
        throw const FormatException('返回内容不是图片');
      }
      _remember(key, bytes);
      if (persist) unawaited(_writeDisk(key, bytes));
      return bytes;
    }().whenComplete(() {
      if (identical(_inflight[key], future)) _inflight.remove(key);
    });

    _inflight[key] = future;
    return future;
  }

  /// 直接联网取字节（`HttpClient` 版 `_fetch`，供站源 / 豆瓣这类自带头的海报复用）。
  static Future<Uint8List> fetchBytes(
    String url, {
    Map<String, String> headers = const {},
    Duration timeout = const Duration(seconds: 12),
  }) async {
    HttpClientRequest? request;
    try {
      request = await _client.getUrl(Uri.parse(url)).timeout(timeout);
      request.followRedirects = true;
      request.maxRedirects = 6;
      headers.forEach(request.headers.set);
      final response = await request.close().timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: Uri.parse(url));
      }
      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.timeout(timeout)) {
        builder.add(chunk);
        if (builder.length > maxImageBytes) {
          throw const HttpException('图片超过大小上限');
        }
      }
      final bytes = builder.takeBytes();
      if (!looksLikeImage(bytes)) {
        throw const FormatException('返回内容不是图片');
      }
      return bytes;
    } catch (_) {
      try {
        request?.abort();
      } catch (_) {}
      rethrow;
    }
  }

  /// 按文件头判断是不是图片（对齐 Marco `_looksLikeImage`），
  /// 避免把 404 页面、登录跳转按图片缓存下来。
  static bool looksLikeImage(Uint8List b) {
    if (b.length < 12) return false;
    if (b[0] == 0xFF && b[1] == 0xD8) return true; // JPEG
    if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
      return true; // PNG
    }
    if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) return true; // GIF
    if (b[0] == 0x52 &&
        b[1] == 0x49 &&
        b[2] == 0x46 &&
        b[3] == 0x46 &&
        b[8] == 0x57 &&
        b[9] == 0x45 &&
        b[10] == 0x42 &&
        b[11] == 0x50) {
      return true; // WEBP
    }
    if (b[0] == 0x42 && b[1] == 0x4D) return true; // BMP
    if (b[4] == 0x66 && b[5] == 0x74 && b[6] == 0x79 && b[7] == 0x70) {
      return true; // AVIF / HEIC
    }
    return false;
  }

  static void _remember(String key, Uint8List bytes) {
    _memory.remove(key);
    _memory[key] = bytes;
    _memoryBytes += bytes.length;
    while (_memory.isNotEmpty &&
        (_memoryBytes > maxMemoryBytes || _memory.length > 900)) {
      final oldest = _memory.keys.first;
      _memoryBytes -= _memory.remove(oldest)!.length;
    }
  }

  static Future<Directory?> directory() {
    final ready = _directory;
    if (ready != null) return SynchronousFuture<Directory?>(ready);
    return _directoryFuture ??= () async {
      try {
        final dir = Directory(p.join(DataDirectoryManager.currentPath, directoryName));
        if (!await dir.exists()) await dir.create(recursive: true);
        _directory = dir;
        if (!_startupPruned) {
          _startupPruned = true;
          await pruneIfNeeded(dir);
        }
        return dir;
      } catch (_) {
        return null;
      }
    }();
  }

  static Future<File?> _fileFor(String key) async {
    final dir = await directory();
    if (dir == null) return null;
    return File(p.join(dir.path, '${fnv1a64(key)}.img'));
  }

  static Future<Uint8List?> _readDisk(String key) async {
    try {
      final file = await _fileFor(key);
      if (file == null || !await file.exists()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || !looksLikeImage(bytes)) {
        unawaited(file.delete().catchError((_) => file));
        return null;
      }
      // 命中即刷新 mtime，淘汰时按「最久没用」而不是「最早下载」。
      unawaited(file.setLastModified(DateTime.now()).catchError((_) => file));
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _writeDisk(String key, Uint8List bytes) async {
    try {
      final file = await _fileFor(key);
      if (file == null) return;
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename(file.path);
      _writesSincePrune++;
      if (_writesSincePrune >= 24) {
        _writesSincePrune = 0;
        await pruneIfNeeded(file.parent);
      }
    } catch (_) {
      // 磁盘不可写不影响看片
    }
  }

  /// 超过 [maxDiskBytes] 时按最旧 mtime 淘汰（对齐 Marco `_pruneDiskCacheIfNeeded`）。
  static Future<void> pruneIfNeeded(Directory dir) async {
    final running = _pruneInFlight;
    if (running != null) {
      await running;
      return;
    }
    final op = () async {
      try {
        if (!await dir.exists()) return;
        final entries = <({File file, int size, DateTime modified})>[];
        var total = 0;
        await for (final entity in dir.list()) {
          if (entity is! File || !entity.path.endsWith('.img')) continue;
          try {
            final stat = await entity.stat();
            total += stat.size;
            entries.add((file: entity, size: stat.size, modified: stat.modified));
          } catch (_) {}
        }
        if (total <= maxDiskBytes) return;
        entries.sort((a, b) => a.modified.compareTo(b.modified));
        for (final entry in entries) {
          if (total <= maxDiskBytes) break;
          try {
            await entry.file.delete();
            total -= entry.size;
          } catch (_) {}
        }
      } catch (_) {}
    }();
    _pruneInFlight = op;
    try {
      await op;
    } finally {
      if (identical(_pruneInFlight, op)) _pruneInFlight = null;
    }
  }

  static Future<int> diskBytes() async {
    try {
      final dir = await directory();
      if (dir == null || !await dir.exists()) return 0;
      var total = 0;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  static Future<void> clear() async {
    _memory.clear();
    _memoryBytes = 0;
    _inflight.clear();
    try {
      final dir = await directory();
      if (dir == null || !await dir.exists()) return;
      await for (final entity in dir.list()) {
        try {
          await entity.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// 与 Marco 同款 `FNV1a64`：短、稳定、无依赖，地址变了文件名就变。
  static String fnv1a64(String input) {
    var h1 = 0x811C9DC5;
    var h2 = 0x050C5D1F;
    for (final unit in input.codeUnits) {
      h1 = ((h1 ^ unit) * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 ^ (unit + 31)) * 0x01000193) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}'
        '${h2.toRadixString(16).padLeft(8, '0')}';
  }
}

/// 解码宽度量化：复刻 Marco 的 `cacheWidth` 策略——
/// 按物理像素算，再向上对齐到 180 的整数倍，让「同一尺寸档」的海报共用同一份解码结果，
/// 既不糊（大于等于实际显示像素），又不会为了一点差异重复解码。
class PosterDecodeWidth {
  PosterDecodeWidth._();

  static const int quantum = 180;

  /// [logicalWidth] 是布局宽度（逻辑像素），[devicePixelRatio] 由调用方给。
  static int? resolve(double logicalWidth, double devicePixelRatio, {int? cap}) {
    if (logicalWidth <= 0 || devicePixelRatio <= 0) return null;
    final physical = (logicalWidth * devicePixelRatio).ceil();
    final stepped = ((physical + quantum - 1) ~/ quantum) * quantum;
    if (cap != null && cap > 0 && stepped > cap) return cap;
    return stepped;
  }
}
