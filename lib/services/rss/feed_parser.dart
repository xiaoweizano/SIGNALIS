import 'package:xml/xml.dart';

/// Parsed feed item before it becomes an Article.
class ParsedFeedItem {
  const ParsedFeedItem({
    required this.guid,
    required this.title,
    required this.link,
    required this.summary,
    required this.content,
    required this.author,
    required this.publishedAt,
    this.categories = const <String>[],
  });

  final String guid;
  final String title;
  final String link;
  final String summary;
  final String content;
  final String author;
  final DateTime publishedAt;
  final List<String> categories;
}

class ParsedFeed {
  const ParsedFeed({
    required this.title,
    required this.link,
    required this.items,
  });

  final String title;
  final String link;
  final List<ParsedFeedItem> items;
}

/// RSS 2.0 / RSS 1.0 / Atom parser built on `package:xml`.
class FeedParser {
  const FeedParser();

  ParsedFeed parse(String source) {
    final XmlDocument document;
    try {
      document = XmlDocument.parse(source);
    } on XmlException catch (error) {
      throw FeedParseException('invalid XML: ${error.message}');
    }
    final XmlElement? rss = document.findAllElements('rss').firstOrNull;
    if (rss != null) {
      return _parseRss(rss);
    }
    final XmlElement? feed = document.findAllElements('feed').firstOrNull;
    if (feed != null) {
      return _parseAtom(feed);
    }
    final XmlElement? rdf = document.findAllElements('rdf:RDF').firstOrNull;
    if (rdf != null) {
      return _parseRdf(rdf);
    }
    throw const FeedParseException('no rss/feed/rdf root element');
  }

  ParsedFeed _parseRss(XmlElement rss) {
    final XmlElement? channel = rss.findElements('channel').firstOrNull;
    final List<XmlElement> items =
        (channel ?? rss).findElements('item').toList();
    return ParsedFeed(
      title: _text(channel ?? rss, 'title') ?? '',
      link: _text(channel ?? rss, 'link') ?? '',
      items: items.map(_rssItem).whereType<ParsedFeedItem>().toList(),
    );
  }

  ParsedFeedItem? _rssItem(XmlElement item) {
    final String title = _text(item, 'title') ?? '';
    final String link = _text(item, 'link') ?? '';
    final String guid = _text(item, 'guid') ?? link;
    if (title.isEmpty && link.isEmpty) {
      return null;
    }
    final String content = _elementText(item, 'content:encoded') ??
        _text(item, 'description') ??
        '';
    return ParsedFeedItem(
      guid: guid,
      title: title,
      link: link,
      summary: _stripHtml(_text(item, 'description') ?? content),
      content: content,
      author: _text(item, 'author') ?? _text(item, 'dc:creator') ?? '',
      publishedAt: _parseDate(
            _text(item, 'pubDate') ??
                _text(item, 'dc:date') ??
                _text(item, 'date'),
          ) ??
          DateTime.now(),
      categories: item
          .findAllElements('category')
          .map((XmlElement element) => element.innerText.trim())
          .where((String value) => value.isNotEmpty)
          .toList(),
    );
  }

  ParsedFeed _parseAtom(XmlElement feed) {
    final List<XmlElement> entries = feed.findElements('entry').toList();
    return ParsedFeed(
      title: _text(feed, 'title') ?? '',
      link: _atomLink(feed) ?? '',
      items: entries.map(_atomEntry).whereType<ParsedFeedItem>().toList(),
    );
  }

