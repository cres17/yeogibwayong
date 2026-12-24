import 'package:flutter_test/flutter_test.dart';
import 'package:yeogibwayong/core/utils/focus_summary.dart';
import 'package:yeogibwayong/data/models/timer_session_model.dart';

TimerSessionModel session(DateTime? completedAt, {int minutes = 25}) =>
    TimerSessionModel(
      durationSeconds: minutes * 60,
      startedAt: completedAt
          ?.subtract(Duration(minutes: minutes))
          .toIso8601String(),
      completedAt: completedAt?.toIso8601String(),
      wasInterrupted: completedAt == null,
    );

void main() {
  final now = DateTime(2026, 12, 23, 21);

  test('오늘 완료한 시간만 더하고 중단한 세션은 뺀다', () {
    final summary = FocusSummary.of([
      session(DateTime(2026, 12, 23, 9)),
      session(DateTime(2026, 12, 23, 20), minutes: 15),
      session(null),
      session(DateTime(2026, 12, 22, 23, 59)),
    ], now);
    expect(summary.todaySeconds, 40 * 60);
    expect(summary.todayCount, 2);
  });

  test('연속 일수는 빠진 날에서 끊긴다', () {
    final summary = FocusSummary.of([
      session(DateTime(2026, 12, 23, 9)),
      session(DateTime(2026, 12, 22, 9)),
      session(DateTime(2026, 12, 22, 10)),
      session(DateTime(2026, 12, 20, 9)),
    ], now);
    expect(summary.streakDays, 2);
  });

  test('오늘 아직 집중하지 않아도 어제까지의 연속 일수를 보여 준다', () {
    final sessions = [
      session(DateTime(2027, 1, 1, 9)),
      session(DateTime(2026, 12, 31, 9)),
    ];
    final summary = FocusSummary.of(sessions, DateTime(2027, 1, 2, 7));
    expect(summary.streakDays, 2);
    expect(summary.todayCount, 0);
    expect(
      FocusSummary.of(sessions, DateTime(2027, 1, 3, 7)).streakDays,
      0,
    );
  });

  test('기록이 없으면 모두 0이다', () {
    final summary = FocusSummary.of(const [], now);
    expect(
      (summary.todaySeconds, summary.todayCount, summary.streakDays),
      (0, 0, 0),
    );
  });
}
