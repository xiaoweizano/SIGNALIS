enum BriefingKind { ruleBased, ai }

enum BriefingStatus {
  draft('草稿', 'Draft'),
  published('已发布', 'Published'),
  archived('已归档', 'Archived');

  const BriefingStatus(this.label, this.labelEn);

  final String label;
  final String labelEn;

  String labelFor(String languageCode) =>
      languageCode == 'en' ? labelEn : label;
}

class Briefing {
  const Briefing({
    required this.id,
    required this.date,
    required this.kind,
    required this.title,
    required this.markdown,
    required this.articleIds,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final DateTime date;
  final BriefingKind kind;
  final String title;
  final String markdown;
  final List<String> articleIds;
  final BriefingStatus status;
  final DateTime createdAt;

  Briefing copyWith({String? title, String? markdown, BriefingStatus? status}) {
    return Briefing(
      id: id,
      date: date,
      kind: kind,
      title: title ?? this.title,
      markdown: markdown ?? this.markdown,
      articleIds: articleIds,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }
}
