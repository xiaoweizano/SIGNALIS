# SIGNALIS 品牌资产 — 还原与生成说明

## 1. 来源与还原方式

提供的 `assets/logo-source/signalis-logo-master.png` 实际是一张 1536×1024 的**品牌展示板**（含字标、四平台图标预览、壁纸、色板、字体示例），不是独立 Logo 文件。

按用户指示，从展示板左上主视觉区还原：

| 项目 | 值 |
|---|---|
| 展示板 | `assets/logo-source/signalis-logo-master.png`（1536×1024，未修改） |
| 展示板 SHA-256 | `e575b96450c872859bbba17909c932021e7cac1cdb1429a9a7b8fd833115d64e` |
| 还原裁剪框 | `(left=30, top=8, right=356, bottom=266)` |
| 还原结果 | `assets/brand/source/signalis-logo-master.png`（326×258） |
| 还原结果 SHA-256 | 见 `manifest.json` |
| 原始备份 | `assets/brand/source/signalis-brand-board.png`（展示板未改动副本） |
| 原图副本 | `assets/brand/logo/signalis-logo-original.png` |

裁剪框依据像素亮度剖面确定：左侧 x=30、上侧 y=8 位于光晕衰减至背景之后；右侧 x=356 未触及 x=368 的竖分隔线；下侧 y=266 未触及 y=272 的分区标题线。因此裁剪包含完整的 S 形轨道、中心光点、上下轨道、主光晕与镜头光斑，无裁切。

**未做任何重绘、简化、矢量化、重新着色、抠图或替换。** 所有图标均由同一 326×258 主图按比例缩放生成。

### 分辨率限制

展示板中最大完整 Logo 实例仅约 326×258 px。因此 512、1024 px 图标由该主图经 Lanczos 放大，边缘会偏软；16–48 px 下细轨道线会明显退化。这是"不简化、不重绘"约束下的必然结果。如需大尺寸高锐度版本，请提供独立的原始高分辨率 Logo（最好带透明背景），替换 `assets/brand/source/signalis-logo-master.png` 后重新运行生成脚本即可，无需修改脚本。

### 背景处理

- 桌面图标使用 `#050A14` 方形画布，Logo 按 contain 比例放置，四周留白 ≥12%（相对显示宽度），外层 16 px 做羽化过渡，避免出现硬矩形接缝。
- 还原裁剪本身保留了展示板原有的深色星空/星云背景纹理。为遵守"不抠图、不改色"的要求，**未做背景移除**；因此图标内可见原背景的轻微纹理与色调。这是来源限制，不是重新着色的结果。
- Android 自适应图标前景为透明画布（裁剪外区域透明），背景层为纯色 `#050A14`。前景中的主图仍保留其原始背景纹理。
- 未创建单色、简化或替代 Logo 变体（Android 13 主题图标将回退为非主题图标）。

## 2. 生成产物

```text
assets/brand/
  source/
    signalis-brand-board.png              # 展示板未修改副本
    signalis-logo-master.png              # 还原主图 326×258（精确裁剪）
  logo/
    signalis-logo-original.png            # 主图副本
  icons/
    windows/signalis.ico                  # 16/24/32/48/64/128/256 多分辨率
    macos/signalis.icns                   # 16→1024 ICNS
    macos/signalis.iconset/               # Xcode 可用 iconset（10 个尺寸）
    linux/signalis-icon-{16..1024}.png    # 9 个尺寸
    linux/signalis-{256,512,1024}.png     # 常见别名
    android/
      res/mipmap-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/
        ic_launcher.png                   # 48–192 px 圆角方形（旧版）
        ic_launcher_round.png             # 48–192 px 圆形（旧版）
        ic_launcher_foreground.png        # 108–432 px 自适应前景
      res/mipmap-anydpi-v26/
        ic_launcher.xml
        ic_launcher_round.xml
      res/values/ic_launcher_background.xml
      signalis-play-store-512.png         # 512×512 不透明商店图标
  previews/
    brand-assets-preview.png              # 总览
    android-mask-preview.png              # 圆形/方圆/圆角方形遮罩检查
    small-sizes-inspection.png            # 16–128 px 实际大小 + 放大检查
  integration/
    macos/AppIcon.appiconset/             # Flutter/Xcode 直接替换包（app_icon_*.png + Contents.json）
    linux/signalis.desktop                # Linux 桌面项模板（Exec 为占位）
  manifest.json                           # 全部文件、尺寸、SHA-256、平台映射
```

## 3. 重新生成与验证

```bash
# 从展示板还原主图（如需重新裁剪）
uv run --with pillow python tools/extract_signalis_logo.py

# 生成全部平台资产与预览、重写 manifest.json
uv run --with pillow python tools/build_brand_assets.py

# 校验（240 项）
uv run --with pillow python tools/validate_brand_assets.py

# 接入真实 Flutter 工程（默认 dry-run）
python tools/apply_signalis_brand.py --project <APP_PATH>
python tools/apply_signalis_brand.py --project <APP_PATH> --apply
python tools/apply_signalis_brand.py --project <APP_PATH> --apply --build
```

