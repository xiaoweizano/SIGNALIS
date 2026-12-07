# SIGNALIS 品牌资产集成 — 执行计划与状态

依据 `claude/CLAUDE_BRAND_INTEGRATION.md` 的五阶段工作流制定。日期：2026-12-04。

## 状态总览

| 阶段 | 内容 | 状态 |
|---|---|---|
| 1 | 检查仓库结构、Flutter 配置、现有资产、标识、构建脚本 | ✅ 完成（检查时仓库内无 Flutter 文件） |
| 2 | 来源确认；展示板还原为 326×258 精确裁剪主图 | ✅ 完成（用户指示从展示板还原） |
| 3 | 生成主图副本、Windows/macOS/Linux/Android 图标、预览、manifest | ✅ 完成（240 项校验通过） |
| 4 | 在本仓库初始化 Flutter 工程骨架、平台图标落位、接入与 bootstrap 工具 | ✅ 完成 |
| 5 | 安装 Flutter/JDK/Android SDK 到 F 盘并生成平台 runner | ✅ 完成（`flutter doctor` 无问题） |
| 6 | `flutter analyze` / 测试 | ✅ 通过（No issues / All tests passed） |
| 7 | Windows 构建 | ✅ 成功（官方 CMake 路径；标准 `flutter build windows` 仍受 DLP 影响） |
| 8 | Android 构建 | ⛔ 代理上游/Gradle 依赖下载阻塞；生成的 `.java` 亦受 DLP 影响 |
| 9 | macOS / Linux 构建 | ⛔ 当前 Windows 宿主无法构建（需 macOS / Linux） |

## 阶段 1 — 仓库检查

- 检查时 `F:\sign` 仅含品牌文档、展示板与工具脚本；无 `pubspec.yaml`、`lib/`、平台目录。
- 用户确认本仓库就是唯一实现目录后，已在仓库内初始化工程骨架。
- 原始展示板未修改；所有生成物集中在 `assets/brand/`，应用源码在 `lib/`、`test/`。

## 阶段 2 — 来源还原

- 展示板：1536×1024，SHA-256 `e575b964...15d64e`。
- 还原裁剪：`(30, 8, 356, 266)` → 326×258，完整包含轨道、光点、光晕与镜头光斑。
- 未重绘/简化/改色/抠图；主图副本与哈希见 `manifest.json`。

## 阶段 3 — 资产生成与验证

- Windows：`.ico` 16–256 px（32-bit BMP 负载）。
- macOS：`.icns` 16–1024 px + 标准 `.iconset` + Flutter 命名的 `AppIcon.appiconset`。
- Linux：PNG 16–1024 px 及别名 + `.desktop` 模板。
- Android：旧版圆角/圆形图标、108dp 自适应前景、`mipmap-anydpi-v26` XML、背景色资源、512 px 商店图标。
- 预览：总览、Android 三形态遮罩、16–128 px 小尺寸检查。
- 校验：240 项通过（像素一致性、哈希、ICO 帧、ICNS 块、安全区、XML、边框、AppIcon 接入包等），重复生成哈希不变。

## 阶段 4 — 工程骨架与平台图标落位（本仓库）

新增应用源码：

- `pubspec.yaml` — 应用名 `signalis`、SDK 约束、品牌资产声明。
- `lib/main.dart` — 品牌启动界面：Logo、SIGNALIS、标语、DISCOVER · ANALYZE · ANTICIPATE。
- `test/widget_test.dart` — 品牌界面 smoke test。
- `analysis_options.yaml`、`.gitignore`。

平台图标已落到标准路径（由 `tools/apply_signalis_brand.py --project . --apply` 实测写入，37 个文件）：

- `windows/runner/resources/app_icon.ico`
- `macos/Runner/Assets.xcassets/AppIcon.appiconset/`（7 个 `app_icon_*.png` + `Contents.json`）
- `android/app/src/main/res/mipmap-*/` + `mipmap-anydpi-v26/` + `values/ic_launcher_background.xml`
- `linux/packaging/icons/hicolor/{16..1024}/apps/signalis.png` + `signalis.desktop`

工具：

