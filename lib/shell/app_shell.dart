// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/language_scope.dart';

import '../features/briefing/briefing_page.dart';
import '../features/discover/discover_page.dart';
import '../features/github_radar/github_radar_page.dart';
import '../features/library/library_page.dart';
import '../features/settings/settings_page.dart';
import '../features/today/today_page.dart';
import '../core/strings.dart';

import '../models/app_section.dart';
import '../state/app_store.dart';
import '../state/scope.dart';
import '../theme/tokens.dart';
import '../theme/typography.dart';
import '../widgets/brand_background.dart';
import '../widgets/brand_logo.dart';
import '../widgets/scan_progress.dart';

/// Shared focus node so Ctrl+K can jump to the search field from anywhere.
final FocusNode _searchFocus = FocusNode(debugLabel: 'signalis-search');

/// Desktop keyboard map: Ctrl+1..6 jump to sections, Ctrl+K focuses search,
/// Ctrl+R triggers a sync.
Map<ShortcutActivator, VoidCallback> shortcutMap(
  AppStore store,
  void Function() focusSearch,
) {
  const List<LogicalKeyboardKey> digits = <LogicalKeyboardKey>[
    LogicalKeyboardKey.digit1,
    LogicalKeyboardKey.digit2,
    LogicalKeyboardKey.digit3,
    LogicalKeyboardKey.digit4,
    LogicalKeyboardKey.digit5,
    LogicalKeyboardKey.digit6,
  ];
  final Map<ShortcutActivator, VoidCallback> map =
      <ShortcutActivator, VoidCallback>{};
  for (int i = 0; i < AppSection.values.length && i < digits.length; i++) {
    map[SingleActivator(digits[i], control: true)] =
        () => store.selectSection(AppSection.values[i]);
  }
  map[const SingleActivator(LogicalKeyboardKey.keyK, control: true)] =
      focusSearch;
  map[const SingleActivator(LogicalKeyboardKey.keyR, control: true)] =
      () => store.syncSources();
  return map;
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final AppStore store = SignalisScope.read(context);
      store.updateTrayTooltip('SIGNALIS · SEE WHAT COMES NEXT.');
      // Restore the window if the tray menu asked for it.
      if (store.trayHiddenToTray) {
        store.restoreFromTray();
      }
    });
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final AppStore store = SignalisScope.read(context);
    if (!store.trayHiddenToTray) {
      // Tray "show/briefing/settings" events clear the hidden flag; ensure the
      // native window is visible again.
      store.restoreFromTray();
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = SignalisScope.watch(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide = constraints.maxWidth >= 900;
        final VoidCallback focusSearch = () => _searchFocus.requestFocus();
        final Map<ShortcutActivator, VoidCallback> shortcuts =
            shortcutMap(store, focusSearch);
        return Scaffold(
          body: BrandBackground(
            child: SafeArea(
              child: Row(
                children: <Widget>[
                  if (wide) _SideRail(store: store),
                  Expanded(
                    child: Column(
                      children: <Widget>[
                        _CommandBar(store: store, wide: wide),
                        if (store.scanning)
                          Semantics(
                            label:
                                AppStrings.ofContext(context).scanProgressLabel,
                            value: '${(store.scanProgress * 100).round()}%',
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.page,
                              ),
                              child: ScanProgressLine(
                                progress: store.scanProgress,
                              ),
                            ),
                          ),
                        Expanded(
                          child: CallbackShortcuts(
                            bindings: shortcuts,
                            child: FocusTraversalGroup(
                              policy: ReadingOrderTraversalPolicy(),
                              child: Focus(
                                autofocus: true,
                                child: IndexedStack(
                                  index: store.section.index,
                                  children: const <Widget>[
                                    TodayPage(),
                                    DiscoverPage(),
                                    GitHubRadarPage(),
                                    BriefingPage(),
                                    LibraryPage(),
                                    SettingsPage(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: wide ? null : _BottomNav(store: store),
        );
      },
    );
  }
}

class _SideRail extends StatelessWidget {
  const _SideRail({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 104,
      decoration: const BoxDecoration(
        color: AppColors.deepSpace,
        border: Border(right: BorderSide(color: AppColors.panelBorder)),
      ),
      child: NavigationRail(
        selectedIndex: store.section.index,
        onDestinationSelected: (int index) =>
            store.selectSection(AppSection.values[index]),
        labelType: NavigationRailLabelType.all,
        minWidth: 88,
        groupAlignment: -0.65,
        backgroundColor: AppColors.deepSpace,
        leading: Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const BrandLogo(size: 40),
              const SizedBox(height: 8),
              Text(
                'SIGNALIS',
                style: AppType.label.copyWith(
                  fontSize: 8.5,
                  letterSpacing: 1.2,
                  color: AppColors.silver,
                ),
              ),
            ],
          ),
        ),
        destinations: AppSection.values
            .map(
              (AppSection section) => NavigationRailDestination(
                icon: Icon(
                  section.icon,
                  semanticLabel: section.labelFor(
                    AppLanguageScope.languageOf(context).code,
                  ),
                ),
                selectedIcon: Icon(
                  section.icon,
                  color: AppColors.iceCyan,
                ),
                label: Text(
                  section.labelFor(
                    AppLanguageScope.languageOf(context).code,
                  ),
                  style: AppType.label.copyWith(fontSize: 9.5),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: store.section.index,
      onDestinationSelected: (int index) =>
          store.selectSection(AppSection.values[index]),
      backgroundColor: AppColors.deepSpace,
      indicatorColor: AppColors.signalBlue.withValues(alpha: 0.18),
      labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
      destinations: AppSection.values
          .map(
            (AppSection section) => NavigationDestination(
              icon: Icon(
                section.icon,
                size: 22,
                semanticLabel: section.labelFor(
                  AppLanguageScope.languageOf(context).code,
                ),
              ),
              selectedIcon: Icon(
                section.icon,
                size: 22,
                color: AppColors.iceCyan,
              ),
              label: section.labelFor(
                AppLanguageScope.languageOf(context).code,
              ),
            ),
          )
          .toList(),
    );
  }
}

class _CommandBar extends StatefulWidget {
  const _CommandBar({required this.store, required this.wide});

  final AppStore store;
  final bool wide;

  @override
  State<_CommandBar> createState() => _CommandBarState();
}

class _CommandBarState extends State<_CommandBar> {
  TextEditingController? _controller;
  late final FocusNode _focusNode = _searchFocus;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= TextEditingController(text: widget.store.query)
      ..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppStore store = widget.store;
    final Widget searchField = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: widget.wide ? 440 : double.infinity,
      ),
      child: TextField(
        controller: _controller,
        focusNode: _focusNode,
        onChanged: store.setQuery,
        style: AppType.body.copyWith(fontSize: 13.5),
        cursorColor: AppColors.iceCyan,
        decoration: InputDecoration(
          hintText: AppStrings.ofContext(context).searchHint,
          hintStyle: AppType.meta,
          prefixIcon: const Icon(
            Icons.search,
            size: 19,
            color: AppColors.mutedSteel,
          ),
          suffixIcon: store.query.isEmpty
              ? null
              : IconButton(
                  tooltip: AppStrings.ofContext(context).clearSearch,
                  icon: const Icon(Icons.close, size: 17),
                  color: AppColors.mutedSteel,
                  onPressed: () {
                    _controller?.clear();
                    store.setQuery('');
                  },
                ),
          isDense: true,
          filled: true,
          fillColor: AppColors.deepSpace,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.panelBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.panelBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.signalBlue,
              width: 1.2,
            ),
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        14,
        AppSpacing.page,
        14,
      ),
      child: Row(
        children: <Widget>[
          if (widget.wide) ...<Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'SIGNALIS',
                    style: AppType.wordmark.copyWith(
                      fontSize: 20,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'SEE WHAT COMES NEXT.',
                    style: AppType.tagline.copyWith(
                      fontSize: 9.5,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            Flexible(
              flex: 2,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: searchField,
              ),
            ),
          ] else
            Expanded(child: searchField),
          if (widget.wide)
            const SizedBox(width: 20)
          else
            const SizedBox(width: 8),
          if (widget.wide)
            FilledButton.tonalIcon(
              onPressed: store.scanning ? null : store.syncSources,
              icon: Icon(
                store.scanning ? Icons.sync : Icons.radar,
                size: 18,
              ),
              label: Text(store.scanning
                  ? AppStrings.ofContext(context).scanning
                  : AppStrings.ofContext(context).scanSignals),
            )
          else
            IconButton.filledTonal(
              tooltip: AppStrings.ofContext(context).scanSignals,
              onPressed: store.scanning ? null : store.syncSources,
              icon: Icon(store.scanning ? Icons.sync : Icons.radar, size: 19),
            ),
          if (widget.wide) ...<Widget>[
            const SizedBox(width: 8),
            _AlertButton(store: store),
          ],
        ],
      ),
    );
  }
}

class _AlertButton extends StatelessWidget {
  const _AlertButton({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final int count = store.favorites.length + store.readLater.length;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        IconButton(
          tooltip: AppStrings.ofContext(context).navLibrary,
          onPressed: () => store.selectSection(AppSection.library),
          icon: const Icon(Icons.notifications_none, size: 20),
          color: AppColors.mutedSteel,
        ),
        if (count > 0)
          Positioned(
            right: 8,
            top: 8,
            child: Container(
              width: 7,
              height: 7,
              decoration: const BoxDecoration(
                color: AppColors.amber,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}
