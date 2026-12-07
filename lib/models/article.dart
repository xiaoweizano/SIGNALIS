enum SignalCategory {
  ai('AI 与模型', 'AI & Models'),
  quantum('量子计算', 'Quantum'),
  robotics('机器人与具身智能', 'Robotics'),
  space('航天', 'Space'),
  biotech('生物科技', 'Biotech'),
  energy('能源', 'Energy'),
  chips('半导体', 'Semiconductors'),
  security('安全', 'Security'),
  climate('气候科技', 'Climate Tech'),
  other('其他', 'Other');

  const SignalCategory(this.label, this.labelEn);

  final String label;
  final String labelEn;

  String labelFor(String languageCode) =>
      languageCode == 'en' ? labelEn : label;
}

class Article {
  const Article({
    required this.id,
    required this.sourceId,
    required this.sourceName,
    required this.title,
    required this.summary,
    required this.content,
    required this.author,
    required this.publishedAt,
    required this.category,
    required this.tags,
    required this.confidence,
    required this.momentum,
    required this.language,
    this.titleFingerprint = '',
    this.url = '',
    this.isDemo = false,
  });

  final String id;
  final String sourceId;
  final String sourceName;
  final String title;
  final String summary;
  final String content;
  final String author;
  final DateTime publishedAt;
  final SignalCategory category;
  final List<String> tags;

  /// 0.0 – 1.0 evidence confidence.
  final double confidence;

  /// -1.0 – 1.0 momentum (negative means cooling).
  final double momentum;

  /// BCP-47-ish language code, e.g. zh / en.
  final String language;

  /// Normalized title tokens used by deduplication.
  final String titleFingerprint;

  /// Canonical article URL.
  final String url;

  /// True for bundled Phase 1 demo data, cleared when real feeds replace it.
  final bool isDemo;

  int get readingMinutes => (content.length / 420).ceil().clamp(1, 30);

  Article copyWith({
    String? summary,
    String? content,
    SignalCategory? category,
    List<String>? tags,
    double? confidence,
    double? momentum,
    String? titleFingerprint,
    String? url,
    bool? isDemo,
  }) {
    return Article(
      id: id,
      sourceId: sourceId,
      sourceName: sourceName,
      title: title,
      summary: summary ?? this.summary,
      content: content ?? this.content,
      author: author,
      publishedAt: publishedAt,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      confidence: confidence ?? this.confidence,
      momentum: momentum ?? this.momentum,
      language: language,
      titleFingerprint: titleFingerprint ?? this.titleFingerprint,
      url: url ?? this.url,
      isDemo: isDemo ?? this.isDemo,
    );
  }
}
