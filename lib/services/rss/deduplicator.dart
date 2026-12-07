import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Detects near-duplicate articles by canonical URL, content hash and title
/// fingerprint (token-set Jaccard over CJK bigrams / latin words).
class Deduplicator {
  const Deduplicator();

  String canonicalUrl(String raw) {
    final Uri? uri = Uri.tryParse(raw.trim());
    if (uri == null || !uri.hasScheme) {
      return raw.trim().toLowerCase();
    }
    final List<String> tracking = <String>[
      'utm_source',
      'utm_medium',
      'utm_campaign',
      'utm_term',
      'utm_content',
      'ref',
      'spm',
      'from',
      'share_token',
    ];
    final Map<String, String> query = Map<String, String>.of(
        uri.queryParameters)
      ..removeWhere(
          (String key, String value) => tracking.contains(key.toLowerCase()));
    String path = uri.path;
    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    final Uri normalized = uri.replace(
      scheme: uri.scheme.toLowerCase(),
      host: uri.host.toLowerCase(),
      path: path,
      queryParameters: query.isEmpty ? null : query,
      fragment: '',
    );
    return normalized
        .toString()
        .replaceFirst(RegExp(r'#$'), '')
        .replaceFirst(RegExp(r'\?$'), '');
  }

  String contentHash(String text) {
    final String normalized =
        text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();
    return sha256.convert(utf8.encode(normalized)).toString();
  }

  String titleFingerprint(String title) {
    final String lower = title.toLowerCase();
    final Set<String> tokens = <String>{};
    final RegExp cjk = RegExp(r'[一-鿿]');
    String previousCjk = '';
    for (final String char in lower.split('')) {
      if (cjk.hasMatch(char)) {
        if (previousCjk.isNotEmpty) {
          tokens.add('$previousCjk$char');
        }
        previousCjk = char;
      } else {
        previousCjk = '';
      }
    }
    for (final String word in lower
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .split(' ')) {
      if (word.length >= 2) {
        tokens.add(word);
      }
    }
    return (tokens.toList()..sort()).join('|');
  }

  /// Jaccard similarity over title tokens, 0..1.
  double similarity(String a, String b) {
    final Set<String> left = a.split('|').toSet();
    final Set<String> right = b.split('|').toSet();
    if (left.isEmpty || right.isEmpty) {
      return 0;
    }
    final int intersection = left.intersection(right).length;
    final int union = left.union(right).length;
    return union == 0 ? 0 : intersection / union;
  }

  bool isDuplicate({
    required String canonicalA,
    required String canonicalB,
    required String titleA,
    required String titleB,
    double threshold = 0.82,
  }) {
    if (canonicalA.isNotEmpty && canonicalA == canonicalB) {
      return true;
    }
    return similarity(titleFingerprint(titleA), titleFingerprint(titleB)) >=
        threshold;
  }
}
