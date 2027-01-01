/// 弹幕路由偏好。
///
/// - [panda]：内置弹幕引擎（随包分发，直接采集腾讯视频 / 爱奇艺 / 优酷 / 芒果TV / 哔哩哔哩
///   的公开弹幕接口），**不需要填任何地址**，安装即用；
/// - [custom]：用户自己在设置里填的弹幕服务地址（`DanmakuSettings.customApiUrl`），
///   适合自建弹弹play 兼容服务的人；
/// - [automatic]：按「自定义接口优先、其后内置引擎」的顺序自动挑选。
enum DanmakuSource {
  automatic('auto', '自动选择'),
  panda('panda', '内置弹幕'),
  custom('custom', '自定义接口');

  const DanmakuSource(this.id, this.label);

  final String id;
  final String label;

  static DanmakuSource fromJson(Object? value) =>
      values.firstWhere((source) => source.id == value, orElse: () => automatic);
}