- `tools/bootstrap_signalis_app.py` — 在临时目录执行 `flutter create`，只把生成的平台 runner 复制进本仓库，再调用品牌接入工具；不覆盖 pubspec/lib/test/文档/资产。
- `tools/apply_signalis_brand.py` — 默认 dry-run；`--apply` 前自动备份；只写图标资源，校验 pubspec/Manifest/gradle/Xcode 工程/CMake 哈希不变；`--build` 调用 Flutter 分析与构建。
- 已用合成 Flutter 工程与假 Flutter 可执行文件验证：dry-run 零写入、apply 正确复制并备份、bootstrap 正确合并 runner 并恢复品牌图标、非 Flutter 目录被拒绝、缺失 SDK 明确报错。**该验证只证明编排逻辑，不代表真实 Flutter 构建结果。**

## 剩余步骤

环境已安装并通过 `flutter doctor`；platform runner 已生成。剩余是外部环境阻塞：

1. **Windows**：已通过 Flutter 官方 CMake 工程构建成功：
   ```bash
   source tools/env_signalis.sh
   uv run python tools/build_windows_cmake.py
   ```
   产物：`build/windows/x64/runner/Release/signalis.exe`，已启动验证（窗口标题 SIGNALIS，exe 图标为品牌 Logo）。标准 `flutter build windows` 仍会因 Dart migration 读取受加密 `.cpp` 失败；如需恢复标准命令，请 IT 将 Flutter/Dart 与 `F:\sign` 加入 DLP 白名单。
2. **Android**：代理恢复并允许 `services.gradle.org`、`dl.google.com/dl/android/maven2`、`repo.maven.apache.org`、`plugins.gradle.org` 后执行：
   ```bash
   flutter build apk --debug --no-pub
   ```
   `GeneratedPluginRegistrant.java` 也受 DLP 影响；Android 构建同样需要把 Flutter/Gradle/JDK 与项目目录加入白名单。
3. **macOS/Linux**：在对应宿主（或 WSL）构建；图标与打包资源已就绪。
4. 构建完成后人工验收：对比 `assets/brand/previews/brand-assets-preview.png` 与实际图标；检查 Windows 任务栏/开始菜单、Android 三种启动器遮罩、Linux 桌面项；确认应用标识与 pubspec 未被修改。

完整环境与失败日志见 `docs/BUILD_ENVIRONMENT.md`。

## 验收标准

- [x] 所有平台使用同一主图，无重绘、改色、简化、裁切或替换。
- [x] 图标按比例缩放，留白 ≥12%，Android 内容位于 66dp 安全区。
- [x] 资产生成可复现，240 项校验通过，manifest 哈希一致。
- [x] 应用源码骨架与平台图标目标路径已在本仓库创建。
- [x] 接入/bootstrap 工具已通过合成工程与假 Flutter 编排测试。
- [x] Flutter/JDK/Android SDK 已安装到 F 盘，`flutter doctor` 无问题。
- [x] 平台 runner 已生成，品牌图标已覆盖默认图标。
- [x] `flutter analyze` 无问题，`flutter test` 全部通过。
- [x] Windows Release 已通过官方 CMake 路径构建并启动验证。
- [ ] 标准 `flutter build windows`（被 DLP migration 读取阻塞；CMake 路径已产出等价产物）。
- [ ] `flutter build apk`（被代理/Gradle 下载与 DLP 阻塞）。
- [ ] macOS/Linux 构建（需要对应宿主）。

## 已知限制

- 主图仅 326×258，512/1024 为放大，16–24 px 细轨道线退化；按规范未做简化补偿。
- 未做背景移除：图标保留展示板原始深色星空纹理；如提供独立透明原图可无损重生成。
- 无单色/主题图标变体（规范禁止重绘单色标识）。
- Windows Release 已通过官方 CMake 构建（未解密/未改名任何受保护源码）；标准 `flutter build windows` 仍受 DLP 限制。
- Android 构建受代理上游与 DLP（`GeneratedPluginRegistrant.java`）影响；未做任何绕过安全策略的操作，详见 `docs/BUILD_ENVIRONMENT.md`。