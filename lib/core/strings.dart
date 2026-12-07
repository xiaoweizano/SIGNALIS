import 'package:flutter/widgets.dart';

import 'language_scope.dart';

/// Interface language. Product copy lives in [AppStrings]; domain labels come
/// from the models (article categories, repo language names, etc.).
enum AppLanguage {
  zh('中文', Locale('zh', 'CN')),
  en('English', Locale('en', 'US'));

  const AppLanguage(this.label, this.locale);

  final String label;
  final Locale locale;

  String get code => name;
}

/// Application-wide string catalogue.
///
/// English falls back to Chinese for any term not yet translated, so the
/// switch never shows blanks. Brand terms (SIGNALIS, SEE WHAT COMES NEXT.,
/// DISCOVER / ANALYZE / ANTICIPATE) are intentionally identical in both.
class AppStrings {
  const AppStrings._(this._language);

  final AppLanguage _language;

  static AppStrings of(AppLanguage language) => AppStrings._(language);

  static AppStrings ofContext(BuildContext context) =>
      AppStrings._(AppLanguageScope.languageOf(context));

  bool get isEnglish => _language == AppLanguage.en;

  String _(String zh, String en) => isEnglish ? en : zh;

  // Navigation
  String get navToday => _('今日', 'Today');
  String get navDiscover => _('发现', 'Discover');
  String get navGithub => _('GitHub Radar', 'GitHub Radar');
  String get navBriefing => _('每日简报', 'Briefing');
  String get navLibrary => _('资料库', 'Library');
  String get navSettings => _('设置', 'Settings');

  // Shell
  String get searchHint => _('搜索信号、来源、标签…', 'Search signals, sources, tags…');
  String get clearSearch => _('清除搜索', 'Clear search');
  String get scanning => _('扫描中', 'Scanning');
  String get scanSignals => _('扫描信号', 'Scan signals');
  String get scanProgressLabel => _('信号扫描进度', 'Signal scan progress');
  String get languageLabel => _('界面语言', 'Language');

  // Today
  String get todayTitle => _('今日情报', 'Today');
  String get todaySubtitle =>
      _('从噪声中提取值得注意的技术信号', 'Extracting signals worth your attention');
  String get viewBriefing => _('查看简报', 'View briefing');
  String get statSignals => _('今日信号', 'Signals');
  String get statSignalsHint => _('来自订阅源', 'from sources');
  String get statMomentum => _('高动量', 'High momentum');
  String get statMomentumHint => _('动量 ≥ +50%', 'Momentum ≥ +50%');
  String get statOnline => _('在线来源', 'Sources online');
  String get statOnlineHint => _('同步健康度', 'Sync health');
  String get statFollowed => _('关注仓库', 'Followed repos');
  String get activeSignals => _('ACTIVE SIGNALS', 'ACTIVE SIGNALS');
  String get lastScan => _('最近扫描', 'Last scan');
  String get neverScanned => _('尚未执行', 'not yet run');
  String get watchlist => _('关注脉冲', 'Watchlist pulse');
  String get watchlistEmpty => _(
        '还没有收藏。打开一个信号并点击书签，关注脉冲会出现在这里。',
        'No bookmarks yet. Open a signal and tap the bookmark icon.',
      );
  String get sourceHealth => _('订阅源健康', 'Source health');
  String get manage => _('管理', 'Manage');
  String get events => _('事件聚合', 'Event clusters');
  String get recommendations => _('为你推荐', 'For you');
  String get trends => _('领域趋势', 'Category trends');
  String get topSignals => _('今日高置信信号', 'Top signals today');
  String get allSignals => _('全部信号', 'All signals');

  // Discover
  String get discoverSubtitle => _('从噪声中提取高价值技术信号，按分类、来源与置信度筛选。',
      'High-value signals, filtered by category, source and confidence.');
  String get all => _('全部', 'All');
  String get allDomains => _('全部领域', 'All categories');
  String get sortByTime => _('按发布时间排序', 'Sorted by publish time');
  String get noMatch => _('没有匹配的信号', 'No matching signals');
  String get noMatchHint =>
      _('调整分类或清除搜索关键词后重试。', 'Adjust the category filter or clear your search.');
  String get clearFilters => _('清除筛选', 'Clear filters');
  String signalsCount(int n) => _('$n 条信号', '$n signals');

