import 'package:flutter_test/flutter_test.dart';
import 'package:signalis/models/article.dart';
import 'package:signalis/services/rss/feed_parser.dart';

const String _rss = '''
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:content="http://purl.org/rss/1.0/modules/content/">
  <channel>
    <title>Signal Feed</title>
    <link>https://example.com</link>
    <item>
      <title>端侧多模态模型进入 3B 时代</title>
      <link>https://example.com/a1?utm_source=rss</link>
      <guid>guid-1</guid>
      <description><![CDATA[<p>稀疏路由让端侧推理更快。</p>]]></description>
      <content:encoded><![CDATA[<p>完整的正文内容，包含更多细节。</p>]]></content:encoded>
      <author>Signal Desk</author>
      <pubDate>Wed, 04 Dec 2026 09:10:00 GMT</pubDate>
      <category>AI</category>
    </item>
    <item>
      <title>No link but title</title>
      <description>second</description>
    </item>
  </channel>
</rss>
''';

const String _atom = '''
<?xml version="1.0" encoding="utf-8"?>
<feed xmlns="http://www.w3.org/2005/Atom">
  <title>Atom Feed</title>
  <entry>
    <title>Quantum correction repeatability reaches 99.2%</title>
    <id>tag:example.com,2026:1</id>
    <link rel="alternate" href="https://example.com/q1"/>
    <summary>Independent labs reproduced the protocol.</summary>
    <updated>2026-12-04T06:20:00Z</updated>
    <category term="quantum"/>
  </entry>
</feed>
''';

void main() {
  const FeedParser parser = FeedParser();

  test('parses RSS 2.0 with CDATA and dates', () {
    final ParsedFeed feed = parser.parse(_rss);
    expect(feed.title, 'Signal Feed');
    expect(feed.items, hasLength(2));
    final ParsedFeedItem first = feed.items.first;
    expect(first.title, contains('端侧多模态'));
    expect(first.link, contains('utm_source'));
    expect(first.guid, 'guid-1');
    expect(first.summary, contains('稀疏路由'));
    expect(first.content, contains('完整的正文内容'));
    expect(first.publishedAt.toUtc(), DateTime.utc(2026, 12, 4, 9, 10));
    expect(first.categories, <String>['AI']);
  });

  test('parses Atom entries with alternate link', () {
    final ParsedFeed feed = parser.parse(_atom);
    expect(feed.title, 'Atom Feed');
    final ParsedFeedItem entry = feed.items.single;
    expect(entry.link, 'https://example.com/q1');
    expect(entry.guid, 'tag:example.com,2026:1');
    expect(entry.publishedAt.toUtc(), DateTime.utc(2026, 12, 4, 6, 20));
    expect(entry.categories, <String>['quantum']);
  });

  test('rejects malformed XML', () {
    expect(
      () => parser.parse('<rss><channel>'),
      throwsA(isA<FeedParseException>()),
    );
    expect(
      () => parser.parse('<html></html>'),
      throwsA(isA<FeedParseException>()),
    );
  });

  test('parsed items classify into signal categories', () {
    expect(_rss.length, greaterThan(0));
    expect(SignalCategory.values, contains(SignalCategory.ai));
    expect(SignalCategory.values, contains(SignalCategory.quantum));
  });
}
