// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../core/strings.dart';

import '../core/formatters.dart';
import '../models/repo.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import 'panel.dart';
import 'sparkline.dart';

class RepoCard extends StatelessWidget {
  const RepoCard({
    super.key,
    required this.repo,
    required this.onFollow,
  });

  final Repo repo;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    return SignalisPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  repo.fullName,
                  style: AppType.cardTitle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onFollow,
                style: OutlinedButton.styleFrom(
                  foregroundColor:
                      repo.followed ? AppColors.iceCyan : AppColors.silver,
                  side: BorderSide(
                    color: repo.followed
                        ? AppColors.iceCyan.withValues(alpha: 0.4)
                        : AppColors.panelBorder,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  repo.followed
                      ? AppStrings.ofContext(context).following
                      : AppStrings.ofContext(context).follow,
                  style: AppType.meta.copyWith(
                    color: repo.followed ? AppColors.iceCyan : AppColors.silver,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            repo.description,
            style: AppType.bodyMuted.copyWith(fontSize: 13.5),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: <Widget>[
              _RepoStat(
                icon: Icons.circle,
                iconSize: 8,
                color: AppColors.electricViolet,
                label: repo.language,
              ),
              _RepoStat(
                icon: Icons.star_border,
                label: formatCompactNumber(repo.stars),
              ),
              _RepoStat(
                icon: Icons.fork_right,
                label: formatCompactNumber(repo.forks),
              ),
              if (repo.growthPercent > 0)
                _RepoStat(
                  icon: Icons.trending_up,
                  label: '+${repo.growthPercent.toStringAsFixed(1)}%',
                  color: AppColors.iceCyan,
                )
              else if (repo.starsPerDay > 0)
                _RepoStat(
                  icon: Icons.speed,
                  label: AppStrings.ofContext(context)
                      .starsPerDay(repo.starsPerDay.round()),
                  color: AppColors.iceCyan,
                ),
            ],
          ),
          if (repo.starHistory.length >= 2) ...<Widget>[
            const SizedBox(height: 12),
            Sparkline(values: repo.starHistory),
          ],
          if (repo.topics.isNotEmpty) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: repo.topics
                  .map(
                    (String topic) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.panelBorder),
                      ),
                      child: Text(topic, style: AppType.label),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _RepoStat extends StatelessWidget {
  const _RepoStat({
    required this.icon,
    required this.label,
    this.color = AppColors.mutedSteel,
    this.iconSize = 15,
  });

  final IconData icon;
  final String label;
  final Color color;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: iconSize, color: color),
        const SizedBox(width: 5),
        Text(label, style: AppType.meta),
      ],
    );
  }
}