  // GitHub Radar
  String get githubSubtitle => _('趋势、新项目与关注仓库的增长信号。',
      'Trending repos, new projects and growth of followed repos.');
  String get githubLive => _('真实 GitHub 数据', 'Live GitHub data');
  String get githubUpdated => _('更新于', 'updated');
  String get refreshRadar => _('刷新 Radar', 'Refresh Radar');
  String get loading => _('加载中', 'Loading');
  String get tokenSettings => _('令牌设置', 'Token settings');
  String get trending => _('Trending', 'Trending');
  String get freshRepos => _('新项目', 'New projects');
  String get following => _('已关注', 'Following');
  String get follow => _('关注', 'Follow');
  String get unfollow => _('已关注', 'Following');
  String get noFollowed => _('还没有关注仓库', 'No followed repositories yet');
  String get noFollowedHint => _('切换 Trending 或新项目，关注几个仓库后在这里查看增长。',
      'Switch to Trending or New projects and follow a few repos.');
  String reposCount(int n) => _('$n 个仓库', '$n repositories');
  String starsPerDay(int n) => _('$n ★/天', '$n ★/day');

  // Article page
  String get back => _('返回', 'Back');
  String get favorite => _('收藏', 'Save');
  String get unfavorite => _('取消收藏', 'Remove bookmark');
  String get readLater => _('稍后读', 'Read later');
  String get removeReadLater => _('移出稍后读', 'Remove from read later');
  String readMinutes(int n) => _('$n 分钟阅读', '$n min read');
  String get confidence => _('置信度', 'confidence');
  String get momentum => _('动量', 'momentum');
  String get noSummary => _('来源未提供摘要。', 'No summary provided.');
  String get aiSummary => _('AI 摘要', 'AI summary');
  String get summarize => _('AI 摘要', 'Summarize');
  String get summarizing => _('摘要生成中…', 'Summarizing…');
  String get bilingual => _('双语阅读', 'Bilingual');
  String get retranslate => _('重新翻译', 'Translate again');
  String get translating => _('翻译中…', 'Translating…');

  String get addTag => _('添加标签后回车', 'Add a tag and press Enter');
  String get addToTopic => _('加入专题', 'Add to topic');
  String get related => _('相关信号', 'Related signals');
  String get noRelated => _('暂无关联信号', 'No related signals');
  String get source => _('来源', 'Source');
  String get articleMissing => _('信号不存在', 'Signal not found');
  String get articleMissingHint =>
      _('它可能已被归档或移除。', 'It may have been archived or removed.');

  // Briefing
  String get briefingTitle => _('每日简报', 'Daily briefing');
  String get briefingSubtitle => _(
        '规则与 AI 两种生成方式、编辑、归档与导出（Markdown / 文本 / HTML / JSON）。',
        'Rule-based and AI briefings with editing, archiving and export '
            '(Markdown / text / HTML / JSON).',
      );
  String get generateRule => _('规则生成', 'Rule-based');
  String get generateAi => _('AI 生成', 'AI generate');
  String get aiGenerating => _('AI 生成中', 'Generating');
  String get noBriefing => _('还没有简报', 'No briefing yet');
  String get generateNow => _('生成规则日报', 'Generate briefing');
  String get edit => _('编辑', 'Edit');
  String get save => _('保存', 'Save');
  String get cancel => _('取消', 'Cancel');
  String get publish => _('发布', 'Publish');
  String get archive => _('归档', 'Archive');
  String get export => _('导出', 'Export');
  String get appendSignal => _('追加信号', 'Add signal');
  String get archiveTitle => _('归档', 'Archive');
  String get archiveSubtitle => _('按日期保存的简报', 'Briefings by date');
  String get draft => _('草稿', 'Draft');
  String get published => _('已发布', 'Published');
  String get archived => _('已归档', 'Archived');
  String get noArchive => _('暂无归档。', 'Nothing archived.');
  String get ruleKind => _('规则生成', 'Rule-based');
  String get aiKind => _('AI 生成', 'AI');

