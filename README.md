# SIGNALIS

Personal Technology Intelligence Center — a local-first Flutter application that turns a noisy
technology landscape into curated, evidence-aware intelligence.

**SEE WHAT COMES NEXT.** · DISCOVER · ANALYZE · ANTICIPATE

---

# SIGNALIS（中文）

个人技术情报中心 — 本地优先的 Flutter 应用，从嘈杂的技术信息流中提取值得注意的信号。

**SEE WHAT COMES NEXT.** · 发现 · 分析 · 预判

---

## Features / 功能

**EN**

- **Today** — orbital radar overview, live metrics, watchlist pulse, source health.
- **Discover** — full-text searchable signal feed with category/source/confidence filters,
  favourites and read-later.
- **RSS intelligence engine** — conditional GET (ETag/Last-Modified), RSS 2.0 / Atom / RDF
  parsing, readability extraction, rule-based classification, URL/title deduplication,
  in-memory inverted full-text index, offline snapshots.
- **Translation engine** — language detection, segmentation, serial queue, retries, persistent
  cache; providers: MyMemory, Google free fallback, DeepL, Google Cloud Translation,
  LibreTranslate, OpenAI-compatible.
- **GitHub Radar** — real trending/new-repo discovery via GitHub Search API, followed repos,
  daily star snapshots with 7-day growth.
- **Daily Briefing** — rule-based and AI generation, Markdown editing, publish/archive, export
  to Markdown / text / HTML / JSON.
- **AI Engine** — article summaries (with evidence links back to the source), event clustering,
  7-day category trends, personalised recommendations, and a daily call cap with automatic
  fallback to the local extractive digest (extractive local fallback when no API key).
- **Library** — favourites, read later, tags (AND filtering), topics, reading history with
  real time-tracking and per-article completion.
- **Full backup / restore** — one JSON file covering articles, sources, briefings, follows,
  AI summaries, library state, settings and sync-failure history (secrets excluded).
- **Sync failures** — per-source failure history in Settings with individual retry and clear.
- **System tray (Windows)** — tray icon and menu (open / briefing / sync / data dir / quit)
  backed by a native method channel.
- **Interface language** — 中文 / English switch in Settings, persisted; brand terms unchanged.
- **Responsive shell** — desktop rail / mobile bar, keyboard shortcuts (Ctrl+1–6, Ctrl+K, Ctrl+R),
  semantic labels.

**中文**

- **今日** — 轨道雷达总览、实时指标、关注脉冲、订阅源健康。
- **发现** — 支持全文检索与分类/来源/置信度筛选的信号流，收藏与稍后读。
- **RSS 情报引擎** — 条件 GET（ETag/Last-Modified）、RSS 2.0/Atom/RDF 解析、readability 正文提取、
  规则分类、URL/标题去重、内存倒排全文检索、离线快照。
- **翻译引擎** — 语言识别、分段、串行队列、重试、持久化缓存；支持 MyMemory、Google 免费备用、
  DeepL、Google Cloud Translation、LibreTranslate、OpenAI 兼容接口。
- **GitHub Radar** — 通过 GitHub Search API 发现趋势与新项目，关注仓库，按天记录 Star 并计算 7 日增长。
- **每日简报** — 规则与 AI 两种生成方式、Markdown 编辑、发布/归档、导出 Markdown/文本/HTML/JSON。
- **AI 引擎** — 文章摘要（附可回溯证据）、事件聚合、7 日领域趋势、个性化推荐，
  含每日调用上限与超限自动降级为本地抽取式摘要（无密钥时同样本地回退）。
- **资料库** — 收藏、稍后读、标签（AND 筛选）、专题、阅读记录（含真实阅读时长与完成度）。
- **全库备份 / 恢复** — 单个 JSON 覆盖文章、订阅源、简报、关注、AI 摘要、资料库、设置与失败历史
  （密钥不含在内）。
- **同步失败** — 设置页按源记录失败历史，可单独重试或清空。
- **系统托盘（Windows）** — 托盘图标与菜单（打开 / 简报 / 同步 / 数据目录 / 退出），原生通道驱动。
- **界面语言** — 设置页中文 / English 切换并持久化；品牌术语保持不变。
- **响应式 Shell** — 桌面侧栏/移动底栏，键盘快捷键（Ctrl+1–6、Ctrl+K、Ctrl+R），语义标签。

---

## Platform status / 平台状态

| Platform | Status |
|---|---|
| Windows 10/11 x64 | ✅ Built, launched and packaged (ZIP + MSIX); system tray supported |
| Android | ⏳ Toolchain ready; blocked by corporate document guard (DLP) on `javac` |
| macOS | ⏳ Requires a macOS host + Xcode |
| Linux | ⏳ Requires a Linux host or WSL |

