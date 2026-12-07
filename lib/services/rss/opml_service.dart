import '../../core/stable_hash.dart';
import '../../models/feed_source.dart';

/// Minimal OPML 2.0 reader/writer for RSS/Atom subscriptions.
class OpmlService {
  const OpmlService();

  /// Parses `<outline>` elements into feed sources. Unknown attributes are
  /// ignored; entries without an xmlUrl are skipped.
  List<FeedSource> parse(String xml) {
    final List<FeedSource> sources = <FeedSource>[];
    final RegExp outline = RegExp(
      r'<outline\b[^>]*>',
      caseSensitive: false,
    );
    String? groupCategory;
    for (final RegExpMatch match in outline.allMatches(xml)) {
      final String tag = match.group(0)!;
      final String? url = _attr(tag, 'xmlUrl') ?? _attr(tag, 'xmlurl');
      if (url == null || url.isEmpty) {
        groupCategory = _attr(tag, 'title') ?? _attr(tag, 'text');
        continue;
      }
      final String title =
          _attr(tag, 'title') ?? _attr(tag, 'text') ?? _hostOf(url);
      final String type = (_attr(tag, 'type') ?? 'rss').toLowerCase();
      final String category = _attr(tag, 'category') ?? groupCategory ?? '未分类';
      final String id = 'src-${stableHash(url).toRadixString(16)}';
      sources.add(
        FeedSource(
          id: id,
          name: title,
          url: url,
          kind: type.contains('atom') ? SourceKind.atom : SourceKind.rss,
          category: category,
          enabled: true,
          health: SourceHealth.online,
          lastFetchedAt: null,
          articlesToday: 0,
        ),
      );
    }
    return sources;
  }

  /// Serialises sources to OPML 2.0. Categories become nested outlines.
  String export(Iterable<FeedSource> sources) {
    final Map<String, List<FeedSource>> byCategory =
        <String, List<FeedSource>>{};
    for (final FeedSource source in sources) {
      byCategory.putIfAbsent(source.category, () => <FeedSource>[]).add(source);
    }
    final StringBuffer buffer = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln('<opml version="2.0">')
      ..writeln('  <head>')
      ..writeln('    <title>SIGNALIS 订阅源</title>')
      ..writeln('  </head>')
      ..writeln('  <body>');
    for (final MapEntry<String, List<FeedSource>> entry in byCategory.entries) {
      buffer.writeln('    <outline text="${_escape(entry.key)}">');
      for (final FeedSource source in entry.value) {
        buffer
          ..writeln(
              '      <outline type="${source.kind == SourceKind.atom ? 'atom' : 'rss'}"'
              ' text="${_escape(source.name)}"'
              ' title="${_escape(source.name)}"'
              ' xmlUrl="${_escape(source.url)}"/>');
      }
      buffer.writeln('    </outline>');
    }
    buffer
      ..writeln('  </body>')
      ..writeln('</opml>');
    return buffer.toString();
  }

  String? _attr(String tag, String name) {
    final RegExpMatch? match = RegExp(
      '$name\\s*=\\s*"([^"]*)"',
      caseSensitive: false,
    ).firstMatch(tag);
    final RegExpMatch? single = match ??
        RegExp(
          "$name\\s*=\\s*'([^']*)'",
          caseSensitive: false,
        ).firstMatch(tag);
    final String? raw = match?.group(1) ?? single?.group(1);
    return raw
        ?.replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"');
  }

  String _hostOf(String url) {
    final Uri? uri = Uri.tryParse(url);
    return uri?.host.isNotEmpty == true ? uri!.host : url;
  }

  String _escape(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');
}