  // Library
  String get libraryTitle => _('资料库', 'Library');
  String get librarySubtitle => _(
        '收藏、稍后阅读、标签、专题与阅读记录；数据保存在本地。',
        'Bookmarks, read later, tags, topics and reading history — stored locally.',
      );
  String get tabFavorites => _('收藏', 'Saved');
  String get tabReadLater => _('稍后读', 'Read later');
  String get tabTags => _('标签', 'Tags');
  String get tabTopics => _('专题', 'Topics');
  String get tabHistory => _('历史', 'History');
  String get exportBackup => _('导出备份', 'Export backup');
  String get fullBackup =>
      _('全库备份（含文章/简报/设置）', 'Full backup (articles, briefings, settings)');
  String get restoreBackup => _('恢复全库备份', 'Restore full backup');
  String get backupDone => _('备份已导出', 'Backup exported');
  String get restoreDone => _('备份已恢复', 'Backup restored');
  String get invalidBackup =>
      _('不是有效的 SIGNALIS 备份', 'Not a valid SIGNALIS backup');
  String get importBackup => _('导入备份', 'Import backup');
  String get fileNotFound => _('文件不存在', 'File not found');
  String get openFile => _('读取', 'Open');
  String get noFavorites => _('还没有收藏', 'No saved signals');
  String get noFavoritesHint => _('在信号卡片或阅读页点击书签，收藏会出现在这里。',
      'Tap the bookmark icon on a card or in the reader.');
  String get noReadLater => _('稍后读为空', 'Read later is empty');
  String get noReadLaterHint =>
      _('把暂时没时间读的信号加入稍后读。', 'Save signals to read when you have time.');
  String get tagHint => _('点击标签筛选（AND）', 'Tap tags to filter (AND)');
  String get noTags =>
      _('还没有标签。打开任意信号，在标签栏添加。', 'No tags yet. Open a signal and add one.');
  String get topicNameHint => _('专题名称', 'Topic name');
  String get createTopic => _('创建专题', 'Create topic');
  String get noTopics => _('还没有专题', 'No topics yet');
  String get readingHistory => _('阅读记录', 'Reading history');
  String get clearHistory => _('清空', 'Clear');
  String get todayReading => _('今日', 'Today');
  String get totalReading => _('累计', 'Total');

  // Settings
  String get settingsTitle => _('设置', 'Settings');
  String get settingsSubtitle => _(
        '订阅源、Provider、存储与应用信息。密钥只通过安全存储接口处理。',
        'Sources, providers, storage and app info. Secrets go through secure storage only.',
      );
  String get sources => _('订阅源', 'Sources');
  String get sourcesLiveHint => _(
        '启用中的 RSS/Atom 源会按顺序抓取；支持 ETag/Last-Modified 增量更新',
        'Enabled feeds are fetched in order with ETag/Last-Modified support.',
      );
  String get sourcesDemoHint => _(
        '内置演示源；点击“扫描信号”抓取真实 RSS',
        'Bundled demo sources; tap Scan to fetch real RSS.',
      );
  String get syncAll => _('同步全部', 'Sync all');
  String get syncing => _('同步中', 'Syncing');
  String get addSource => _('添加来源', 'Add source');
  String get importOpml => _('导入 OPML', 'Import OPML');
  String get exportOpml => _('导出 OPML', 'Export OPML');
  String get deleteSource => _('删除订阅源', 'Delete source');
  String get syncFailures => _('同步失败', 'Sync failures');
  String get syncFailuresHint => _(
        '最近失败的订阅源；可单独重试',
        'Recently failed sources; retry individually',
      );
  String get retry => _('重试', 'Retry');
  String get retrying => _('重试中', 'Retrying');
  String get clearAll => _('清空', 'Clear all');
  String get noSyncFailures => _('没有同步失败记录', 'No sync failures recorded');
  String get translationAi => _('翻译与 AI', 'Translation & AI');
  String get translationHint => _(
      '翻译 Provider、目标语言与密钥', 'Translation provider, target language and keys');
  String get translationEngine => _('翻译引擎', 'Translation engine');
  String get provider => _('Provider', 'Provider');
  String get targetLanguage => _('目标语言', 'Target language');
  String get endpoint => _('Endpoint', 'Endpoint');
  String get apiKey => _('API Key（仅写入安全存储接口）', 'API key (secure storage only)');
  String get aiEngine => _('AI Engine', 'AI Engine');
  String get aiKeyHint =>
      _('AI API Key（OpenAI 兼容，可选）', 'AI API key (OpenAI-compatible, optional)');
  String get githubToken => _('GitHub Token', 'GitHub token');
  String get storageSecurity => _('存储与安全', 'Storage & security');
  String get storageHint =>
      _('本地优先；密钥不写入普通 JSON', 'Local-first; secrets never go into plain JSON');
  String get appearance => _('外观', 'Appearance');
  String get about => _('关于 SIGNALIS', 'About SIGNALIS');
  String get buildInfo => _('构建信息', 'Build info');
  String get darkThemeHint =>
      _('SIGNALIS 深空主题（dark-only）', 'SIGNALIS deep-space theme (dark only)');
  String get saveKey => _('保存', 'Save');
  String get keySaved => _('密钥已保存', 'Key saved');
  String get notConfigured => _('未配置', 'Not configured');

