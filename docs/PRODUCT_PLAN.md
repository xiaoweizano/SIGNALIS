# SIGNALIS 产品实现计划（Phase 0–8）

> 执行状态（2026-12-05）：**Phase 0–8 全部完成**。RSS/Atom 抓取（ETag 增量）、readability 正文提取、规则分类、去重、内存倒排全文检索、离线快照均已实现并有单元测试；真实 RSS 抓取已通过代理冒烟验证。依赖已加入纯 Dart 的 `xml`/`html`/`crypto`（无原生插件，不影响 Windows CMake 构建）。Phase 3 翻译引擎（语言识别、分段、队列、重试、缓存、4 种 Provider、双语阅读 UI、设置页配置）已完成并有 12 项单元测试。Phase 4 GitHub Radar（真实 API、Star 快照、Token）、Phase 5 Daily Briefing（规则/AI 生成、编辑、归档、四种导出）、Phase 6 AI Engine（摘要、事件聚合、趋势、推荐）、Phase 7 Library（标签、专题、阅读记录、持久化）、Phase 8 发布（虚拟化列表、并发安全写盘、Windows ZIP 包与发布说明）均已完成。Windows Release 已打包为 `build/dist/signalis-1.0.0-windows-x64.zip` 并验证可独立启动；Android/macOS/Linux 受宿主与 DLP 限制，需在对应环境复验。依赖决策见 `docs/DEPENDENCIES.md`。

## Context

品牌资产集成已完成：仓库内有完整的 Flutter 四端 runner、品牌图标、manifest 与校验（240 项），Windows Release 已通过官方 CMake 路径构建并启动验证。当前 `lib/main.dart` 只是品牌启动页（Logo、名称、标语、三原则），**没有产品功能**。

用户已给出明确的产品阶段方向：Phase 0 初始化 → Phase 1 UI/品牌系统 → Phase 2 RSS 情报引擎 → Phase 3 翻译引擎 → Phase 4 GitHub Radar → Phase 5 Daily Briefing → Phase 6 AI Engine → Phase 7 Library → Phase 8 测试与发布。

本计划把该方向落成可执行阶段，并处理当前环境的真实约束：

- Flutter 3.50.1 / Dart 3.14.0，**零第三方 pub 依赖**；pub.dev 与镜像当前不可达（代理 502/TLS），`flutter pub get --offline` 可用。
- 文档防护（Cobra DocGuard / E-SafeNet）使 Dart 读取 `.cpp/.java` 得到密文；MSVC 被信任。标准 `flutter build windows` 因 migration 读取 `.cpp` 失败，官方 CMake 路径（`tools/build_windows_cmake.py`）已验证可用。
- Android 构建被 Gradle 发行版下载 + DLP（`GeneratedPluginRegistrant.java`）阻塞；macOS/Linux 无法在当前 Windows 宿主构建。
- 仓库**未初始化 Git**，无 CI。
- 品牌铁律：唯一官方 Logo 不得重绘/改色/裁剪/叠加；色板与轨道/雷达母题仅用于界面与支撑图形；不得把图形画在 Logo 上。

## 目标与非目标

**目标**
- 按 9 个阶段交付可运行的 SIGNALIS 产品：本地优先（local-first），RSS 情报、翻译、GitHub Radar、日报、AI、资料库闭环。
- 复用现有品牌 token 与资产；四端（Windows/macOS/Linux/Android）工程结构与适配代码齐备。
- 每个阶段独立可交付、可验证；Windows 在当前环境可真实构建与运行。

**非目标（本计划不做）**
- 不做云端后端、账号体系、多设备同步（先本地优先，接口预留）。
- 不做 iOS/Web 目标。
- 不改应用标识（`com.signalis.signalis` 等）、签名配置与 Logo 资产。

## 架构与目录（lib/）

