import 'clock.dart';

String formatRelativeTime(DateTime time, {DateTime? now}) {
  final DateTime reference = now ?? AppClock.now();
  final Duration delta = reference.difference(time);
  if (delta.isNegative) {
    return '刚刚';
  }
  if (delta.inMinutes < 60) {
    return '${delta.inMinutes.clamp(1, 59)} 分钟前';
  }
  if (delta.inHours < 24) {
    return '${delta.inHours} 小时前';
  }
  if (delta.inDays == 1) {
    return '昨天';
  }
  if (delta.inDays < 7) {
    return '${delta.inDays} 天前';
  }
  final String month = time.month.toString().padLeft(2, '0');
  final String day = time.day.toString().padLeft(2, '0');
  return '${time.year}-$month-$day';
}

String formatDate(DateTime time) {
  final String month = time.month.toString().padLeft(2, '0');
  final String day = time.day.toString().padLeft(2, '0');
  return '${time.year}-$month-$day';
}

String formatCompactNumber(int value) {
  if (value >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1)}m';
  }
  if (value >= 1000) {
    return '${(value / 1000).toStringAsFixed(1)}k';
  }
  return '$value';
}
