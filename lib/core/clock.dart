/// Testable clock used by relative-time labels and golden screenshots.
class AppClock {
  AppClock._();

  static DateTime Function() now = DateTime.now;
}
