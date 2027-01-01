import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'danmaku_api.dart';
import 'danmaku_models.dart';
import 'danmaku_source.dart';

/// 内置弹幕引擎：进程管理 + 本地 HTTP 调用。
///
/// 引擎本体是随安装包分发的 `danmu/danmu-server.cjs`（PandaTv / danmu_api 的多平台采集逻辑，
/// 由 Node.js 运行）。这里负责：
/// 1. 找到随包的 `node.exe` 与脚本（安装目录、开发目录、PATH 三级回退）；
/// 2. 首次用到弹幕时拉起一个只监听 127.0.0.1 的子进程，读它打印的 PORT；
/// 3. 提供 `/search`、`/comments` 两个接口的封装；进程挂了下次自动重启。
class DanmuEngine {
  DanmuEngine._();

  static final DanmuEngine instance = DanmuEngine._();

  static const Duration _startTimeout = Duration(seconds: 20);
  static const Duration _searchTimeout = Duration(seconds: 60);
  static const Duration _commentTimeout = Duration(seconds: 90);

  Process? _process;
  int? _port;
  Future<int?>? _starting;
  final _client = HttpClient()..findProxy = ((_) => 'DIRECT');

  /// 当前是否已经有监听的子进程。
  bool get running => _port != null && _process != null;

  /// 最近一次启动失败的原因（给播放页提示用）。
  String? lastError;

  /// 保证引擎已启动，返回本机端口；失败返回 null。
  Future<int?> ensureStarted() {
    if (_port != null) return Future.value(_port);
    return _starting ??= _start().whenComplete(() => _starting = null);
  }

  Future<int?> _start() async {
    final script = _resolveScript();
    if (script == null) {
      lastError = '缺少内置弹幕引擎文件（danmu/danmu-server.cjs）';
      return null;
    }
    final node = _resolveNode(script);
    if (node == null) {
      lastError = '缺少内置弹幕引擎运行时（danmu/node.exe）';
      return null;
    }
    try {
      final process = await Process.start(
        node,
        [script, '--port=0'],
        workingDirectory: p.dirname(script),
        runInShell: false,
        includeParentEnvironment: true,
      );
      final portCompleter = Completer<int?>();
      final outSub = process.stdout
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .listen((line) {
        final match = RegExp(r'^PORT=(\d+)$').firstMatch(line.trim());
        if (match != null && !portCompleter.isCompleted) {
          portCompleter.complete(int.parse(match.group(1)!));
        }
      });
      unawaited(process.stderr.drain<void>());
      final port = await portCompleter.future.timeout(
        _startTimeout,
        onTimeout: () => null,
      );
      if (port == null) {
        await outSub.cancel();
        process.kill();
        lastError = '内置弹幕引擎启动超时';
        return null;
      }
      _process = process;
      _port = port;
      lastError = null;
      // 进程退出后清空状态，下次用到时重启。
      unawaited(process.exitCode.then((_) {
        outSub.cancel();
        if (identical(_process, process)) {
          _process = null;
          _port = null;
        }
      }));
      return port;
    } on ProcessException catch (error) {
      lastError = '无法启动内置弹幕引擎：${error.message}';
      return null;
    }
  }

  /// 安装目录 → 当前工作目录（开发态）→ 源码树里的 danmu 目录。
  String? _resolveScript() {
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final cwd = Directory.current.path;
    final candidates = <String>[
      p.join(exeDir, 'danmu', 'danmu-server.cjs'),
      p.join(exeDir, 'danmu-server.cjs'),
      p.join(cwd, 'danmu', 'danmu-server.cjs'),
      p.join(cwd, '..', 'danmu', 'danmu-server.cjs'),
      p.join(exeDir, 'companion', 'danmu', 'danmu-server.cjs'),
    ];
    for (final candidate in candidates) {
      if (File(candidate).existsSync()) return p.normalize(candidate);
    }
    return null;
  }

  /// danmu 目录优先，其次工程自带 Node 运行时，最后退回 PATH 里的 node。
  String? _resolveNode(String script) {
    final scriptDir = p.dirname(script);
    final exeDir = p.dirname(Platform.resolvedExecutable);
    final exeName = Platform.isWindows ? 'node.exe' : 'node';
    final candidates = <String>[
      p.join(scriptDir, exeName),
      p.join(exeDir, 'companion', 'noderuntime', exeName),
      p.join(exeDir, 'noderuntime', exeName),
      p.join(Directory.current.path, 'companion', 'noderuntime', exeName),
    ];
    for (final candidate in candidates) {
      if (File(candidate).existsSync()) return p.normalize(candidate);
    }
    // PATH 回退：用 where/which 探测一次，避免把不存在的东西交给 Process.start。
    try {
      final probe = Platform.isWindows
          ? Process.runSync('where', [exeName], runInShell: true)
          : Process.runSync('which', [exeName]);
      if (probe.exitCode == 0) {
        final first = probe.stdout
            .toString()
            .split(RegExp(r'\r?\n'))
            .map((line) => line.trim())
            .firstWhere((line) => line.isNotEmpty, orElse: () => '');
        if (first.isNotEmpty && File(first).existsSync()) return first;
      }
    } on ProcessException {
      // 没有就没有，交给调用方提示。
    }
    return null;
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, Object?> body, {
    Duration timeout = _searchTimeout,
  }) async {
    final port = await ensureStarted();
    if (port == null) {
      throw DanmakuException(lastError ?? '内置弹幕引擎不可用');
    }
    final uri = Uri.parse('http://127.0.0.1:$port$path');
    try {
      final request = await _client.postUrl(uri).timeout(const Duration(seconds: 8));
      request.headers.contentType = ContentType.json;
      final bytes = utf8.encode(jsonEncode(body));
      request.add(bytes);
      final response = await request.close().timeout(timeout);
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(timeout);
      if (response.statusCode != HttpStatus.ok) {
        throw DanmakuException('内置弹幕引擎返回 ${response.statusCode}');
      }
      final decoded = jsonDecode(text);
      if (decoded is! Map<String, dynamic>) {
        throw const DanmakuException('内置弹幕引擎响应格式错误');
      }
      return decoded;
    } on DanmakuException {
      rethrow;
    } on TimeoutException {
      throw const DanmakuException('内置弹幕引擎超时');
    } on SocketException {
      _reset();
      throw const DanmakuException('内置弹幕引擎未启动');
    } on FormatException {
      throw const DanmakuException('内置弹幕引擎响应格式错误');
    }

  }

