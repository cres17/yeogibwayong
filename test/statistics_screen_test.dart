import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeogibwayong/core/constants.dart';
import 'package:yeogibwayong/data/models/monitored_app_model.dart';
import 'package:yeogibwayong/data/repositories/settings_repository.dart';
import 'package:yeogibwayong/data/repositories/usage_repository.dart';
import 'package:yeogibwayong/providers/settings_provider.dart';
import 'package:yeogibwayong/providers/usage_provider.dart';
import 'package:yeogibwayong/screens/statistics/statistics_screen.dart';

import 'support_channels.dart';

class RecordingUsageRepository extends UsageRepository {
  final requestedDates = <String>[];
  int seconds = 1200;

  @override
  Future<List<MonitoredAppModel>> getMonitoredApps() async => [];

  @override
  Future<List<Map<String, dynamic>>> getDailyUsageAll(String date) async {
    requestedDates.add(date);
    return [
      {'package_name': 'com.instagram.android', 'duration_seconds': seconds},
      {'package_name': 'com.twitter.android', 'duration_seconds': 60},
    ];
  }

  @override
  Future<List<Map<String, dynamic>>> getWeeklyTotals({
    required String fromDate,
    required String toDate,
  }) async => [];
}

void main() {
  late RecordingUsageRepository repository;
  late SettingsProvider settings;
  late UsageProvider usage;
  late DateTime now;

  setUp(() {
    repository = RecordingUsageRepository();
    usage = UsageProvider(repository);
    now = DateTime(2026, 12, 23, 21);
    mockNativeChannels(
      apps: [
        {'packageName': 'com.instagram.android', 'appName': 'Instagram'},
      ],
    );
  });

  Future<void> show(WidgetTester tester, {required bool active}) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: usage),
        ],
        child: MaterialApp(
          home: StatisticsScreen(active: active, now: () => now),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> loadSettings(Map<String, Object> values) async {
    SharedPreferences.setMockInitialValues(values);
    settings = SettingsProvider(SettingsRepository());
    await settings.load();
  }

  testWidgets('탭을 다시 열면 그사이 늘어난 사용 시간과 앱 이름을 보여 준다', (tester) async {
    await loadSettings({});
    await show(tester, active: false);
    expect(repository.requestedDates, isEmpty);

    await show(tester, active: true);
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('twitter'), findsOneWidget);
    expect(find.text('20분'), findsOneWidget);

    await show(tester, active: false);
    repository.seconds = 3000;
    await show(tester, active: true);
    expect(find.text('50분'), findsOneWidget);
  });

  testWidgets('오늘을 보고 있었다면 날짜가 바뀐 뒤 새 날짜를 연다', (tester) async {
    await loadSettings({});
    await show(tester, active: true);
    await show(tester, active: false);
    now = DateTime(2026, 12, 24, 8);
    await show(tester, active: true);
    expect(repository.requestedDates, ['2026-12-23', '2026-12-24']);
    expect(find.text('2026.12.24'), findsOneWidget);
  });

  testWidgets('지난 날짜를 보고 있었다면 그 날짜를 유지한다', (tester) async {
    await loadSettings({});
    await show(tester, active: true);
    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    await show(tester, active: false);
    now = DateTime(2026, 12, 24, 8);
    await show(tester, active: true);
    expect(repository.requestedDates.last, '2026-12-22');
  });

  testWidgets('하루 시작 시각 전에는 전날을 오늘로 연다', (tester) async {
    await loadSettings({PrefKeys.dailyResetHour: 4});
    now = DateTime(2026, 12, 24, 2);
    await show(tester, active: true);
    expect(repository.requestedDates, ['2026-12-23']);
  });
}
