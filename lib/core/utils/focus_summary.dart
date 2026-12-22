import '../../data/models/timer_session_model.dart';

/// 집중 기록 화면과 홈 카드에 보일 요약. 중단한 세션은 시간과 연속 일수에 넣지 않는다.
class FocusSummary {
  const FocusSummary({
    required this.todaySeconds,
    required this.todayCount,
    required this.streakDays,
  });

  static const empty = FocusSummary(
    todaySeconds: 0,
    todayCount: 0,
    streakDays: 0,
  );

  final int todaySeconds;
  final int todayCount;

  /// 오늘까지 이어진 날 수. 오늘 아직 집중하지 않았으면 어제까지 이어진 날 수다.
  final int streakDays;

  factory FocusSummary.of(Iterable<TimerSessionModel> sessions, DateTime now) {
    final today = _day(now);
    final days = <DateTime>{};
    var seconds = 0;
    var count = 0;
    for (final session in sessions) {
      final completed = DateTime.tryParse(session.completedAt ?? '');
      if (session.wasInterrupted || completed == null) continue;
      final day = _day(completed);
      days.add(day);
      if (day == today) {
        seconds += session.durationSeconds;
        count++;
      }
    }
    var cursor = days.contains(today) ? today : _previous(today);
    var streak = 0;
    while (days.contains(cursor)) {
      streak++;
      cursor = _previous(cursor);
    }
    return FocusSummary(
      todaySeconds: seconds,
      todayCount: count,
      streakDays: streak,
    );
  }

  static DateTime _day(DateTime time) =>
      DateTime(time.year, time.month, time.day);
  static DateTime _previous(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);
}
