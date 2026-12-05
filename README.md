# PortScan · 跨平台端口扫描器

[![CI](https://github.com/DGxg9420/portscan/actions/workflows/ci.yml/badge.svg)](https://github.com/DGxg9420/portscan/actions/workflows/ci.yml)
[![Release](https://github.com/DGxg9420/portscan/actions/workflows/release.yml/badge.svg)](https://github.com/DGxg9420/portscan/actions/workflows/release.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.50.2-02569B?logo=flutter)](https://flutter.dev)

一个用 Flutter 编写的跨平台端口扫描工具，支持 **TCP**、**UDP** 与
**HTTP(S) URL 探测**，可运行在 Windows、macOS、Linux、Android、iOS 和 Web。
界面为中文，数据全部保存在本机，无账号、无遥测、无云同步。

A cross-platform port scanner built with Flutter. It supports TCP connect
scanning, UDP probing and HTTP(S) URL checks on desktop, mobile and the web.
No account, no telemetry, no cloud sync.

> ⚠️ **仅用于合法授权场景。** 只扫描你本人拥有或已获得明确授权的目标。
> 未经授权的端口扫描可能违反法律法规和服务条款。详见[合规声明](#合规与免责声明)。

---

## 目录

- [功能特性](#功能特性)
- [平台能力](#平台能力)
- [下载与安装](#下载与安装)
- [从源码运行](#从源码运行)
- [扫描模式怎么选](#扫描模式怎么选)
- [端口表达式](#端口表达式)
- [导出格式](#导出格式)
- [构建与打包](#构建与打包)
- [项目结构](#项目结构)
- [测试](#测试)
- [隐私](#隐私)
- [合规与免责声明](#合规与免责声明)
- [参与贡献](#参与贡献)
- [English](#english)

## 功能特性

- **三种扫描模式**：TCP connect、UDP、TCP+UDP；另有 URL/HTTP(S) 探测模式。
- **端口表达式**：支持 `22,80,443`、`8000-8100`、混合表达式与全角逗号，
  自动去重排序，最大 `1-65535`。
- **URL 模板**：`https://example.com:{port}/health` 会按端口展开为多个请求。
- **并发与超时**：内网 / 均衡 / 公网三种预设，高级参数可单独调整。
- **三态结果**：明确区分 `开放`、`可能开放 (open|filtered)`、`关闭`、`错误`，
  UDP 不把“无应答”谎报为开放。
- **实时进度**：完成数、速率、ETA、四类计数实时更新，可随时取消。
- **结果过滤与排序**：按状态、协议、端口筛选，快速定位开放服务。
- **导出**：JSON、CSV（带 BOM，Excel 友好）、TXT 报告。
- **历史记录**：自动保存最近 50 次扫描，可一键复扫。
- **响应式 UI**：桌面左右分栏，移动端单列；深浅色主题跟随系统。
- **平台降级**：Web 仅提供 URL 探测，并在界面中明确说明原因。
- **内置帮助**：快速上手、模式说明、示例、平台差异表与常见问题。

## 平台能力

| 平台 | TCP | UDP | URL | 说明 |
| --- | --- | --- | --- | --- |
| Windows | ✅ | ✅ | ✅ | 完整功能 |
| macOS | ✅ | ✅ | ✅ | 完整功能，需允许出站网络 |
| Linux | ✅ | ✅ | ✅ | 完整功能 |
| Android | ✅ | ⚠️ | ✅ | 移动端自动降低并发/超时 |
| iOS | ⚠️ | ⚠️ | ✅ | 受系统后台与网络策略限制 |
| Web | ❌ | ❌ | ✅ | 浏览器无法建立原始套接字；跨域需目标允许 CORS |

SYN 半开扫描不在 v1.0 范围内：它需要原始套接字与管理员权限，且更容易被
误用于非授权场景。

## 下载与安装

前往 [Releases](https://github.com/DGxg9420/portscan/releases) 下载最新版本：

| 文件 | 平台 | 说明 |
| --- | --- | --- |
| `PortScan-<version>-windows-x64.zip` | Windows 10/11 x64 | 解压后运行 `PortScan.exe` |
| `PortScan-<version>-macos-universal.zip` | macOS (Intel / Apple Silicon) | 解压后拖入“应用程序” |
| `PortScan-<version>-linux-x64.tar.gz` | Linux x64 | 解压后运行 `PortScan` |
| `PortScan-<version>-android.apk` | Android 6.0+ | 允许“安装未知来源应用”后安装 |
| `PortScan-<version>-ios-unsigned.zip` | iOS | **未签名**，需自行用 Xcode 重签 |
| `PortScan-<version>-web.zip` | 任意现代浏览器 | 解压后用静态服务器托管 |
| `SHA256SUMS.txt` | — | 所有产物的校验和 |

注意事项：

- **iOS 产物未签名**，无法直接安装到真机。需要 Apple 开发者账号，用 Xcode
  或 `codesign` 重新签名后通过 TestFlight/Ad Hoc 分发。仓库不包含任何证书。
- **macOS 产物为 ad-hoc 签名**，首次打开可能被 Gatekeeper 拦截。可在
  “系统设置 → 隐私与安全性”中允许，或执行
  `xattr -dr com.apple.quarantine PortScan.app`。
- **Android 默认使用调试签名**，便于直接安装测试。正式分发请配置自己的
  keystore，见[构建与打包](#构建与打包)。
- Web 版必须通过 HTTP(S) 访问，直接双击 `index.html` 无法运行。例如：

  ```bash
  cd PortScan-<version>-web
  python3 -m http.server 8080
  # 打开 http://127.0.0.1:8080
  ```

## 从源码运行

环境要求：

- Flutter **3.50.2**（stable）或更新版本，Dart 3.14.2+
- 对应平台工具链：
  - Android：Android SDK + JDK 17
  - iOS/macOS：macOS + Xcode
  - Windows：Visual Studio 2022（Desktop development with C++）
  - Linux：`clang cmake ninja-build pkg-config libgtk-3-dev liblzma-dev`

```bash
git clone https://github.com/DGxg9420/portscan.git
cd portscan
flutter pub get
flutter run -d chrome     # 或 -d windows / -d macos / -d linux
```

运行检查：

```bash
flutter analyze
flutter test
```

## 扫描模式怎么选

- **URL 探测（推荐用于确认服务可用性）**：发送真实 HTTP(S) 请求，能穿透
  CDN/负载均衡看到业务状态。支持 `{port}` 模板、超时、重试、跟随重定向与
  忽略证书错误。
- **TCP**：只验证三次握手。速度快，适合内网资产摸底；对 CDN 域名可能只连到
  边缘节点。
- **UDP**：无连接协议。目标不回复时无法区分“开放但无应答”和“被过滤”，
  因此结果标记为 `可能开放`。
- **TCP+UDP**：同时跑两种探测，结果按协议分列。

## 端口表达式

| 输入 | 结果 |
| --- | --- |
| `22,80,443` | 22, 80, 443 |
| `8000-8003` | 8000, 8001, 8002, 8003 |
| `80，443、8080` | 80, 443, 8080（支持全角分隔符） |
| `1-65535` | 全端口 |
| `443,80,443` | 自动去重并升序 |

非法输入（`0`、`65536`、`100-50`、`abc`）会在开始扫描前给出明确错误。

## 导出格式

- **JSON**：包含 `app`、`schema_version`、`scan` 元数据与 `results` 数组，
  适合二次处理。
- **CSV**：UTF-8 BOM + 表头，字段自动转义，可直接用 Excel 打开。
- **TXT**：人类可读报告，包含目标、模式、耗时、统计与逐条结果。

桌面端优先写入系统“下载”目录，移动端写入应用文档目录，Web 端通过浏览器
下载。导出完成后界面会显示保存位置。

## 构建与打包

```bash
# Web
flutter build web --release

# Android（默认回退到调试签名）
flutter build apk --release

# iOS（无签名 .app）
flutter build ios --release --no-codesign

# macOS
flutter build macos --release

# Linux
flutter build linux --release

# Windows
flutter build windows --release
```

### Android 正式签名

1. 生成 keystore：

   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks \
     -keyalg RSA -keysize 2048 -validity 10000 -alias portscan
   ```

2. 创建 `android/key.properties`（已被 `.gitignore` 忽略）：

   ```properties
   storePassword=...
   keyPassword=...
   keyAlias=portscan
   storeFile=app/upload-keystore.jks
   ```

3. 重新执行 `flutter build apk --release`。

在 CI 中可通过 Secrets 写入该文件，或直接使用自己的构建流水线。

### 发布流程

推送 `v*` 标签即可触发多平台构建与 Release：

```bash
git tag v1.0.0
git push origin v1.0.0
```

工作流会构建六个平台的产物、生成 `SHA256SUMS.txt`，并附带自动生成的
Release Notes 发布。

## 项目结构

```text
lib/
  core/
    models/           扫描配置、结果、进度、历史、设置
    scanners/         扫描调度与 IO/Web 实现
      io/             Isolate worker、TCP/UDP/URL 探测
    export/           JSON/CSV/TXT 导出与跨平台写入
    storage/          shared_preferences 封装
    port_parser.dart  端口表达式解析
    url_expander.dart URL 模板展开
    config_validator.dart 表单校验
  state/              AppState + AppScope
  ui/                 主题、页面与组件
test/                 核心逻辑单元测试
```

扫描内核在独立 Isolate 中运行 worker pool，UI 线程只接收进度与结果事件，
因此扫描大端口范围时界面仍然流畅。Web 端通过条件导入替换为 HTTP 探测实现。

## 测试

```bash
flutter test
flutter analyze
```

当前测试覆盖端口解析、URL 展开、配置校验、扫描计划、进度计算、导出格式、
错误分类与配置序列化。

## 隐私

- 无账号、无分析 SDK、无崩溃上报、无云同步。
- 扫描目标、结果、历史与设置仅保存在本机。
- Web 版不会把结果上传到任何服务器；但请注意，目标站点会看到你的请求。

## 合规与免责声明

本软件仅用于合法的网络运维、教学与**已获授权**的安全测试。

使用者必须确保对扫描目标拥有明确授权，并遵守所在国家/地区的法律法规。
未经授权扫描他人网络或主机可能构成违法行为。

软件按“原样”提供，不附带任何明示或暗示担保；作者与贡献者不对使用本软件
造成的任何直接或间接损失承担责任。完整条款见 [LICENSE](LICENSE)。

## 参与贡献

欢迎提交 Issue 与 Pull Request。开始之前请阅读
[CONTRIBUTING.md](CONTRIBUTING.md) 与
[CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)。安全问题请按
[SECURITY.md](SECURITY.md) 私下报告。

## English

**PortScan** is a cross-platform port scanner written in Flutter. It runs on
Windows, macOS, Linux, Android, iOS and the web.

Highlights:

- TCP connect, UDP and TCP+UDP scanning, plus HTTP(S) URL probing.
- Port expressions such as `22,80,443` and `8000-8100`, up to `1-65535`.
- `{port}` URL templates, concurrency presets, timeout and retry controls.
- Honest tri-state results: `open`, `open|filtered`, `closed`, `error`.
- Live progress with throughput and ETA, result filtering and cancellation.
- JSON / CSV / TXT export, scan history and responsive Material 3 UI.
- Web build degrades to URL probing only, because browsers cannot open raw
  sockets. Cross-origin targets must allow CORS.

Build from source:

```bash
flutter pub get
flutter analyze
flutter test
flutter run -d chrome
```

Release artifacts are produced by GitHub Actions on every `v*` tag. The iOS
artifact is unsigned and must be re-signed with your own Apple developer
account. The Android artifact uses the debug key unless you provide a
`android/key.properties` keystore.

**Legal:** Use PortScan only on hosts you own or are explicitly authorized to
test. Unauthorized scanning may be illegal. The software is provided "as is",
without warranty of any kind. See [LICENSE](LICENSE).

Contributions are welcome — please read [CONTRIBUTING.md](CONTRIBUTING.md)
first. Licensed under the [MIT License](LICENSE).