```
lib/
  main.dart                     # 入口保持不变（build_windows_cmake.py 硬编码 FLUTTER_TARGET=lib/main.dart）
  app.dart                      # SignalisApp：MaterialApp、主题、路由、Shell
  core/                         # config、result、logging、utils、常量
  theme/
    tokens.dart                 # 公开品牌 token（Void/Deep Space/Signal Blue/Ice Cyan/Violet/Silver/Steel/Amber）
    typography.dart             # 编辑型/技术型层级（无字体包时用平台 sans 回退）
    theme.dart                  # ThemeData 工厂（dark-only, M3）
  shell/app_shell.dart          # 桌面 NavigationRail + 移动 NavigationBar + IndexedStack
  widgets/                      # BrandScaffold、Panel、SectionHeader、SignalCard、Badge、
                                # RadarOrbit(CustomPainter)、Sparkline、EmptyState、LoadingState
  state/
    app_store.dart              # ChangeNotifier：选中页、全局搜索、扫描状态
    library_store.dart          # 收藏/稍后读/标签/专题/阅读记录
    settings_store.dart         # 订阅源、Provider 配置、偏好
    scope.dart                  # InheritedNotifier 访问（零依赖 provider 替代）
  models/                       # 不可变模型：FeedSource、Article、Translation、Repo、RepoSnapshot、
                                # Briefing、LibraryItem、Tag、Topic、ReadingRecord、AiResult
  data/
    db/                         # schema、迁移、DAO（或 JSON 存储实现）
    repositories/               # 抽象接口 + InMemory/Mock/Local 实现
    mock/                       # 种子数据（Phase 1/2 可直接演示）
  services/
    http/                       # HttpClient 封装（代理、超时、重试、ETag/Last-Modified、限速）
    rss/                        # feed 解析、正文提取、分类、去重、全文索引
    translate/                  # 语言识别、Provider 抽象、队列、缓存
    github/                     # 搜索/趋势/快照/关注
    briefing/                   # 规则日报、AI 日报、编辑、归档、导出
    ai/                         # Provider 抽象、摘要、聚合、趋势、推荐
    security/                   # 密钥安全存储
  features/
    today/ discover/ article/ github_radar/ briefing/ library/ settings/ about/
test/
  models/ data/ services/ features/ widgets/   # 与 lib 镜像
```

**零依赖模式（当前环境可执行）**
- 导航：Navigator 1.0 + Shell（`NavigationRail`/`NavigationBar` + `IndexedStack`），详情页 `Navigator.push`。
- 状态：`ChangeNotifier` + `InheritedNotifier`（`SignalisScope.of(context)`），局部 `ValueNotifier`。
- 图表/雷达：`CustomPainter`（轨道环、雷达弧、信号节点、数据轨迹、克制辉光），不使用 `fl_chart`。
- 网络：`dart:io HttpClient`（支持代理、超时、重试、ETag），JSON 用 `dart:convert`。
- 解析：Phase 0 决定使用 `xml`/`html` 包；若不可用，实现 RSS/Atom 最小解析器与启发式正文提取。
- 存储：Phase 0 决定 SQLite（`drift`/`sqlite3`）或 JSON/NDJSON 本地存储；接口保持一致可替换。
- 每个 `import 'package:flutter/material.dart'` 的文件保留 `// ignore_for_file: deprecated_member_use`（Flutter 3.50 已弃用该 SDK 导入，替代包 `material_ui` 当前不可拉取）。

## 数据模型（本地优先）

| 实体 | 关键字段 |
|---|---|
| `FeedSource` | id, name, url, kind(rss/atom), category, enabled, etag, lastModified, lastFetchedAt, status, error, createdAt |
| `Article` | id, sourceId, guid, url, canonicalUrl, title, author, publishedAt, fetchedAt, contentHtml, contentText, summary, language, category, tags[], contentHash, read, starred, archived, savedForLater |
| `ArticleIndex` | docId, token postings（全文检索；SQLite 用 FTS5，回退用内存倒排 + JSON 持久化） |
| `Translation` | articleId/segmentId, sourceLang, targetLang, provider, originalText, translatedText, status, cachedAt |
| `TranslationCache` | hash, sourceLang, targetLang, provider, text, translatedText, hitCount, createdAt |
| `Repo` | id, fullName, owner, description, url, language, topics[], stars, forks, watchers, firstSeenAt, lastSyncedAt, followed |
| `RepoSnapshot` | repoId, date, stars, forks, watchers（历史增长趋势） |
| `Briefing` | id, date, kind(rule/ai), title, bodyMarkdown, articleIds[], status(draft/published/archived), createdAt, updatedAt |
| `LibraryItem` | articleId, state(favorite/readLater), savedAt |
| `Tag` / `Topic` | id, name, color, articleIds[] / 专题聚合 |
| `ReadingRecord` | articleId, openedAt, readSeconds, completion |
| `AiResult` | kind(summary/cluster/trend/recommend), inputHash, provider, model, payload, createdAt |
| `Setting` | key, value（普通偏好） |
| `SecureKey` | provider, keyRef（仅存引用，密钥进安全存储） |