  // About
  String get aboutVersion => _('关于本版本', 'About this build');
  String get aboutBody => _(
        'SIGNALIS 1.0.0+1 · Flutter 3.50.1\n'
            'Logo 使用用户指定的原始蓝紫色 S 形轨道资产，未重绘、改色、裁剪或叠加。'
            '轨道与雷达图形仅作为界面支撑，不与 Logo 融合。',
        'SIGNALIS 1.0.0+1 · Flutter 3.50.1\n'
            'The logo is the exact approved blue-violet S-shaped orbital artwork - '
            'never redrawn, recolored, cropped or overlaid. Orbital and radar graphics '
            'are supporting visuals only and never touch the mark.',
      );
  String get positioning =>
      _('个人技术情报中心', 'Personal Technology Intelligence Center');
  String get copyright => _('© SIGNALIS. 品牌色彩与排版用于界面与支撑表面。',
      '© SIGNALIS. Brand colours and type serve the interface only.');

  // Secondary copy (Today, Briefing, cards)
  String get eventsHint =>
      _('相似信号归并为事件', 'Similar signals grouped into events');
  String get eventsEmpty => _('暂无可以聚合的事件。', 'Nothing to cluster yet.');
  String get recHint => _('基于阅读与收藏偏好', 'Based on reading and saves');
  String get recEmpty => _('读几条信号后，这里会出现个性化推荐。',
      'Read a few signals and recommendations appear here.');
  String get trendHint => _('近 7 天 vs 前 7 天', 'Last 7 days vs previous 7');
  String get trendEmpty => _('暂无趋势数据。', 'No trend data yet.');
  String get sourceHealthHint =>
      _('抓取状态与今日产出', "Fetch status and today's output");
  String get topSignalsHint => _('按证据置信度排序', 'Sorted by evidence confidence');
  String get noSignals => _('暂无信号', 'No signals yet');
  String get noSignalsHint => _(
      '接入订阅源后，今日信号会出现在这里。', 'Signals appear here once sources are connected.');
  String get watchlistHint =>
      _('收藏与稍后读的实时聚合', 'Live view of saves and read later');
  String get radarNote =>
      _('雷达为支撑图形，不包含 Logo', 'Radar is decoration; the logo is untouched');
  String get healthy => _('正常', 'OK');
  String get needsCheck => _('需检查', 'Needs check');
  String matchPercent(int n) => _('匹配 $n%', '$n% match');
  String itemsToday(int n) => _('$n 条', '$n items');
  String get briefingEmptyHint => _(
        '选择“规则生成”从今日高置信信号生成日报，或使用 AI 生成综述。'
            '未配置 AI 密钥时会使用本地抽取式摘要。',
        "Generate a rule-based briefing from today's top signals, or use AI. "
            'Without an AI key a local extractive digest is used.',
      );
  String metaLine(int articles, String created) => _(
        '$articles 条信号 · 创建于 $created',
        '$articles signals · created $created',
      );
  String get markdownEditor => _('Markdown 编辑', 'Markdown editor');
  String get close => _('关闭', 'Close');
  String exportFormat(String format) =>
      _('导出 ${format.toUpperCase()}', 'Export ${format.toUpperCase()}');
  String get searchTitles => _('搜索标题…', 'Search titles…');
  String get addSignalToBriefing => _('追加信号到简报', 'Add signal to briefing');
  String get editSaved => _('已保存编辑。', 'Changes saved.');
  String get publishedMsg => _('已发布。', 'Published.');
  String get archivedMsg => _('已归档。', 'Archived.');
  String exportedTo(String path) => _('已导出：$path', 'Exported: $path');
  String get generatedRuleMsg =>
      _('已生成规则日报。', 'Rule-based briefing generated.');
  String get generatedAiMsg => _('已生成 AI 日报。', 'AI briefing generated.');
  String get generatedMsg => _('已生成日报。', 'Briefing generated.');
  String get aiFailed => _('AI 生成失败', 'AI generation failed');
  String appendedMsg(String title) => _('已追加：$title', 'Added: $title');
  String get noArchiveItem => _('暂无归档。', 'Nothing archived.');
  String get readingHistoryHint => _('最近打开优先', 'Most recent first');
}
