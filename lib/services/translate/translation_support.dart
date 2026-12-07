import 'dart:convert';

/// Heuristic language detection. Counts CJK vs Latin letters and common
/// function words; good enough to choose a translation direction without a
/// model dependency.
class LanguageDetector {
  const LanguageDetector();

  String detect(String text) {
    if (text.trim().isEmpty) {
      return 'en';
    }
    final int han = RegExp(r'[一-鿿]').allMatches(text).length;
    final int kana = RegExp(r'[ぁ-ヿ]').allMatches(text).length;
    final int hangul = RegExp(r'[가-힯]').allMatches(text).length;
    final int latin = RegExp(r'[A-Za-z]').allMatches(text).length;
    final int total = han + kana + hangul + latin;
    if (total == 0) {
      return 'en';
    }
    if (kana > 0 && kana / total > 0.02) {
      return 'ja';
    }
    if (hangul > 0 && hangul / total > 0.05) {
      return 'ko';
    }
    if (han / total > 0.05) {
      return 'zh';
    }
    final String lower = text.toLowerCase();
    final Map<String, List<String>> markers = <String, List<String>>{
      'fr': <String>[' le ', ' la ', ' les ', ' des ', ' une ', ' est '],
      'de': <String>[' der ', ' die ', ' das ', ' und ', ' nicht ', ' ist '],
      'es': <String>[' el ', ' la ', ' los ', ' una ', ' para ', ' que '],
    };
    for (final MapEntry<String, List<String>> entry in markers.entries) {
      final int hits = entry.value
          .where((String marker) => ' $lower '.contains(marker))
          .length;
      if (hits >= 2) {
        return entry.key;
      }
    }
    return 'en';
  }
}

/// Splits long text into provider-friendly segments, preferring paragraph, then
/// sentence boundaries, then hard limits.
class TextSegmenter {
  const TextSegmenter({this.maxChars = 420});

  final int maxChars;

  List<String> split(String text) {
    final String normalized = text.trim();
    if (normalized.isEmpty) {
      return <String>[];
    }
    final bool hasParagraphBreaks = normalized.contains('\n\n');
    if (normalized.length <= maxChars && !hasParagraphBreaks) {
      return <String>[normalized];
    }
    final List<String> segments = <String>[];
    for (final String paragraph in normalized.split(RegExp(r'\n\s*\n'))) {
      final String trimmedParagraph = paragraph.trim();
      if (trimmedParagraph.length <= maxChars) {
        segments.add(trimmedParagraph);
        continue;
      }
      final List<String> sentences = <String>[];
      final StringBuffer sentence = StringBuffer();
      for (final String unit in paragraph.split('')) {
        sentence.write(unit);
        if ('。！？.!?'.contains(unit)) {
          sentences.add(sentence.toString());
          sentence.clear();
        }
      }
      if (sentence.isNotEmpty) {
        sentences.add(sentence.toString());
      }
      final StringBuffer buffer = StringBuffer();
      for (final String part in sentences) {
        if (buffer.length + part.length > maxChars && buffer.isNotEmpty) {
          segments.add(buffer.toString().trim());
          buffer.clear();
        }
        if (part.length > maxChars) {
          for (int i = 0; i < part.length; i += maxChars) {
            segments.add(part.substring(
              i,
              i + maxChars > part.length ? part.length : i + maxChars,
            ));
          }
        } else {
          buffer.write(part);
        }
      }
      if (buffer.isNotEmpty) {
        segments.add(buffer.toString().trim());
      }
    }
    return segments.where((String s) => s.isNotEmpty).toList();
  }
}

/// Translation cache keyed by provider + language pair + content hash.
class TranslationCache {
  final Map<String, String> _entries = <String, String>{};
  int hits = 0;
  int misses = 0;

  static String key({
    required String provider,
    required String from,
    required String to,
    required String text,
  }) {
    final String hash =
        base64Url.encode(utf8.encode('$provider|$from|$to|$text'));
    // Keep keys short: store a compact digest of the encoded payload.
    return '${provider}_${from}_${to}_${hash.length}_${_djb2(hash)}';
  }

  static int _djb2(String value) {
    int hash = 5381;
    for (final int code in utf8.encode(value)) {
      hash = ((hash << 5) + hash + code) & 0x7fffffff;
    }
    return hash;
  }

  String? get(String key) {
    final String? value = _entries[key];
    if (value == null) {
      misses++;
    } else {
      hits++;
    }
    return value;
  }

  void put(String key, String value) => _entries[key] = value;

  int get size => _entries.length;

  Map<String, dynamic> toJson() => <String, dynamic>{'entries': _entries};

  void loadJson(Map<String, dynamic> json) {
    final Object? entries = json['entries'];
    if (entries is Map<String, dynamic>) {
      for (final MapEntry<String, dynamic> entry in entries.entries) {
        if (entry.value is String) {
          _entries[entry.key] = entry.value as String;
        }
      }
    }
  }
}