## 依赖策略与 Phase 0 决策

当前 pub 网络不可达且 DLP 限制插件构建。Phase 0 先建立接口与回退实现，**v1 不引入原生插件**；网络/白名单恢复后再替换实现。

| 能力 | 首选（pub 可用时） | SDK-only 回退（v1 默认） | 说明 |
|---|---|---|---|
| 数据库 | `drift` + `sqlite3_flutter_libs` / `sqflite_common_ffi` | JSON/NDJSON 本地仓储（原子写、版本化迁移） | 接口一致，可替换；回退无 SQL/FTS |
| 全文检索 | SQLite FTS5 | 内存倒排索引 + JSON 持久化 | 数据量小可用；后续迁移 |
| 安全存储 | `flutter_secure_storage` | Windows DPAPI（`dart:ffi` 调 crypt32，无插件）；其他平台标记未配置 | API key 不明文落盘 |
| HTTP | `http` / `dio` | `dart:io HttpClient`（代理、超时、重试、ETag） | 不依赖包 |
| RSS/Atom | `xml` | 最小 RSS/Atom 解析器（XML 词法 + 实体解码） | 覆盖主流 feed |
| 正文提取 | `html` + readability 算法 | 启发式：`<article>/<main>` + 文本密度 + 去标签 | 质量低于成熟库，Phase 2 明确基线 |
| 状态/导航 | `provider` / `go_router` | `ChangeNotifier` + `InheritedNotifier` + Navigator 1.0 | 零依赖 |
| 图表 | `fl_chart` | `CustomPainter`（雷达/轨道/Sparkline） | 更贴合品牌 |
| 系统能力 | `url_launcher` / `file_picker` / `share_plus` | 桌面用 `dart:io`/`Process`；移动端 Phase 8 前标记未配置 | 避免插件 |
| 字体 | Exo 2 / Inter font assets | 平台 sans 回退 + 字距/字重层级 | 有字体文件后再打包 |

**Phase 0 决策门禁**：若 Phase 0 结束时仍无法获取 pub，按“SDK-only 回退”实现全部功能；若解禁，保留接口，逐步替换为 SQLite/secure storage 等实现。任何新增插件都必须先验证 Windows CMake 构建与 Android DLP 影响。

## 页面级 UI 计划（Phase 1 起）

- **Shell**：桌面左侧 `NavigationRail`（Today/Discover/GitHub Radar/Briefing/Library/Settings）、移动底部 `NavigationBar`；顶部命令条含全局搜索、扫描/刷新状态与细进度条；详情页通过 Navigator 推入。
- **Today**：轨道雷达 hero（CustomPainter 弧线/节点，不接触 Logo）、今日信号、动量变化、关注脉冲、订阅源健康、扫描进度、快速搜索。
- **Discover**：信号/文章流；筛选（分类、来源、时间、置信度、语言）；搜索；卡片含来源、时间、标签、置信度/动量；空/加载/错误态。
- **GitHub Radar**：Trending、新项目、已关注仓库、Star 增长 Sparkline；语言/主题筛选。
- **Article/阅读页**：标题、来源、时间、摘要、正文；翻译开关（原文/双语）；收藏/稍后读/标签；相关信号；打开原文。
- **Briefing**：生成（规则/AI）、编辑（Markdown）、归档、导出；条目排序与增删。
- **Library**：收藏/稍后读/标签/专题/阅读记录；筛选与批量操作。
- **Settings/About**：订阅源、翻译/AI Provider 与密钥状态、刷新策略、存储/离线、关于（Logo、标语、原则、版本、许可），Logo 不叠加任何装饰。
- **响应式**：≥900 桌面双栏/侧栏；<900 单栏 + 底部导航；键盘焦点与语义标签。
- **加载/空/错误态**：统一组件；雷达/轨道作为支撑图形，绝不与 Logo 融合。

