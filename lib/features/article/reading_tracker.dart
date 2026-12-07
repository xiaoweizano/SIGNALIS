// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';

/// Measures time spent on an article and reports it to the library.
///
/// Accrues in ticks while the page is visible (paused on app background) and
/// derives an approximate completion from the scroll extent.
class ReadingTracker extends StatefulWidget {
  const ReadingTracker({
    super.key,
    required this.child,
    required this.onReport,
    this.tick = const Duration(seconds: 10),
  });

  final Widget child;

  /// Called with elapsed seconds (since last report) and 0..1 completion.
  final void Function(int seconds, double completion) onReport;

  final Duration tick;

  @override
  State<ReadingTracker> createState() => _ReadingTrackerState();
}

class _ReadingTrackerState extends State<ReadingTracker>
    with WidgetsBindingObserver {
  final ScrollController _scroll = ScrollController();
  Timer? _timer;
  DateTime _lastFlush = DateTime.now();
  bool _visible = true;

  /// Seconds accrued by timer ticks since the last flush.
  int _accrued = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastFlush = DateTime.now();
    _timer = Timer.periodic(widget.tick, (_) {
      _accrued += widget.tick.inSeconds;
      _flush();
    });
  }

  @override
  void dispose() {
    _flush();
    _timer?.cancel();
    _scroll.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Stop accruing while the app is in the background.
    if (state == AppLifecycleState.resumed) {
      _visible = true;
      _lastFlush = DateTime.now();
    } else {
      // Account for the partial tick that never fired, then stop collecting.
      _accrued += DateTime.now().difference(_lastFlush).inSeconds;
      _flush();
      _visible = false;
    }
  }

  double get _completion {
    if (!_scroll.hasClients) {
      return 0;
    }
    final double max = _scroll.position.maxScrollExtent;
    if (max <= 0) {
      // Short article fits on screen: reading it counts as complete.
      return 1;
    }
    return (_scroll.position.pixels / max).clamp(0.0, 1.0);
  }

  void _flush() {
    _lastFlush = DateTime.now();
    final int seconds = _accrued;
    _accrued = 0;
    if (!_visible || seconds <= 0) {
      return;
    }
    widget.onReport(seconds, _completion);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          controller: _scroll,
          padding: EdgeInsets.zero,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: constraints.maxWidth,
            ),
            child: widget.child,
          ),
        );
      },
    );
  }
}

/// Compact time formatter used by the library history tab.
String formatDuration(int seconds) {
  if (seconds < 60) {
    return '${seconds}秒';
  }
  final int minutes = seconds ~/ 60;
  if (minutes < 60) {
    return '$minutes分钟';
  }
  final int hours = minutes ~/ 60;
  final int rest = minutes % 60;
  return rest == 0 ? '$hours小时' : '$hours小时$rest分';
}

/// Tiny stat label used in the history header.
class ReadingStatChip extends StatelessWidget {
  const ReadingStatChip({
    super.key,
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.panelBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 13, color: AppColors.iceCyan),
          const SizedBox(width: 6),
          Text(label,
              style:
                  const TextStyle(fontSize: 11.5, color: AppColors.mutedSteel)),
        ],
      ),
    );
  }
}
