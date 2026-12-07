import 'dart:async';
import 'dart:io';

import '../../core/app_paths.dart';
import '../../data/local/briefing_repository.dart';
import '../../models/article.dart';
import '../../models/briefing.dart';
import '../ai/ai_provider.dart';
import 'briefing_service.dart';

/// Owns the briefing lifecycle: generate → edit → publish/archive → export.
class BriefingStore {
  BriefingStore({
    BriefingService service = const BriefingService(),
    AiProvider? aiProvider,
    BriefingRepository? repository,
  })  : _service = service,
        _aiProvider = aiProvider ?? const ExtractiveAiProvider(),
        _repository = repository ?? BriefingRepository();

  final BriefingService _service;
  final BriefingRepository _repository;
  AiProvider _aiProvider;
  final List<Briefing> _briefings = <Briefing>[];
  Future<void> _pendingSave = Future<void>.value();

  List<Briefing> get briefings => List<Briefing>.unmodifiable(_briefings);

  Briefing? get latest => _briefings.isEmpty ? null : _briefings.first;

  BriefingService get service => _service;

  AiProvider get aiProvider => _aiProvider;

  set aiProvider(AiProvider value) => _aiProvider = value;

  bool get aiConfigured => !_aiProvider.info.requiresKey;

  Briefing generateRule({
    required List<Article> articles,
    required DateTime date,
  }) {
    final Briefing briefing =
        _service.buildRuleBriefing(articles: articles, date: date);
    _upsert(briefing);
    return briefing;
  }

  /// Generates an AI briefing from the top articles. Falls back to the
  /// extractive provider when no key is configured.
  Future<Briefing> generateAi({
    required List<Article> articles,
    required DateTime date,
    int maxArticles = 8,
  }) async {
    final List<Article> selected = (List<Article>.of(articles)
          ..sort(
              (Article a, Article b) => b.confidence.compareTo(a.confidence)))
        .take(maxArticles)
        .toList();
    final String source = selected
        .map((Article a) =>
            '【${a.sourceName}｜${a.category.label}】${a.title}\n${a.summary}')
        .join('\n\n');
    final String result = await _aiProvider.complete(
      systemPrompt: '你是 SIGNALIS 的技术情报编辑。基于给定信号，输出中文 Markdown：'
          '先写一段 3-5 句的今日综述，再用 "## 重点信号" 列出 3-5 条，'
          '每条包含标题、为什么重要、下一步关注点。不要编造未提供的事实。',
      userPrompt: source,
    );
    final Briefing briefing = _service.buildAiBriefing(
      aiMarkdown: result,
      articles: selected,
      date: date,
    );
    _upsert(briefing);
    return briefing;
  }

  Briefing updateMarkdown(String id, String markdown) {
    final Briefing briefing = _byId(id);
    final Briefing updated = briefing.copyWith(markdown: markdown);
    _upsert(updated);
    return updated;
  }

  Briefing updateTitle(String id, String title) {
    final Briefing updated = _byId(id).copyWith(title: title);
    _upsert(updated);
    return updated;
  }

  Briefing setStatus(String id, BriefingStatus status) {
    final Briefing updated = _byId(id).copyWith(status: status);
    _upsert(updated);
    return updated;
  }

  String appendArticle(String id, Article article) {
    final Briefing briefing = _byId(id);
    final String markdown = _service.appendArticle(briefing.markdown, article);
    _upsert(briefing.copyWith(markdown: markdown));
    return markdown;
  }

  void remove(String id) {
    _briefings.removeWhere((Briefing b) => b.id == id);
    _scheduleSave();
  }

  /// Writes an export file under the app data directory; returns its path.
  Future<String> export(Briefing briefing, ExportFormat format) async {
    final Directory dir = Directory('${AppPaths.dataDirectory.path}/exports');
    await dir.create(recursive: true);
    final String date =
        '${briefing.date.year}${briefing.date.month.toString().padLeft(2, '0')}${briefing.date.day.toString().padLeft(2, '0')}';
    final String extension = format.name;
    final String content = switch (format) {
      ExportFormat.markdown => briefing.markdown,
      ExportFormat.text => _service.toPlainText(briefing),
      ExportFormat.html => _service.toHtml(briefing),
      ExportFormat.json => _toJson(briefing),
    };
    final File file = File('${dir.path}/signalis-briefing-$date.$extension');
    await file.writeAsString(content, flush: true);
    return file.path;
  }

  String _toJson(Briefing briefing) {
    final StringBuffer buffer = StringBuffer()
      ..writeln('{')
      ..writeln('  "id": ${_json(briefing.id)},')
      ..writeln('  "date": ${_json(briefing.date.toIso8601String())},')
      ..writeln('  "kind": ${_json(briefing.kind.name)},')
      ..writeln('  "title": ${_json(briefing.title)},')
      ..writeln('  "status": ${_json(briefing.status.name)},')
      ..writeln(
        '  "articleIds": [${briefing.articleIds.map(_json).join(', ')}],',
      )
      ..writeln('  "markdown": ${_json(briefing.markdown)}')
      ..writeln('}');
    return buffer.toString();
  }

  String _json(String value) =>
      '"${value.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll('\n', r'\n').replaceAll('\r', r'\r')}"';

  Briefing _byId(String id) {
    for (final Briefing briefing in _briefings) {
      if (briefing.id == id) {
        return briefing;
      }
    }
    throw StateError('briefing not found: $id');
  }

  void _upsert(Briefing briefing) {
    final int index =
        _briefings.indexWhere((Briefing b) => b.id == briefing.id);
    if (index >= 0) {
      _briefings[index] = briefing;
    } else {
      _briefings.insert(0, briefing);
    }
    _briefings.sort((Briefing a, Briefing b) => b.date.compareTo(a.date));
    _scheduleSave();
  }

  /// Loads archived briefings written by a previous session.
  Future<void> load() async {
    final List<Briefing> stored = await _repository.load();
    if (stored.isEmpty) {
      return;
    }
    _briefings
      ..clear()
      ..addAll(stored);
  }

  /// Writes are serialised; rapid edits coalesce into one final save.
  void _scheduleSave() {
    _pendingSave = _pendingSave.then((_) => _repository.save(_briefings));
  }

  /// Await outstanding writes (used by tests and shutdown paths).
  Future<void> flush() => _pendingSave;
}

enum ExportFormat { markdown, text, html, json }