### Phase 0 — 项目初始化
**目标**：可长期演进的工程骨架 + 数据库 + 安全存储 + 基础 CI。
**任务**
1. 建立 `lib/` 目录结构（见上），把 `main.dart` 拆为 `main.dart` + `app.dart`；提取 `theme/tokens.dart`、`theme/theme.dart`、`widgets/BrandScaffold`（复用现有渐变背景、SafeArea、maxWidth 720、品牌字距层级）。
2. 依赖门禁：评估并落地以下任一路径 —— (a) IT 放行 pub.dev / 配置内网 pub 镜像；(b) 手工 vendor 纯 Dart 包（xml、html 等）；(c) 全部 SDK-only。决策记录写入 `docs/DEPENDENCIES.md`。
3. 数据库：定义 schema 与迁移；实现 `ArticleRepository/SourceRepository/...` 抽象 + `InMemory`（演示）与 `Local`（持久化）两种实现。
4. 安全存储：`SecureKeyStore` 接口；优先 `flutter_secure_storage`；不可用时桌面走 Windows DPAPI 平台通道、Android 走 Keystore 平台通道，未支持平台标记为未配置。
5. Git + CI：`git init`、`.gitignore` 复核、提交规范；`tools/ci_check.sh`（`dart format --set-exit-if-changed`、`flutter analyze`、`flutter test`、品牌资产校验）；GitHub Actions / GitLab CI 模板（远程仓库与凭据待定）。
6. 更新 `test/widget_test.dart`：保留品牌断言，新增 Shell 冒烟测试。
**交付物**：可导航空壳、抽象仓储 + InMemory 数据、CI 脚本、依赖决策文档。
**验收**：`flutter analyze`/`flutter test`/`dart format` 通过；`uv run python tools/build_windows_cmake.py` 产出可运行 exe；存储接口有单元测试。
**门禁/风险**：pub 不可达时 Phase 0 必须先落地 SDK-only 回退；新增插件会改写原生注册表并与 DLP/CMake 路径冲突，**v1 严禁引入插件**。

### Phase 1 — UI 与品牌系统
**目标**：品牌一致的响应式导航与首批页面（Today、Discover、GitHub Radar 占位可交互）。
**任务**
1. Shell：桌面 `NavigationRail`、移动 `NavigationBar`、顶部命令条（全局搜索 + 扫描状态 + 细进度条，呼应展示图启动构图）。
2. Today/Command Center：轨道雷达 hero（CustomPainter）、今日信号、动量变化、关注脉冲、订阅源健康、扫描进度。
3. Discover：信号/文章列表 + 分类/来源/时间/置信度筛选 + 搜索 + 空/加载/错误态。
4. GitHub Radar：Trending、新项目、已关注、增长趋势（占位数据）。
5. 响应式：≥900 宽桌面双栏，窄屏单栏；键盘导航；语义标签。
6. 品牌约束：Logo 仅使用原图资产（≤ 主图 326×258 建议显示尺寸），不叠加任何图形；Amber 仅用于罕见优先级。
**交付物**：可交互 Shell + 4 个页面（演示数据）、共享组件库、响应式与无障碍基线。
**验收**：四端布局截图/黄金测试；`flutter test` 覆盖导航与筛选；Windows 实机运行通过。
**依赖**：Phase 0。

### Phase 2 — RSS 情报引擎
**任务**：订阅源管理（增删改、OPML 导入导出、启停、健康状态）；抓取（HttpClient + ETag/Last-Modified + 限速 + 重试）；RSS/Atom 解析；正文提取（readability 启发式）；分类（规则 + 可插拔 AI）；去重（URL 规范化 + 内容哈希 + 标题相似度）；全文检索（FTS5 或倒排索引）；离线缓存与增量更新。
**交付物**：可在 Discover 看到真实抓取结果、详情页可读正文、搜索可用。
**验收**：抓取/解析/提取/去重/检索各有单测；断网时可用缓存；订阅源健康与错误可观测。
**依赖**：Phase 0 存储与 Phase 1 页面；网络可达性（代理/白名单）影响真实抓取，必要时先以本地 fixture 验证。

### Phase 3 — 翻译引擎
**任务**：语言识别（启发式 + Provider）；Provider 抽象（Google/DeepL/OpenAI 兼容/LibreTranslate 可配）；自动翻译策略（按源语言阈值、按需）；双语阅读 UI（原文/译文对照、段落对齐）；缓存（hash + 语言对 + provider）；队列（并发、失败重试、取消、进度）；密钥走安全存储。
**交付物**：文章详情可双语阅读、翻译任务可见、缓存命中可统计。
**验收**：Provider 契约单测、缓存命中测试、队列并发与取消测试、无密钥时优雅降级。
**依赖**：Phase 2 文章模型与安全存储；外网可达性。

