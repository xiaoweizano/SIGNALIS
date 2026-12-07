# SIGNALIS 1.0.0 — 发布说明

## 产品

SIGNALIS — Personal Technology Intelligence Center（个人技术情报中心）。
SEE WHAT COMES NEXT. · DISCOVER · ANALYZE · ANTICIPATE

## 平台

| 平台 | 状态 |
|---|---|
| Windows 10/11 x64 | ✅ 本版本发布（ZIP 绿色包） |
| Android | ⛔ 需要 DLP 白名单或公司构建机（Gradle/NDK 已就绪） |
| macOS | ⛔ 需要 macOS 主机 + Xcode |
| Linux | ⛔ 需要 Linux 主机或 WSL |

## 功能

- **情报流**：RSS/Atom 抓取（ETag 增量）、readability 正文提取、规则分类、去重、全文检索、离线快照。
- **翻译**：语言识别、分段、队列、重试、缓存；MyMemory / Google 免费备用 / LibreTranslate / OpenAI 兼容 Provider；双语阅读。
- **GitHub Radar**：GitHub Search API 发现趋势与新项目，按天记录 Star 并计算增长率，支持 Token 与关注。
- **每日简报**：规则日报与 AI 日报、Markdown 编辑、发布/归档、导出 Markdown/文本/HTML/JSON。
- **AI Engine**：AI 摘要（本地抽取式回退）、事件聚合、7 日领域趋势、基于阅读/收藏的个性化推荐。
- **资料库**：收藏、稍后读、标签（AND 筛选）、专题、阅读记录，本地持久化。
- **品牌**：唯一官方蓝紫 S 形轨道 Logo；深空主题；响应式桌面/移动布局。

## 安装

1. 解压 `signalis-1.0.0-windows-x64.zip`。
2. 运行 `signalis.exe`（无需安装）。
3. 数据保存在 `%APPDATA%\SIGNALIS`（缓存、导出、资料库状态）。

## 已知限制

- 未配置 AI/GitHub/翻译密钥时使用免费或本地回退；免费翻译接口在共享出口 IP 上可能被限流。
- RSS 抓取需要能访问目标站点（当前开发环境走 HTTP 代理）。
- 仅深色主题；无单色/主题 Logo 变体（品牌规范禁止）。
- Windows 构建使用官方 CMake 工程（`tools/build_windows_cmake.py`），因为标准 `flutter build windows` 会被本机文档防护阻塞。