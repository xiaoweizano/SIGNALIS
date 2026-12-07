import '../../core/clock.dart';
import '../../core/sensitive.dart';
import '../../models/article.dart';
import '../../models/briefing.dart';

/// Builds rule-based and AI-assisted briefings, edits and exports.
class BriefingService {
  const BriefingService();

  /// Deterministic daily briefing: groups today's highest-confidence signals by
  /// category, with a short "what to watch" section.
  Briefing buildRuleBriefing({
    required List<Article> articles,
    required DateTime date,
    int maxArticles = 8,
  }) {
    final List<Article> ranked = List<Article>.of(articles)
      ..sort((Article a, Article b) {
        final int byDate = b.publishedAt.compareTo(a.publishedAt);
        return byDate != 0 ? byDate : b.confidence.compareTo(a.confidence);
      });
    final List<Article> selected = ranked.take(maxArticles).toList();
    final Map<SignalCategory, List<Article>> byCategory =
        <SignalCategory, List<Article>>{};
    for (final Article article in selected) {
      byCategory.putIfAbsent(article.category, () => <Article>[]).add(article);
    }

    final StringBuffer markdown = StringBuffer()
      ..writeln('# SIGNALIS 每日简报')
      ..writeln()
      ..writeln(
        '${_date(date)} · 规则生成 · ${selected.length} 条信号 · ${byCategory.length} 个领域',
      )
      ..writeln()
      ..writeln('> ${_summaryLine(byCategory, selected)}')
      ..writeln();

    for (final MapEntry<SignalCategory, List<Article>> entry
        in byCategory.entries) {
      markdown
        ..writeln('## ${entry.key.label}')
        ..writeln();
      for (final Article article in entry.value) {
        markdown
          ..writeln('### ${article.title}')
          ..writeln()
          ..writeln(
            '- 来源：${article.sourceName} · 置信度 ${(article.confidence * 100).round()}% · ${_date(article.publishedAt)}',
          )
          ..writeln()
          ..writeln(
            article.summary.isEmpty ? '（无摘要，打开原文查看）' : article.summary,
          )
          ..writeln();
      }
    }

    markdown
      ..writeln('---')
      ..writeln()
      ..writeln('## 下一步关注')
      ..writeln();
    final List<Article> watch = selected.take(3).toList();
    for (final Article article in watch) {
      markdown.writeln('- **${article.title}** — ${article.sourceName}');
    }

    return Briefing(
      id: 'briefing-${date.millisecondsSinceEpoch}',
      date: date,
      kind: BriefingKind.ruleBased,
      title: '${_date(date)} SIGNALIS 日报',
      markdown: markdown.toString(),
      articleIds: selected.map((Article article) => article.id).toList(),
      status: BriefingStatus.draft,
      createdAt: AppClock.now(),
    );
  }

  /// Wraps AI-produced markdown into a briefing record.
  Briefing buildAiBriefing({
    required String aiMarkdown,
    required List<Article> articles,
    required DateTime date,
  }) {
    return Briefing(
      id: 'briefing-ai-${date.millisecondsSinceEpoch}',
      date: date,
      kind: BriefingKind.ai,
      title: '${_date(date)} SIGNALIS AI 日报',
      markdown: '# SIGNALIS AI 日报\n\n${aiMarkdown.trim()}',
      articleIds: articles.map((Article article) => article.id).toList(),
      status: BriefingStatus.draft,
      createdAt: AppClock.now(),
    );
  }

  /// Renders markdown as plain text for clipboard / .txt export.
  String toPlainText(Briefing briefing) {
    return Sensitive.redact(
      briefing.markdown
          .split('\n')
          .map((String line) {
            if (line.startsWith('### ')) {
              return '· ${line.substring(4)}';
            }
            if (line.startsWith('## ')) {
              return '\n${line.substring(3)}';
            }
            if (line.startsWith('# ')) {
              return line.substring(2).toUpperCase();
            }
            if (line.startsWith('> ')) {
              return line.substring(2);
            }
            if (line == '---') {
              return '\n————\n';
            }
            return line;
          })
          .join('\n')
          .replaceAll(RegExp(r'\n{3,}'), '\n\n')
          .trim(),
    );
  }