### Phase 4 — GitHub Radar
**任务**：Trending（GitHub 搜索 API 近似趋势 + 可选第三方源）、新项目发现、仓库关注/取消、Star/Forks 快照与历史增长趋势（Sparkline）、限流与令牌管理、语言/主题筛选。
**交付物**：GitHub Radar 页面真实数据、关注列表、趋势曲线。
**验收**：API 契约单测、快照与趋势计算测试、令牌缺失/限流降级。
**依赖**：Phase 2/3 的网络与存储基础。

### Phase 5 — Daily Briefing
**任务**：规则日报（按分类/来源/时间窗/关键词聚合）、AI 日报（摘要 + 排序 + 观点）、编辑（Markdown 编辑器、条目增删排序）、归档（按日期）、导出（Markdown/HTML/JSON，PDF 可选）。
**交付物**：Today/简报页可生成、编辑、归档、导出。
**验收**：规则与 AI 两条路径单测、导出格式校验、编辑后状态可持久化。
**依赖**：Phase 2 文章库、Phase 6 AI（AI 路径）。

### Phase 6 — AI Engine
**任务**：Provider 抽象（Anthropic/OpenAI 兼容/本地模型可选）、提示模板与版本、摘要、事件聚合（相似文章聚类成事件）、技术趋势分析（时间序列 + 主题）、个性化推荐（基于阅读记录与关注）、成本与频率控制、结果缓存与可追溯证据链（引用来源）。
**交付物**：AI 摘要/事件/趋势/推荐在对应页面可用，输出可回溯到原文。
**验收**：Provider 契约与缓存测试、提示输出 schema 校验、无密钥降级、成本上限生效。
**依赖**：Phase 2/5 数据基础；外网与密钥。

### Phase 7 — Library
**任务**：收藏、稍后阅读、标签（多标签、筛选）、专题（主题聚合、跟踪）、阅读记录（打开/时长/完成度）、批量操作、导入导出。
**交付物**：Library 页面与全局收藏动作一致；阅读记录可用于推荐。
**验收**：CRUD 与筛选单测、与文章详情状态同步、持久化回归。
**依赖**：Phase 2/6。

### Phase 8 — 测试与发布
**任务**：四端适配（窗口尺寸、托盘/菜单、深浅色仅 dark、平台快捷键）；性能（列表虚拟化、缓存、启动耗时）；离线（断网可用、队列恢复）；数据安全（密钥存储、导出脱敏、日志不含密钥）；安装包（Windows MSIX/Inno、macOS DMG、Linux AppImage/deb、Android APK/AAB）与发布验收清单。
**交付物**：安装包、发布说明、验收报告。
**验收**：单测/组件测试/集成测试全绿；性能与离线基线达标；四端构建或明确标注环境阻塞。
**依赖**：Phase 0–7；Android/macOS/Linux 受当前宿主与 DLP 限制，需在对应环境复验。

## 验证策略

- 每次提交：`dart format --set-exit-if-changed lib test` → `flutter analyze` → `flutter test`。
- 品牌资产：`uv run --offline --with pillow python tools/validate_brand_assets.py`（240 项）。
- Windows 构建：`source tools/env_signalis.sh && uv run python tools/build_windows_cmake.py`（官方 CMake 路径，已验证）。
- 页面/组件：widget 测试 + `matchesGoldenFile` 黄金测试（无额外包）。
- Android/macOS/Linux：当前宿主不可构建，标注为待对应环境复验；不把未构建标记为通过。

## 风险与待决

1. **依赖访问**：pub 不可达是最大风险；Phase 0 必须给出 SDK-only 回退并保证接口可替换。
2. **插件与 DLP**：任何带原生插件的包都会改写注册表并可能破坏现有 CMake 构建路径；v1 禁插件。
3. **安全存储**：无包时需平台通道（DPAPI/Keystore），工作量上升；先接口后实现。
4. **正文提取与全文检索质量**：SDK-only 回退质量低于成熟库；Phase 2 需明确降级标准。
5. **UI 语言**：默认中文界面 + 英文品牌术语（SIGNALIS / SEE WHAT COMES NEXT.），内容支持中英双语；如需英文 UI 可切换。
6. **数据来源与密钥**：翻译/AI/GitHub 需用户自备密钥；未配置时功能降级但不崩溃。
7. **CI 宿主**：无 Git 远程与凭据；先本地脚本 + 模板，远程接入待定。
8. **标识**：不改 `com.signalis.signalis` 等标识与签名配置。

