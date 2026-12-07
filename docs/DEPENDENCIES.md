# SIGNALIS 依赖决策（Phase 0）

日期：2026-12-04

## Phase 2 更新（2026-12-05）

网络恢复后已引入三个**纯 Dart** 依赖（无原生插件，不改变原生注册表，不破坏 Windows CMake 构建）：

| 包 | 版本 | 用途 |
|---|---|---|
| `xml` | ^7.2.0 | RSS 2.0 / Atom / RDF 解析 |
| `html` | ^0.15.7 | 正文提取（DOM 解析 + 文本密度启发式） |
| `crypto` | ^3.0.8 | 内容哈希去重 |

以下能力仍保持 SDK-only：

- HTTP：`dart:io HttpClient`（代理、超时、重试、ETag/Last-Modified）
- 存储：`JsonFileStore` + `LocalSnapshotStore`（原子写、损坏隔离、离线快照）
- 全文检索：内存倒排索引（CJK 单字 + 双字，英文词）
- 状态/导航/图表：ChangeNotifier、Navigator 1.0、CustomPainter

## 原 SDK-only 结论（Phase 0）

当前环境（Flutter 3.50.1 / Dart 3.14.0，pub.dev 不可达，DLP 限制原生插件）下，**v1 采用 SDK-only 实现**，所有外部能力通过接口隔离，后续可替换为成熟包：

- 状态：`ChangeNotifier` + `InheritedNotifier`
- 导航：Navigator 1.0 + Shell
- 图表：`CustomPainter`
- 网络：`dart:io HttpClient`
- 存储：`JsonFileStore`（原子写 + 损坏隔离）
- 安全存储：`SecureKeyStore` 接口（当前 InMemory；Phase 3 前接 Windows DPAPI / Android Keystore）
- RSS/正文提取：Phase 2 实现最小解析与启发式提取

## 升级路径（pub 恢复或 IT 白名单后）

| 能力 | 目标实现 | 迁移方式 |
|---|---|---|
| 数据库 | `drift` + `sqlite3_flutter_libs` 或 `sqflite_common_ffi` | 实现相同 Repository 接口 |
| 全文检索 | SQLite FTS5 | 替换 `ArticleIndex` 实现 |
| 安全存储 | `flutter_secure_storage` | 替换 `SecureKeyStore` 实现 |
| HTTP | `http` / `dio` | 替换 HttpClient 封装 |
| RSS/HTML | `xml` + `html` | 替换解析服务 |
| 图表 | 保留 CustomPainter（更贴合品牌） | 不迁移 |
| 系统能力 | `url_launcher` / `file_picker` / `share_plus` | Phase 8 按平台评估 |

## 插件约束

任何原生插件都会改写 `windows/flutter/generated_plugin_registrant.*`、Android `GeneratedPluginRegistrant.java` 等；当前 DLP 使 Dart 读取 C++/Java 受保护文件失败，且 Android Gradle 依赖不可下载。**引入插件前必须验证：**

1. `uv run python tools/build_windows_cmake.py` 仍可构建；
2. Android 构建环境已解除代理/DLP 限制；
3. 品牌图标接入脚本的保护文件哈希校验仍通过。

## 已知降级

- JSON 存储无 SQL/FTS；数据量大时性能下降。
- 最小 RSS 解析器与启发式正文提取质量低于 `xml`/`html` 库；Phase 2 明确基线。
- Windows 安全存储适配器尚未实现；在 Phase 3 启用 API Key 前完成。
- Android 持久化目录尚未接入；当前为临时目录，Phase 8 前完成。