| 平台 | 状态 |
|---|---|
| Windows 10/11 x64 | ✅ 已构建、启动验证并打包（ZIP + MSIX）；支持系统托盘 |
| Android | ⏳ 工具链就绪；被公司文档防护（DLP）阻塞在 `javac` |
| macOS | ⏳ 需要 macOS 主机 + Xcode |
| Linux | ⏳ 需要 Linux 主机或 WSL |

---

## Getting started / 快速开始

**EN**

1. Install Flutter 3.50.x stable and a platform toolchain.
2. `flutter pub get`
3. `flutter analyze` · `flutter test`
4. Run: `flutter run -d windows` (or your target device).
5. Package: see `tools/package_windows.py` / `tools/package_msix.py`.

**中文**

1. 安装 Flutter 3.50.x stable 与对应平台工具链。
2. `flutter pub get`
3. `flutter analyze` · `flutter test`
4. 运行：`flutter run -d windows`（或目标设备）。
5. 打包：见 `tools/package_windows.py` / `tools/package_msix.py`。

Dependencies / 依赖：`xml`、`html`、`crypto`、`ffi` — all pure Dart, no native plugins /
均为纯 Dart 包，无原生插件。

---

## Brand / 品牌

The only official mark is the user-approved blue-violet S-shaped orbital logo. It is never
redrawn, recolored, cropped or overlaid; supporting orbital/radar graphics stay separate from
the logo. Palette and typography serve the interface only.

唯一官方标识为用户指定的蓝紫色 S 形轨道 Logo，不重绘、不改色、不裁剪、不叠加；轨道/雷达图形
仅作为界面支撑，不与 Logo 融合。色板与排版只用于界面层。

- Master / 主图：`assets/brand/source/signalis-logo-master.png`
- Palette / 色板：Void `#050A14` · Deep Space `#0A1222` · Signal Blue `#087EFF` · Ice Cyan
  `#36D5FF` · Electric Violet `#7957FF` · Silver `#DCE8F5` · Steel `#8295AA` · Amber `#FFB45C`

Details / 详见：`assets/brand/README.md`、`docs/BRAND_GUIDELINES.md`、`docs/LOGO_USAGE.md`。

---

## Repository layout / 仓库结构

```
lib/
  main.dart            # entry / 入口
  app.dart             # MaterialApp + store / 应用与状态容器
  core/                # clock, paths, formatters, navigation / 时钟、路径、格式化、导航
  theme/               # tokens, typography, ThemeData / 令牌、排版、主题
  models/              # Article, FeedSource, Repo, Briefing, Topic...
  data/                # repositories, JSON stores, seed data / 仓储、本地存储、演示数据
  services/            # rss, translate, github, ai, briefing, library, net, security
  state/               # AppStore (ChangeNotifier) + SignalisScope
  shell/               # responsive navigation shell / 响应式导航外壳
  widgets/             # shared UI components / 共享组件
  features/            # today, discover, article, github_radar, briefing, library, settings, about
test/                  # unit + widget + golden tests / 单元、组件与黄金测试
tools/                 # build, package, brand and CI scripts / 构建、打包与 CI 脚本
docs/                  # product plan, dependencies, build notes / 计划、依赖与构建记录
```

---

## Documentation / 文档

- Product plan / 产品计划：`docs/PRODUCT_PLAN.md`
- Dependency decisions / 依赖决策：`docs/DEPENDENCIES.md`
- Build environment / 构建环境：`docs/BUILD_ENVIRONMENT.md`
- Release notes / 发布说明：`docs/RELEASE_NOTES.md`
- Brand kit / 品牌套件：`assets/brand/README.md`、`docs/BRAND_GUIDELINES.md`

---

## Known limitations / 已知限制

**EN**

- Live translation via free endpoints can be rate-limited on shared egress IPs (429); configure
  an OpenAI-compatible or LibreTranslate provider for reliable service.
- RSS fetching requires network access to the target sites.
- Article data lives in local JSON snapshots; there is no backend or sync.
- All secrets and user paths are redacted before being written to exports or error text.
- Dark theme only; no monochrome logo variants (brand rules).
- The tray is Windows-only; briefing Markdown and RSS rule keywords remain Chinese for now.

**中文**

- 免费翻译接口在共享出口 IP 上可能被限流（429）；稳定服务请配置 OpenAI 兼容或 LibreTranslate。
- RSS 抓取需要能访问目标站点。
- 文章数据保存在本地 JSON 快照，无后端与同步。
- 导出与错误文本会统一脱敏 API Key 与用户目录路径。
- 仅深色主题；无单色 Logo 变体（品牌规范限制）。
- 托盘仅 Windows 提供；简报 Markdown 与 RSS 分类关键词目前仍为中文。