校验内容：主图与展示板裁剪逐像素一致；manifest 哈希一致；ICO 各帧与 PNG 导出逐像素一致；ICNS 各块与 iconset 文件字节一致；Android 自适应前景角点透明且全部内容位于 66dp 安全圆内；旧版图标角点透明；XML 合法且引用正确；商店图标为 512×512 RGB；桌面图标边框为纯 `#050A14`。

## 4. 平台接入（已在本仓库落位）

接入包与工具：

- `assets/brand/integration/macos/AppIcon.appiconset/` — Flutter Xcode 模板命名的 `app_icon_*.png` + `Contents.json`。
- `assets/brand/integration/linux/signalis.desktop` — 桌面项模板（按实际二进制名调整 `Exec`/`StartupWMClass`）。
- `assets/brand/icons/android/res/` — 完整 Android 资源树。
- `tools/apply_signalis_brand.py` — 默认 dry-run；`--apply` 前自动备份；只写图标资源，不修改 pubspec、Manifest、gradle、Xcode 工程、CMake 或应用标识；`--build` 调用 Flutter 分析与构建。
- `tools/bootstrap_signalis_app.py` — 在临时目录运行 `flutter create`，只把生成的平台 runner 复制进本仓库，再自动恢复品牌图标；不覆盖 pubspec/lib/test/文档/品牌资产。

本仓库已实际执行 `apply_signalis_brand.py --project . --apply`，37 个图标文件已落到标准路径：

- `windows/runner/resources/app_icon.ico`
- `macos/Runner/Assets.xcassets/AppIcon.appiconset/`
- `android/app/src/main/res/`
- `linux/packaging/`

应用源码骨架（`pubspec.yaml`、`lib/main.dart`、`test/widget_test.dart`、`analysis_options.yaml`）也已创建。工具已在合成 Flutter 工程与假 Flutter 可执行文件上验证编排逻辑：dry-run 零写入、apply 正确复制并备份、bootstrap 正确合并 runner 并恢复品牌图标、非 Flutter 目录被拒绝、缺失 SDK 明确报错。

**Windows Release 已构建成功**：通过 Flutter 官方 CMake 工程（`tools/build_windows_cmake.py`）生成 `build/windows/x64/runner/Release/signalis.exe` 并启动验证（窗口标题 SIGNALIS，exe 图标为品牌 Logo）。该路径中 Dart 只打包 Dart/资源，C++ 由被安全客户端信任的 MSVC 编译，未解密或改名任何受保护源码。标准 `flutter build windows` 仍会因 Dart migration 读取加密 `.cpp` 失败。

**Android 构建阻塞**：Gradle 9.5/AGP/Kotlin 依赖需下载，当前代理上游返回 502/TLS 失败；`GeneratedPluginRegistrant.java` 也受 DLP 影响。macOS/Linux 需对应宿主。详见 `docs/BUILD_ENVIRONMENT.md`。

环境加载：

```bash
source tools/env_signalis.sh
uv run python tools/build_windows_cmake.py  # Windows Release（已验证）
flutter build apk --debug --no-pub           # 代理/DLP 解除后
```

- **Windows**：用 `icons/windows/signalis.ico` 覆盖 `windows/runner/resources/app_icon.ico`，保持默认 `Runner.rc` 的 `IDI_APP_ICON` 引用。
- **macOS**：将 `signalis.iconset/` 中对应尺寸图片替换 `macos/Runner/Assets.xcassets/AppIcon.appiconset/` 下的 `app_icon_*.png`，不改动 `Contents.json` 的键位与 Bundle Identifier。
- **Linux**：按 `signalis-icon-{size}.png` 安装到 hicolor 主题对应尺寸目录（如 `/usr/share/icons/hicolor/256x256/apps/signalis.png`），桌面项使用 `Icon=signalis`。
- **Android**：将 `icons/android/res/` 下的 `mipmap-*`、`values/ic_launcher_background.xml` 合并到 `android/app/src/main/res/`；保留现有 `applicationId`、`namespace` 与启动配置。`ic_launcher.xml` 为自适应图标声明，若工程已有同名资源请先核对再覆盖。
- **Flutter 资产声明**：启动器图标属于平台资源，不需要在 `pubspec.yaml` 声明；仅当应用运行时 UI 需要显示 Logo 时才添加 `assets/brand/...` 声明。
- **应用标识**：未改动，接入时也不应因本任务修改。

## 5. 未提供/未完成项

- 独立原始 LOGO 源图（当前从展示板还原，分辨率受限）。
- Windows Release 已完成（官方 CMake 路径）；标准 `flutter build windows` 仍受 DLP 影响。
- Android 构建：被代理上游/Gradle 依赖下载与 DLP 阻塞，未完成。
- macOS/Linux 构建：当前 Windows 宿主无法执行。
- 单色/主题图标变体：按规范不创建。