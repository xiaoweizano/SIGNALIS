# 构建环境与验证状态

日期：2026-12-04

## 已安装（全部位于 F 盘）

| 组件 | 版本 | 路径 |
|---|---|---|
| Flutter SDK | 3.50.1 stable（Dart 3.14.0） | `F:\dev\flutter` |
| Temurin JDK | 17.0.21.1+2 | `F:\dev\jdk-17` |
| Android SDK | platform-tools 37.0.3、platforms;android-36、build-tools;36.0.0 | `F:\dev\android-sdk` |
| Android 许可证 | 已接受 | `F:\dev\android-sdk\licenses` |
| Gradle 用户目录 | 代理配置 + 构建缓存 | `F:\dev\gradle-home` |
| Pub 缓存 | — | `F:\dev\pub-cache` |

已存在且无需重装：

- Visual Studio Build Tools 2022 17.14.44，Windows SDK 10.0.26100.0（`C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools`）。
- Git 2.55、Chrome。

环境脚本：

- Git Bash：`source tools/env_signalis.sh`
- cmd：`call tools\env_signalis.cmd`

代理：`http://192.168.1.2:7890`（HTTP/HTTPS 均设置；Gradle 代理在 `F:\dev\gradle-home\gradle.properties`）。

## 已验证

| 检查 | 结果 |
|---|---|
| `flutter doctor -v` | **No issues found**（Flutter / Windows / Android toolchain / Visual Studio / Chrome / 设备 / 网络） |
| 平台 runner 生成 | 已生成 `android/`、`windows/`、`macos/`、`linux/` 完整 runner |
| 品牌图标接入 | 37 个文件已落到标准路径；ICO/ICNS/Android/Linux 与品牌源逐字节一致 |
| `flutter pub get --offline` | 成功；当前为零第三方 pub 依赖（已移除 `flutter_lints`） |
| `dart format --set-exit-if-changed lib test` | 通过（0 changed） |
| `flutter analyze` | **No issues found** |
| `flutter test` | **All tests passed**（品牌界面 smoke test） |
| 品牌资产校验 | **240 项 PASS**，重复生成哈希稳定 |
| Phase 0/1 静态检查 | `dart format` 0 changed；`flutter analyze` No issues |
| Phase 0/1 测试 | AppStore/JSON 存储/安全存储/导航/黄金测试全部通过 |
| Phase 1 黄金截图 | `test/goldens/today_desktop.png`、`today_mobile.png`、`discover_desktop.png`、`github_radar_desktop.png` |
| 完整 CI | `bash tools/ci_check.sh` 通过（格式化 + analyze + 79 项测试 + 品牌校验） |
| Windows Release 构建（官方 CMake 路径） | **成功**；`signalis.exe` 启动、响应正常，窗口标题 SIGNALIS，exe 图标为品牌 Logo |
| Windows 发布包 | `build/dist/signalis-1.0.0-windows-x64.zip`（12.6 MB）与 `signalis-1.0.0.0-windows-x64.msix`（13.0 MB） |
| 安全存储 | Windows DPAPI 经 dart:ffi 实测往返通过，磁盘无明文 |
| 完整测试 | 146 项通过（含 DPAPI、OPML、条件 GET、AI 预算、脱敏、键盘、阅读时长、托盘通道、全库备份、同步失败重试） |
| 增量抓取 | ETag/Last-Modified 持久化到源并在下次同步时生效，304 不重复合并 |
| 设置持久化 | `signalis-settings.json`（Provider、目标语言、端点），防抖写入、重启恢复 |
| 真实翻译验证 | MyMemory/Google 免费接口在共享出口 IP 被限流（429）；引擎降级并正确显示错误 |
| 真实数据验证 | RSS：HN / GitHub Blog / IEEE Spectrum 共 60 篇（`test/fixtures/live-snapshot.json`）；GitHub API：Trending 8 个仓库 |
| 存盘可靠性 | 并发写测试通过；修复了并发写入导致的 JSON 截断与残留 `.tmp` 文件 |

## 构建结果

### Windows：已构建成功（官方 CMake 路径）

标准命令仍会被文档防护拦截：

