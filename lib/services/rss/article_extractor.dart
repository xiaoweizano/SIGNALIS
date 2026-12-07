import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

/// Extracts readable article text from a full HTML page.
///
/// Heuristic readability: prefers <article>/<main>, otherwise the densest
/// container of <p> text, so it works without a native dependency.
class ArticleExtractor {
  const ArticleExtractor();

  String extract(String html, {String? pageUrl}) {
    if (html.trim().isEmpty) {
      return '';
    }
    final dom.Document document = html_parser.parse(html);
    for (final String tag in <String>[
      'script',
      'style',
      'noscript',
      'nav',
      'header',
      'footer',
      'aside',
      'form',
      'svg',
      'iframe',
    ]) {
      for (final dom.Element element in document.getElementsByTagName(tag)) {
        element.remove();
      }
    }

    dom.Element? best;
    double bestScore = 0;
    for (final dom.Element element in document.querySelectorAll(
      'article, main, [role="main"], .post-content, .entry-content, #content',
    )) {
      final double score = _score(element);
      if (score > bestScore) {
        best = element;
        bestScore = score;
      }
    }
    if (best == null || bestScore < 200) {
      for (final dom.Element paragraph in document.getElementsByTagName('p')) {
        final dom.Element? parent = paragraph.parent;
        if (parent == null) {
          continue;
        }
        final double score = _score(parent);
        if (score > bestScore) {
          best = parent;
          bestScore = score;
        }
      }
    }
    final dom.Element? root = best ?? document.body;
    if (root == null) {
      return _clean(document.documentElement?.text ?? '');
    }
    return _paragraphs(root);
  }

  double _score(dom.Element element) {
    double score = 0;
    for (final dom.Element paragraph in element.getElementsByTagName('p')) {
      score += paragraph.text.trim().length;
    }
    return score;
  }

  String _paragraphs(dom.Element root) {
    final List<String> blocks = <String>[];
    for (final dom.Element element in root.querySelectorAll(
      'p, h2, h3, blockquote, li, pre',
    )) {
      final String text = element.text.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.length >= 24) {
        blocks.add(text);
      }
    }
    if (blocks.isEmpty) {
      return _clean(root.text);
    }
    return blocks.join('\n\n');
  }

  String _clean(String raw) => raw
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'\s*([。！？.!?])\s*'), r'$1 ')
      .trim();
}
