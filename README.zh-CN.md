[English](README.md) | [简体中文](README.zh-CN.md)

# DailyTick

DailyTick 是一款事项记录 / 习惯打卡应用。你可以记录每日进度、回顾历史数据，并为事项或习惯添加小记，数据保存在本地，支持 WebDAV 备份和本地数据库加密。应用动效流畅、且保持简洁美观的设计。

## 功能介绍

- **每日打卡**：管理习惯，设置每日或周期目标，使用分类整理习惯，并归档需要保留的历史习惯。
- **历史与统计**：通过日历热力图、进度统计和习惯详情回顾记录；详情卡片支持统一排序，也可为每个习惯单独排序。
- **习惯小记**：为习惯记录小记，按习惯查看或在全局汇总中搜索，并设置是否在全局列表中展示。
- **动画与外观**：应用拥有流畅的动画效果；支持浅色、深色主题、个性化选项及两款可切换的桌面图标。
- **灵活的首页**：调整习惯顺序，或将习惯移入可折叠、独立排序的收纳区。
- **收纳区保护**：可选密码或系统已录入的生物识别验证，并可设置重新验证的时间间隔。
- **备份与迁移**：支持本地 JSON 导入导出、WebDAV 备份、自动云备份。
- **可选数据库加密**：保护设备上静态存储的数据库，提供独立恢复密码及恢复导出工具。
- **Android 桌面小部件**：提供五种布局，可在桌面查看习惯和打卡（实验性）。

> 收纳区身份验证用于控制受保护页面的访问，与数据库加密是两项独立功能。明文 JSON 导出包含可直接阅读的习惯数据。具体保护范围和恢复方式见[收纳区保护](docs/home-storage-auth.md)与[数据库加密](docs/local-data-encryption.md)文档。

## 快速安装

从 [最新版 Releases](https://github.com/ke4989/DailyTick/releases/latest) 下载对应安装包，一般使用 `app-arm64-v8a-release.apk` 即可。

## 从源码构建

当前仓库包含 Android 应用。以下命令需要在已将 Flutter 和 Git 加入 `PATH` 的终端中运行。

### 环境要求

- 包含 **Dart 3.14 或更高版本、且低于 4.0** 的 Flutter SDK，与 [pubspec.yaml](pubspec.yaml) 中的约束一致。
- Android Studio 或 Android 命令行工具，以及所选 Flutter SDK 要求的 Android SDK 和 NDK。
- 兼容的 JDK。项目的 Java/Kotlin 编译目标为 17，仓库中的 Gradle Wrapper 需要 JDK 17 或更高版本。
- Git，以及首次下载依赖所需的网络连接。
- 如需运行应用，准备一台已开启 USB 调试的 Android 设备或 Android 模拟器。

可按 Flutter 官方的 [Android 环境配置指南](https://docs.flutter.dev/platform-integration/android/setup)准备构建环境。检查工具链，并按需接受 Android SDK 许可：

```sh
flutter doctor
flutter doctor --android-licenses
```

仓库已包含 Gradle Wrapper，并固定了 Android 构建插件版本，请使用与其兼容的工具链。[Android 构建配置](android/app/build.gradle.kts)中的 SDK 级别和 NDK 版本由 Flutter 提供。

### 获取源码与依赖

```sh
git clone https://github.com/ke4989/DailyTick.git
cd DailyTick
flutter pub get
```

如果使用源码 ZIP，解压后进入包含 `pubspec.yaml` 的目录，再运行 `flutter pub get`。构建当前版本时请保留仓库中的 `pubspec.lock`。

### 在设备或模拟器上运行

```sh
flutter devices
flutter run -d <device-id>
```

将 `<device-id>` 替换为 `flutter devices` 列出的设备标识。

### 构建 APK

生成调试版 APK：

```sh
flutter build apk --debug
```

生成同时包含 ARMv7、ARM64 和 x86_64 的通用发布版 APK：

```sh
flutter build apk --release --target-platform android-arm,android-arm64,android-x64
```

按架构分别生成体积更小的发布版 APK：

```sh
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64,android-x64
```

构建产物位于 `build/app/outputs/flutter-apk/`：

| 文件名 | 构建类型 / 架构 |
| --- | --- |
| `app-debug.apk` | 调试版 |
| `app-release.apk` | 通用发布版 |
| `app-armeabi-v7a-release.apk` | ARMv7 发布版 |
| `app-arm64-v8a-release.apk` | ARM64 发布版 |
| `app-x86_64-release.apk` | x86_64 发布版 |

应用包名为 `top.ke4989.dailytick`。版本名和基础构建号来自 `pubspec.yaml`；按架构分包时，Flutter 会为各架构的 versionCode 添加相应偏移。

### 签名与覆盖升级

当前发布版配置使用构建机器上的 **Android 调试签名密钥**。不同机器通常拥有不同的调试密钥，因此自行构建的 APK 不一定能覆盖安装其他机器生成的版本。覆盖升级需要相同包名、兼容的签名证书和符合升级要求的 versionCode。使用分架构 APK 时，升级前后应保持相同架构。

对外分发时，请配置自行管理的签名密钥，并为后续升级妥善保留。不要将私钥或密码提交到版本库。变更安装方式前请先备份数据；卸载应用或清除数据不属于覆盖升级流程。

## 更多文档

- [首页收纳区与身份验证](docs/home-storage-auth.md)
- [小记汇总](docs/note-summary.md)
- [详情卡片排序](docs/detail-card-order.md)
- [本地数据库加密与恢复](docs/local-data-encryption.md)
- [Android 桌面小部件](docs/android-appwidgets.md)
- [Android 桌面图标](docs/android-launcher-icons.md)

[`docs/`](docs/) 中保留主要功能说明，涵盖使用方式、备份行为与隐私保护范围。