  Future<Map<String, dynamic>> comments(
    String platform,
    String episodeBase64, {
    Duration timeout = _commentTimeout,
  }) =>
      post('/comments', {'platform': platform, 'u': episodeBase64}, timeout: timeout);

  void _reset() {
    _process?.kill();
    _process = null;
    _port = null;
  }

  /// 退出应用时调用（幂等）。
  void dispose() {
    _reset();
    _client.close(force: true);
  }
}

/// 内置弹幕引擎的 [DanmakuApi] 实现：搜索返回「分集候选」，取数走本地引擎。
///
/// 候选名沿用弹幕服务的通用格式
/// `作品名(年份)【类型】from 平台 - 第N集`，这样 [DanmakuMatcher] 仍能按片名 / 季 / 集号校验；
/// 候选地址是 `panda://ep?...`，带平台与分集地址，由本类自己解析，不会真的去请求这个 scheme。
class PandaDanmakuApi extends DanmakuApi {
  PandaDanmakuApi() : super(source: DanmakuSource.panda, base: '');

  static const String _scheme = 'panda';

  @override
  Future<List<DanmakuCandidate>> search(
    String name,
    String episode, {
    DanmakuCancelToken? cancel,
  }) async {
    final keyword = name.trim();
    if (keyword.isEmpty) return const [];
    return _searchEpisodes(keyword, cancel: cancel);
  }

  @override
  Future<List<DanmakuCandidate>> searchKeyword(
    String keyword, {
    DanmakuCancelToken? cancel,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return const [];
    return _searchEpisodes(trimmed, cancel: cancel);
  }

  Future<List<DanmakuCandidate>> _searchEpisodes(
    String keyword, {
    DanmakuCancelToken? cancel,
  }) async {
    if (cancel?.isCancelled ?? false) throw const DanmakuException('已取消');
    final payload = await DanmuEngine.instance.post('/search', {'keyword': keyword});
    if (cancel?.isCancelled ?? false) throw const DanmakuException('已取消');
    final episodes = payload['episodes'];
    if (episodes is! List) return const [];
    final out = <DanmakuCandidate>[];
    for (final item in episodes) {
      if (item is! Map) continue;
      final name = item['name']?.toString().trim() ?? '';
      final platform = item['platform']?.toString() ?? '';
      final encoded = item['u']?.toString() ?? '';
      if (name.isEmpty || platform.isEmpty || encoded.isEmpty) continue;
      out.add(DanmakuCandidate(
        name: name,
        url: Uri(
          scheme: _scheme,
          host: 'ep',
          queryParameters: {'p': platform, 'u': encoded},
        ).toString(),
      ));
    }
    return out;
  }

  /// 分集弹幕：把引擎返回的 `[时间, 模式, 颜色, 文本]` 转成弹幕服务通用的
  /// `{"comments":[{"p":"秒,模式,颜色","m":"文本"}]}`，交给 [DanmakuTrack] 统一解析。
  @override
  Future<String> fetchComments(
    DanmakuCandidate candidate, {
    DanmakuCancelToken? cancel,
  }) async {
    final uri = Uri.tryParse(candidate.url);
    if (uri == null || uri.scheme != _scheme) {
      throw const DanmakuException('弹幕取数地址无效');
    }
    final platform = uri.queryParameters['p'] ?? '';
    final encoded = uri.queryParameters['u'] ?? '';
    if (platform.isEmpty || encoded.isEmpty) {
      throw const DanmakuException('弹幕取数地址无效');
    }
    if (cancel?.isCancelled ?? false) throw const DanmakuException('已取消');
    final payload =
        await DanmuEngine.instance.comments(platform, encoded);
    if (cancel?.isCancelled ?? false) throw const DanmakuException('已取消');
    if (payload['ok'] == false) {
      final error = payload['error']?.toString() ?? '';
      throw DanmakuException(error.isEmpty ? '弹幕取数失败' : '弹幕取数失败：$error');
    }
    final comments = payload['comments'];
    if (comments is! List) {
      throw const DanmakuException('弹幕响应格式错误');
    }
    final converted = <Map<String, Object?>>[];
    for (final item in comments) {
      if (item is! List || item.length < 4) continue;
      final time = item[0];
      final mode = item[1];
      final color = item[2];
      final text = item[3]?.toString() ?? '';
      if (text.isEmpty) continue;
      converted.add({
        'p': '$time,$mode,$color',
        'm': text,
      });
    }
    return jsonEncode({'count': converted.length, 'comments': converted});
  }

  // 关闭时释放基类建的空闲 HTTP 客户端；引擎进程是全局单例，随应用退出。
}
