// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/strings.dart';
import '../models/article.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'category_badge.dart';
import 'panel.dart';

class SignalCard extends StatelessWidget {
  const SignalCard({
    super.key,
    required this.article,
    required this.isFavorite,
    required this.isReadLater,
    required this.isRead,
    required this.onTap,
    required this.onFavorite,
    required this.onReadLater,
  });

  final Article article;
  final bool isFavorite;
  final bool isReadLater;
  final bool isRead;
  final VoidCallback onTap;
  final VoidCallback onFavorite;
  final VoidCallback onReadLater;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${article.category.label}，${article.title}，'
          '${article.sourceName}，置信度 ${(article.confidence * 100).round()}%',
      child: SignalisPanel(
        margin: const EdgeInsets.only(bottom: 12),
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.panel),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Opacity(
                opacity: isRead ? 0.72 : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        SignalCategoryBadge(category: article.category),
                        const SizedBox(width: 8),
                        if (article.language != 'zh')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.panelBorder),
                            ),
                            child: Text(
                              article.language.toUpperCase(),
                              style: AppType.label.copyWith(fontSize: 9.5),
                            ),
                          ),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            '${article.sourceName} · ${formatRelativeTime(article.publishedAt)}',
                            style: AppType.meta,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      article.title,
                      style: AppType.cardTitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      article.summary,
                      style: AppType.bodyMuted
                          .copyWith(fontSize: 13.5, height: 1.6),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (article.tags.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        children: article.tags
                            .take(4)
                            .map(
                              (String tag) => Text(
                                '#$tag',
                                style: AppType.meta.copyWith(
                                  color: AppColors.signalBlue,
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: <Widget>[
                        _Confidence(value: article.confidence),
                        const SizedBox(width: 14),
                        Icon(
                          article.momentum >= 0
                              ? Icons.trending_up
                              : Icons.trending_down,
                          size: 16,
                          color: article.momentum >= 0
                              ? AppColors.iceCyan
                              : AppColors.amber,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${article.momentum >= 0 ? '+' : ''}${(article.momentum * 100).round()}%',
                          style: AppType.meta,
                        ),
                        const Spacer(),
                        _CardIconButton(
                          icon: isFavorite
                              ? Icons.bookmark
                              : Icons.bookmark_border,
                          tooltip: isFavorite
                              ? AppStrings.ofContext(context).unfavorite
                              : AppStrings.ofContext(context).favorite,
                          active: isFavorite,
                          onPressed: onFavorite,
                        ),
                        _CardIconButton(
                          icon: isReadLater
                              ? Icons.schedule
                              : Icons.schedule_outlined,
                          tooltip: isReadLater
                              ? AppStrings.ofContext(context).removeReadLater
                              : AppStrings.ofContext(context).readLater,
                          active: isReadLater,
                          onPressed: onReadLater,
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.arrow_forward,
                          size: 17,
                          color: AppColors.mutedSteel,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Confidence extends StatelessWidget {
  const _Confidence({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SizedBox(
          width: 46,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: value.clamp(0, 1),
              minHeight: 3,
              backgroundColor: AppColors.signalBlue.withValues(alpha: 0.12),
              color: AppColors.signalBlue,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text('${(value * 100).round()}%', style: AppType.meta),
      ],
    );
  }
}

class _CardIconButton extends StatelessWidget {
  const _CardIconButton({
    required this.icon,
    required this.tooltip,
    required this.active,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      color: active ? AppColors.iceCyan : AppColors.mutedSteel,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
      visualDensity: VisualDensity.compact,
    );
  }
}
