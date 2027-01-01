# 大叔TV（dashu-tv）

面向电视大屏的影视聚合播放器：Windows 大屏版，接电视 / 客厅迷你主机，遥控器或手柄就能选片、播放、切集。

<p align="center">
  <img src="assets/icons/app_icon.png" width="128" alt="大叔TV 图标">
</p>

<p align="center">
  <img src="https://img.shields.io/badge/平台-Windows%20x64-0078D4" alt="平台">
  <img src="https://img.shields.io/badge/版本-0.1.0-2ea44f" alt="版本">
  <img src="https://img.shields.io/badge/许可证-GPL--3.0-blue" alt="许可证">
</p>

## 简介

大叔TV 基于开源项目 **大叔TV（dashu-tv）** 修改而来：保留它的 Tvbox 配置导入、spider 解析层、libmpv 播放内核与点播 / 直播全套能力，把界面与交互改造为电视大屏场景，并换掉品牌、图标、安装器与用户代理。

- 播放内核：libmpv（media_kit），硬件解码、多轨切换、倍速与断点续播。
- 解析层：内置 JVM 运行时，可直接运行既有生态的 spider 插件，现有站点配置基本可以原样复用。
- 内容来源：软件本身不提供任何内容源，播放内容来自你自己导入的配置。

## 电视模式（大叔TV 新增）

电视模式是这一版的主要改造，源码在 `lib/ui/tv/tv_mode.dart`。

| 能力 | 说明 |
| --- | --- |
| 键位归一 | 遥控器 `OK/确认`、手柄 `A` → 激活当前焦点；`返回`、手柄 `B` → 先交给当前页处理，处理不了再退一层路由；`播放/暂停`、`上一集/下一集`、快进/快退 → 直接投给播放器 |
| 10-foot 字号 | 全局字号按倍率放大（默认 1.12×），三米外也看得清；布局仍按窗口自适应，不做像素拉伸 |
| 启动全屏 | 启动后自动进全屏，不用再找全屏按钮 |
| 光标自动隐藏 | 鼠标静止 3 秒隐藏指针，一动即恢复 |

启用方式（三选一）：

```powershell
# 1) 运行时参数
dashu_tv.exe --tv

# 2) 自定义字号倍率 / 保持窗口模式
dashu_tv.exe --tv --tv-scale=1.2
dashu_tv.exe --tv --tv-windowed

# 3) 打包成电视版默认开启
flutter build windows --release --dart-define=DASHU_TV_MODE=true --dart-define=DASHU_TV_UI_SCALE=1.15
```

`--no-tv` 可强制关掉电视模式，回到桌面端原尺寸交互。

## 功能

点播与直播共用一套界面；以下是随包能力，内容仍取决于你导入的配置。

- 支持 Tvbox 影视配置 JSON、多仓清单与 CMS 资源站清单导入，站点相对地址自动还原，站点可逐个体检。
- 支持猫源 Node、Python、道长 T3 PHP 脚本与 T4 HTTP 接口，以及 XPTV、NowShowTime、drpy2 等订阅格式。
- 片库按站点 / 分类 / 地区 / 年份筛选，滚动到底自动翻页；全局搜索逐站显示结果。
- 详情页可切换线路、选集、查看更新进度，可查找其他站点的同片候选。
- 直播支持 TXT / M3U / M3U8 / JSON 频道表导入，频道分组、搜索与 EPG 节目单。
- 播放器：libmpv 内核、硬件解码、0.5–3.0 倍速、音轨 / 视轨 / 字幕轨切换、片头片尾跳过、失败自动换线。
- 弹幕：在「设置 → 播放器与解码 → 弹幕 → 自定义接口」填自己的弹幕服务地址即可用，不填不发任何请求。
- 历史、收藏与偏好支持一键备份恢复；数据目录可自行指定。

## 从源码构建

需要 Flutter 3.44+ 与 Visual Studio（含「使用 C++ 的桌面开发」工作负载）。

```powershell
flutter pub get
flutter build windows --release --dart-define=DASHU_TV_MODE=true
```

一键出安装包（便携 ZIP + Inno Setup 安装器，需要 Inno Setup 6）：

```powershell
.\scripts\build_windows.ps1 -Version 0.1.0
```

产物体名：`dashu-tv-windows-x64-v<版本>-portable.zip` / `-setup.exe`，主程序 `dashu_tv.exe`。

直播脚本服务与 PHP / Node / Python / JRE 运行时的准备步骤沿用上游文档：`companion/`、`scripts/setup_php_runtime.ps1`、`scripts/create_minimal_jre.ps1`。`companion/noderuntime` 与 `runtime/jre` 可随仓库保留；`companion/phpruntime`、`companion/pyruntime` 等大体积本地构建产物由 `.gitignore` 排除，需要在构建机准备。Python 版本、依赖哈希和 `pywasm` 安装口径见 `companion/python-runtime-dependencies.json`。

## 与上游的关系

- 上游项目：**修狗TV** — <https://github.com/qfw66/xiugou-tv>（GPL-3.0）。
- 本仓库是它的修改版：品牌、图标、窗口标题、安装器、`关于` 页、启动日志、User-Agent 等改为大叔TV；新增电视模式；更新检查指向大叔TV 自己的 GitHub Releases，并要求发布包附带 SHA256SUMS。
- `android-bridge`、`companion`、`tools` 目录及其内部常量（方法通道名、脚本侧环境变量、解析层文件名）保持上游原样，不随品牌改名，以免破坏解析层与安卓桥接。
- 上游的产品形态与交互参考了 FongMi 系列（<https://github.com/FongMi/TV>）与 TVBox / CatVod 生态，解析层遵循 CatVod spider 契约。

## 许可证

本项目以 **GPL-3.0** 协议发布，详见 [LICENSE](LICENSE)；上游署名与修改声明见 [NOTICE](NOTICE)。第三方组件清单见 [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md)。