  ParsedFeedItem? _atomEntry(XmlElement entry) {
    final String title = _text(entry, 'title') ?? '';
    final String link = _atomLink(entry) ?? '';
    if (title.isEmpty && link.isEmpty) {
      return null;
    }
    final String content =
        _elementText(entry, 'content') ?? _elementText(entry, 'summary') ?? '';
    return ParsedFeedItem(
      guid: _text(entry, 'id') ?? link,
      title: title,
      link: link,
      summary: _stripHtml(_elementText(entry, 'summary') ?? content),
      content: content,
      author: _text(entry, 'author') ?? _text(entry, 'name') ?? '',
      publishedAt: _parseDate(
            _text(entry, 'published') ?? _text(entry, 'updated'),
          ) ??
          DateTime.now(),
      categories: entry
          .findAllElements('category')
          .map((XmlElement element) =>
              element.getAttribute('term') ?? element.innerText.trim())
          .where((String value) => value.isNotEmpty)
          .toList(),
    );
  }

  ParsedFeed _parseRdf(XmlElement rdf) {
    final List<XmlElement> items = rdf.findElements('item').toList();
    return ParsedFeed(
      title: _text(rdf, 'title') ?? '',
      link: _text(rdf, 'link') ?? '',
      items: items.map(_rssItem).whereType<ParsedFeedItem>().toList(),
    );
  }

  String? _atomLink(XmlElement parent) {
    for (final XmlElement link in parent.findElements('link')) {
      final String? rel = link.getAttribute('rel');
      if (rel == null || rel == 'alternate') {
        final String? href = link.getAttribute('href');
        if (href != null && href.isNotEmpty) {
          return href;
        }
      }
    }
    return null;
  }

  String? _text(XmlElement parent, String name) =>
      parent.findElements(name).firstOrNull?.innerText.trim();

  String? _elementText(XmlElement parent, String name) {
    final XmlElement? element = parent.findElements(name).firstOrNull;
    if (element == null) {
      return null;
    }
    // CDATA / markup inside content:encoded is preserved as inner text.
    final String text = element.innerText.trim();
    return text.isEmpty ? null : text;
  }

  DateTime? _parseDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    return DateTime.tryParse(raw.trim()) ??
        _parseRfc1123(raw.trim()) ??
        _parseRfc822(raw.trim());
  }

  static const Map<String, int> _months = <String, int>{
    'jan': 1,
    'feb': 2,
    'mar': 3,
    'apr': 4,
    'may': 5,
    'jun': 6,
    'jul': 7,
    'aug': 8,
    'sep': 9,
    'oct': 10,
    'nov': 11,
    'dec': 12,
  };

  DateTime? _parseRfc1123(String raw) {
    // "Wed, 04 Dec 2026 09:10:00 GMT"
    final RegExp pattern = RegExp(
      r'([A-Za-z]{3}),?\s+(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{4}|[A-Z]{2,4})?',
    );
    final RegExpMatch? match = pattern.firstMatch(raw);
    if (match == null) {
      return null;
    }
    final int? month = _months[match.group(3)!.toLowerCase()];
    if (month == null) {
      return null;
    }
    return DateTime.utc(
      int.parse(match.group(4)!),
      month,
      int.parse(match.group(2)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6)!),
      int.tryParse(match.group(7) ?? '') ?? 0,
    );
  }

  DateTime? _parseRfc822(String raw) {
    // "04 Dec 2026 09:10:00 GMT" (no weekday)
    final RegExp pattern = RegExp(
      r'(\d{1,2})\s+([A-Za-z]{3})\s+(\d{4})\s+(\d{2}):(\d{2})(?::(\d{2}))?',
    );
    final RegExpMatch? match = pattern.firstMatch(raw);
    if (match == null) {
      return null;
    }
    final int? month = _months[match.group(2)!.toLowerCase()];
    if (month == null) {
      return null;
    }
    return DateTime.utc(
      int.parse(match.group(3)!),
      month,
      int.parse(match.group(1)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.tryParse(match.group(6) ?? '') ?? 0,
    );
  }

  String _stripHtml(String raw) => raw
      .replaceAll(RegExp(r'<[^>]+>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

class FeedParseException implements Exception {
  const FeedParseException(this.message);

  final String message;

  @override
  String toString() => 'FeedParseException: $message';
}