## 实施顺序（批准后）

1. Phase 0（结构、token 提取、抽象仓储、InMemory 数据、CI 脚本、依赖决策）。
2. Phase 1（Shell + Today/Discover/GitHub Radar 可交互页面，Windows 验证）。
3. Phase 2（RSS 引擎，真实抓取可用则接真实源，否则 fixture + 缓存）。
4. 之后按 Phase 3 → 8 推进，每阶段结束做一次 Windows 实机构建与回归。

## 计划条目补齐记录（第二轮）

第一轮交付后逐条核对计划验收项，补齐以下此前未真正落地的内容：

| 计划条目 | 补齐内容 | 验证 |
|---|---|---|
| Phase 2 · 订阅源增删改 / OPML | 设置页添加/删除/启停；OPML 导入导出；订阅源独立持久化 | `test/services/opml_test.dart` |
| Phase 2 · 增量更新（ETag/Last-Modified） | `FeedSource` 新增 `etag`/`lastModified`，RSS 引擎优先使用源上的校验符；304 与失败分别清理/保留 | `test/services/conditional_get_test.dart` |
| Phase 2 · 全文检索 | Discover 搜索改走倒排索引，CJK 单字+双字、AND 语义 | `test/state/app_store_test.dart` |
| Phase 3 · Google/DeepL Provider | 新增 DeepL 与 Google Cloud Translation，保留免密钥回退；密钥校验覆盖新 Provider | `test/services/translation_test.dart` |
| Phase 4 · 关注仓库 | 关注按仓库全名持久化；刷新时补拉未出现在 Trending 的关注仓库 | `test/services/github_follow_test.dart` |
| Phase 5 · 编辑/归档/导出 | 简报归档持久化；编辑器支持追加信号 | `test/services/briefing_test.dart` |
| Phase 6 · 成本与频率控制 | 每日调用上限 + 最小调用间隔，超限降级为本地摘要并在设置页显示用量 | `test/services/ai_budget_test.dart` |
| Phase 6 · 可追溯证据链 | AI 摘要附带 `AiEvidence`（标题/来源/URL/时间） | `test/services/ai_budget_test.dart` |
| Phase 6/7 · 结果持久化 | AI 摘要、设置、关注、简报、订阅源、资料库分别落盘 | 各持久化测试 |
| Phase 7 · 导入导出 | 资料库备份 JSON 导入/导出 | `test/services/library_test.dart` |
| Phase 8 · 数据安全 | `Sensitive` 统一脱敏 API Key 与用户目录路径；导出与错误文本走脱敏 | `test/core/sensitive_test.dart` |
| Phase 8 · 安装包 | Windows ZIP + MSIX（`makeappx`，可签名） | 打包脚本执行 |
| Phase 0 · 安全存储 | Windows DPAPI 真实加密（`dart:ffi`），其他平台回退内存并标注 | `test/services/secure_key_store_test.dart` |
| Phase 1/8 · 键盘与无障碍 | Ctrl+1–6 / Ctrl+K / Ctrl+R；导航、进度、卡片语义标签 | `test/widget_test.dart` |

合计测试数：110 项（另有 4 项真实网络测试默认跳过，设 `SIGNALIS_LIVE_TEST=1` 运行）。

## 补充迭代记录（第三轮：B1–B5）

在计划交付后补充的真实缺口：

| 项 | 内容 | 验证 |
|---|---|---|
| B1 国际化 | `AppStrings` + `AppLanguageScope`，设置页中英切换并持久化；模型提供双语标签 | `test/core/strings_test.dart` |
| B2 阅读时长 | `ReadingTracker` 按可见时长累计、后台暂停；历史页显示单篇/今日/累计 | `test/features/reading_tracker_test.dart` |
| B3 系统托盘 | 原生 `tray_controller.cpp`（shell32 + WM_APP 回调）+ `signalis/tray` 通道；Dart 侧降级为 no-op | `test/services/tray_service_test.dart` |
| B4 全库备份 | `BackupService` 汇总 9 个数据文件为单个 JSON，导入前校验格式 | `test/data/backup_service_test.dart` |
| B5 同步失败 | `SyncFailureLog` 按源去重、上限 20 条；支持单源重试与清空，历史落盘 | `test/services/sync_failure_test.dart` |

累计测试：146 项（另有 4 项真实网络测试默认跳过）。
