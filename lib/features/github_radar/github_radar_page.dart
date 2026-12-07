// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import '../../core/strings.dart';

import '../../models/app_section.dart';
import '../../models/repo.dart';
import '../../state/app_store.dart';
import '../../state/scope.dart';
import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/panel.dart';
import '../../widgets/repo_card.dart';

enum _RepoFilter { trending, fresh, following }

class GitHubRadarPage extends StatefulWidget {
  const GitHubRadarPage({super.key});

  @override
  State<GitHubRadarPage> createState() => _GitHubRadarPageState();
}

class _GitHubRadarPageState extends State<GitHubRadarPage> {
  _RepoFilter _filter = _RepoFilter.trending;

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    final List<Repo> repos = _filtered(store.repos);

    return ListView(
      key: const ValueKey<String>('github-radar-page'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        4,
        AppSpacing.page,
        AppSpacing.page,
      ),
      children: <Widget>[
        PageHeader(
          title: 'GitHub Radar',
          subtitle: store.githubError != null
              ? 'GitHub：${store.githubError}'
              : store.githubLoadedAt != null
                  ? '真实 GitHub 数据 · 更新于 ${store.githubLoadedAt}'
                  : '趋势、新项目与关注仓库的增长信号；点击“刷新 Radar”获取真实数据。',
          actions: <Widget>[
            FilledButton.tonalIcon(
              onPressed:
                  store.githubLoading ? null : () => store.refreshGitHub(),
              icon: Icon(store.githubLoading ? Icons.sync : Icons.refresh,
                  size: 16),
              label: Text(store.githubLoading
                  ? AppStrings.ofContext(context).loading
                  : AppStrings.ofContext(context).refreshRadar),
            ),
            OutlinedButton.icon(
              onPressed: () => store.selectSection(AppSection.settings),
              icon: const Icon(Icons.key_outlined, size: 16),
              label: const Text('令牌设置'),
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: <Widget>[
              _FilterChip(
                label: AppStrings.ofContext(context).trending,
                selected: _filter == _RepoFilter.trending,
                onTap: () => setState(() => _filter = _RepoFilter.trending),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: AppStrings.ofContext(context).freshRepos,
                selected: _filter == _RepoFilter.fresh,
                onTap: () => setState(() => _filter = _RepoFilter.fresh),
              ),
              const SizedBox(width: 8),
              _FilterChip(
                label: AppStrings.ofContext(context).following,
                selected: _filter == _RepoFilter.following,
                onTap: () => setState(() => _filter = _RepoFilter.following),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(AppStrings.ofContext(context).reposCount(repos.length),
            style: AppType.section),
        const SizedBox(height: 12),
        if (repos.isEmpty)
          SignalEmptyState(
            icon: Icons.hub_outlined,
            title: AppStrings.ofContext(context).noFollowed,
            message: AppStrings.ofContext(context).noFollowedHint,
          )
        else
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool wide = constraints.maxWidth >= 1050;
              final double cardWidth =
                  wide ? (constraints.maxWidth - 16) / 2 : constraints.maxWidth;
              return Wrap(
                spacing: 16,
                runSpacing: 16,
                children: repos
                    .map(
                      (Repo repo) => SizedBox(
                        width: cardWidth,
                        child: RepoCard(
                          repo: repo,
                          onFollow: () => store.toggleFollow(repo.id),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
      ],
    );
  }

  List<Repo> _filtered(List<Repo> source) {
    final List<Repo> repos = List<Repo>.of(source);
    switch (_filter) {
      case _RepoFilter.trending:
        repos.sort(
          (Repo a, Repo b) => b.growthPercent.compareTo(a.growthPercent),
        );
        return repos;
      case _RepoFilter.fresh:
        return repos
            .where(
              (Repo repo) => repo.stars < 70000 && repo.growthPercent >= 10,
            )
            .toList()
          ..sort(
            (Repo a, Repo b) => b.growthPercent.compareTo(a.growthPercent),
          );
      case _RepoFilter.following:
        return repos.where((Repo repo) => repo.followed).toList()
          ..sort(
            (Repo a, Repo b) => b.growthPercent.compareTo(a.growthPercent),
          );
    }
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      selected: selected,
      onSelected: (_) => onTap(),
      label: Text(label),
      labelStyle: AppType.meta.copyWith(
        color: selected ? AppColors.iceCyan : AppColors.mutedSteel,
      ),
      backgroundColor: AppColors.deepSpace,
      selectedColor: AppColors.signalBlue.withValues(alpha: 0.16),
      side: BorderSide(
        color: selected
            ? AppColors.iceCyan.withValues(alpha: 0.4)
            : AppColors.panelBorder,
      ),
      shape: const StadiumBorder(),
      showCheckmark: false,
    );
  }
}