```
flutter build windows --release --no-pub
→ FileSystemException: Failed to decode data using encoding 'utf-8',
  path = 'F:\sign\windows\runner\flutter_window.cpp'
```

原因是 Flutter 的 Dart migration 会读取 `.cpp`；DLP 给 Dart 的是密文。**实际编译由 MSVC 完成，MSVC 被安全客户端信任。**

因此改用 Flutter 生成的官方 CMake 工程直接构建：

```bash
source tools/env_signalis.sh
uv run python tools/build_windows_cmake.py
```

该脚本只做以下事情：

1. 写入 `windows/flutter/ephemeral/generated_config.cmake`（与 Flutter 工具生成内容一致）；
2. 用 Visual Studio 17 2022 生成器配置 `windows/` 官方 CMake 工程；
3. CMake 构建 Release：Flutter 的 custom command 只运行 `flutter assemble`（Dart 资源打包），C++ 由 MSVC 编译；
4. `cmake --install` 生成完整运行 bundle。

Windows runner 增加了托盘控制器（`windows/runner/tray_controller.{h,cpp}`），因此 runner 编译时启用了 `/utf-8`（菜单为中文）；这是新增源码文件，不涉及读取受保护的既有文件。

**没有解密、复制、改名或让 Dart 读取任何受保护的 C++ 文件，也没有修改安全客户端设置。** 这是 Flutter 官方 CMake 工程的直接构建路径，不依赖 `flutter build windows` 的 migration 步骤。

构建产物：

- `build/windows/x64/runner/Release/signalis.exe`
- `build/windows/x64/runner/Release/flutter_windows.dll`
- `build/windows/x64/runner/Release/data/app.so`
- `build/windows/x64/runner/Release/data/icudtl.dat`
- `build/windows/x64/runner/Release/data/flutter_assets/`（含品牌 Logo 资源）

启动验证：进程正常运行、响应中，窗口标题为 **SIGNALIS**；从 exe 提取的图标为 SIGNALIS 蓝紫 S 形轨道 Logo。

如需恢复标准 `flutter build windows` 命令，仍需 IT 将 Flutter/Dart 与 `F:\sign` 加入 DLP 白名单。

### Android：Gradle/NDK 已就绪，但被 DLP 阻塞

代理恢复后，Android 构建已实际执行并取得以下进展：

- Gradle 9.5.0 下载完成；
- Android NDK 28.2 下载并安装完成；
- AGP/Kotlin/AndroidX 依赖解析完成，进入 `assembleDebug`；
- 25 分钟后在 Java 编译阶段失败。

失败点：

```
Execution failed for task ':app:compileDebugJavaWithJavac'
> Could not resolve all files for configuration ':app:androidJdkImage'.
> Execution failed for JdkImageTransform:
  F:\dev\android-sdk\platforms\android-36\core-for-system-modules.jar
> Error while executing process F:\dev\jdk-17\bin\javac.exe
  ... module-info.java
→ module-info.java 内容为密文（GBK 解码错误、乱码）
```

根因仍是 Cobra DocGuard / E-SafeNet 对 `.java` 文件的加密：`javac` 读取 Gradle 生成的 `module-info.java` / `GeneratedPluginRegistrant.java` 时得到密文。**这不是网络、Gradle 版本或 Flutter 代码问题。**

未做任何绕过 DLP 的操作。Android 构建要完成，只能：

1. IT/安全管理员将 Flutter/Dart、JDK/javac、Gradle 与 `F:\sign` 加入文档防护白名单或排除目录；或
2. 在不受终端 DLP 管控的公司批准构建机/CI 上执行 `flutter build apk`。

当前没有 APK，不能标记为已构建。

### macOS

无法在 Windows 宿机构建；需要 macOS + Xcode。图标与 `AppIcon.appiconset` 已就绪。

### Linux

无法在 Windows 宿机构建；需要 Linux 主机或 WSL（当前未安装）。图标、`.desktop` 与 hicolor 资源已就绪。

## 说明

- Android applicationId 为 `com.signalis.signalis`（`--org com.signalis --project-name signalis`），如需更改请先说明。
- 未修改任何应用标识、签名配置或产品逻辑。
- 本文件只记录实际执行结果；未完成的构建不标记为通过。