  /// Minimal, dependency-free HTML export.
  String toHtml(Briefing briefing) {
    final String markdown = Sensitive.redact(briefing.markdown);
    final StringBuffer html = StringBuffer()
      ..writeln('<!DOCTYPE html>')
      ..writeln('<html lang="zh"><head><meta charset="utf-8">')
      ..writeln('<title>${_escape(briefing.title)}</title>')
      ..writeln('<style>')
      ..writeln('body{background:#050A14;color:#DCE8F5;font-family:system-ui,')
      ..writeln('-apple-system,"Segoe UI",sans-serif;max-width:760px;')
      ..writeln('margin:40px auto;padding:0 24px;line-height:1.75}')
      ..writeln('h1{letter-spacing:.08em}h2{color:#36D5FF;margin-top:2em}')
      ..writeln('h3{margin-bottom:.25em}a{color:#087EFF}')
      ..writeln('blockquote{border-left:2px solid #36D5FF;margin:1em 0;')
      ..writeln('padding-left:1em;color:#8295AA}')
      ..writeln('hr{border:none;border-top:1px solid rgba(220,232,245,.12)}')
      ..writeln('</style></head><body>');
    bool inQuoted = false;
    for (final String raw in markdown.split('\n')) {
      final String line = raw.trimRight();
      if (line.startsWith('### ')) {
        html.writeln('<h3>${_escape(line.substring(4))}</h3>');
      } else if (line.startsWith('## ')) {
        html.writeln('<h2>${_escape(line.substring(3))}</h2>');
      } else if (line.startsWith('# ')) {
        html.writeln('<h1>${_escape(line.substring(2))}</h1>');
      } else if (line == '---') {
        html.writeln('<hr>');
      } else if (line.startsWith('- ')) {
        html.writeln('<p>• ${_escape(line.substring(2))}</p>');
      } else if (line.startsWith('> ')) {
        if (!inQuoted) {
          html.writeln('<blockquote>');
          inQuoted = true;
        }
        html.writeln('<p>${_escape(line.substring(2))}</p>');
      } else if (line.trim().isEmpty) {
        if (inQuoted) {
          html.writeln('</blockquote>');
          inQuoted = false;
        }
      } else {
        if (inQuoted) {
          html.writeln('</blockquote>');
          inQuoted = false;
        }
        html.writeln('<p>${_escape(line)}</p>');
      }
    }
    if (inQuoted) {
      html.writeln('</blockquote>');
    }
    html..writeln('</body></html>');
    return html.toString();
  }

  /// Append an article section to an existing draft (editor "add signal").
  String appendArticle(String markdown, Article article) {
    final StringBuffer buffer = StringBuffer(markdown.trimRight())
      ..writeln()
      ..writeln('### ${article.title}')
      ..writeln()
      ..writeln(
        '- 来源：${article.sourceName} · ${_date(article.publishedAt)}',
      )
      ..writeln()
      ..writeln(article.summary);
    return buffer.toString();
  }

  String _summaryLine(
    Map<SignalCategory, List<Article>> byCategory,
    List<Article> selected,
  ) {
    if (selected.isEmpty) {
      return '今日暂无高置信信号。';
    }
    final String top = (byCategory.entries.toList()
          ..sort((MapEntry<SignalCategory, List<Article>> a,
                  MapEntry<SignalCategory, List<Article>> b) =>
              b.value.length.compareTo(a.value.length)))
        .first
        .key
        .label;
    final Article headline = selected.first;
    return '今日重点在$top。头条信号：${headline.title}';
  }

  String _date(DateTime time) =>
      '${time.year}-${time.month.toString().padLeft(2, '0')}-${time.day.toString().padLeft(2, '0')}';

  String _escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
