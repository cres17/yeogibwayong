import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeogibwayong/core/theme.dart';
import 'package:yeogibwayong/data/models/monitored_app_model.dart';
import 'package:yeogibwayong/data/models/pet_model.dart';
import 'package:yeogibwayong/data/repositories/pet_repository.dart';
import 'package:yeogibwayong/data/repositories/settings_repository.dart';
import 'package:yeogibwayong/data/repositories/usage_repository.dart';
import 'package:yeogibwayong/overlay/pet_popup_card.dart';
import 'package:yeogibwayong/overlay/popup_payload.dart';
import 'package:yeogibwayong/core/constants.dart';
import 'package:yeogibwayong/providers/pet_provider.dart';
import 'package:yeogibwayong/providers/settings_provider.dart';
import 'package:yeogibwayong/providers/timer_provider.dart';
import 'package:yeogibwayong/providers/usage_provider.dart';
import 'package:yeogibwayong/screens/shell/main_shell.dart';
import 'package:yeogibwayong/screens/timer/timer_screen.dart';

import '../timer_provider_test.dart' show MemoryTimerRepository;

const apps = [
  ('com.instagram.android', '인스타그램', 1800, 2040),
  ('com.google.android.youtube', '유튜브', 3600, 2520),
  ('com.nhn.android.webtoon', '네이버 웹툰', 2400, 660),
];

class Usage extends UsageRepository {
  @override
  Future<List<MonitoredAppModel>> getMonitoredApps() async => [
        for (final (i, a) in apps.indexed)
          MonitoredAppModel(id: i, packageName: a.$1, appName: a.$2, dailyLimitSeconds: a.$3),
      ];
  @override
  Future<List<Map<String, dynamic>>> getDailyUsageAll(String dateString) async => [
        for (final a in [...apps]..sort((x, y) => y.$4 - x.$4))
          {'package_name': a.$1, 'date_string': dateString, 'duration_seconds': a.$4},
      ];
  @override
  Future<List<Map<String, dynamic>>> getWeeklyTotals({required String fromDate, required String toDate}) async {
    final from = DateTime.parse(fromDate);
    const totals = [6900, 8100, 5940, 8940, 6120, 7560, 5220];
    return [
      for (final (i, t) in totals.indexed)
        {
          'date_string': DateTime(from.year, from.month, from.day + i).toIso8601String().substring(0, 10),
          'total_seconds': t,
        },
    ];
  }
}

class Pets extends PetRepository {
  Pets(this.path);
  final String path;
  PetModel get pet => PetModel(id: 1, name: '여기', type: 'default', imagePath: path, isActive: true);
  @override
  Future<List<PetModel>> getAll() async => [pet];
  @override
  Future<PetModel?> getActive() async => pet;
}

class Settings extends SettingsProvider {
  Settings(super.repo);
  @override
  bool get usageTrackingEnabled => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final petPath = '${Directory.current.path}/test/readme_shots/photos/dog.jpg';

  setUpAll(() async {
    final manifest = jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
    final loader = FontLoader('Roboto');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold', 'Black']) {
      loader.addFont(Future.value(ByteData.sublistView(File('/tmp/fonts/NotoSansKR-$w.ttf').readAsBytesSync())));
    }
    await loader.load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    void mock(String name, Object? value) =>
        messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => value);
    mock('dev.fluttercommunity.plus/sensors/method', null);
    mock('dev.fluttercommunity.plus/sensors/accelerometer', null);
    mock('com.cres.yeogibwayong/apps', [
      for (final a in apps) {'packageName': a.$1, 'appName': a.$2, 'icon': File('/tmp/photos/${a.$1}.png').existsSync() ? File('/tmp/photos/${a.$1}.png').readAsBytesSync() : null},
    ]);
    mock('usage_stats', true);
    mock('x-slayer/overlay_channel', true);
    mock('flutter.baseflow.com/permissions/methods', 1);
    mock('dev.fluttercommunity.plus/package_info', {
      'appName': '여기봐용',
      'packageName': 'com.cres.yeogibwayong',
      'version': '1.0.0',
      'buildNumber': '1',
    });
  });

  Future<TimerProvider> open(WidgetTester tester, {double height = 1100, Widget home = const MainShell(), bool running = false}) async {
    debugDisableShadows = false;
    tester.view.physicalSize = Size(1170, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final settings = SettingsRepository();
    final store = MemoryTimerRepository();
    var now = DateTime.now();
    for (final (days, minutes) in [(4, 25), (3, 25), (2, 50), (1, 25), (0, 25), (0, 15)]) {
      final done = now.subtract(Duration(days: days, minutes: 40 + minutes));
      store.sessions.add({
        'duration_seconds': minutes * 60,
        'started_at': done.subtract(Duration(minutes: minutes)).toIso8601String(),
        'completed_at': done.toIso8601String(),
        'was_interrupted': 0,
      });
    }
    final timer = TimerProvider(
      repository: store,
      now: () => now,
      scheduleNotification: (_) async {},
      cancelNotification: () async {},
      showPet: (_) async {},
    );
    final pets = PetProvider(Pets(petPath), settings);
    final usage = UsageProvider(Usage());
    await tester.runAsync(() async {
      await timer.initialize();
      await timer.loadSessions();
      await pets.load();
      await usage.load();
      if (running) {
        await timer.start(25 * 60);
        now = now.add(const Duration(minutes: 7, seconds: 18));
        await timer.refresh();
      }
      await tester.pumpWidget(MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: pets),
          ChangeNotifierProvider<SettingsProvider>(create: (_) => Settings(settings)),
          ChangeNotifierProvider.value(value: usage),
          ChangeNotifierProvider.value(value: timer),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: home,
        ),
      ));
      await precacheImage(FileImage(File(petPath)), tester.element(find.byType(MaterialApp)));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    return timer;
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 500));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('shots/$name.png'));
  }

  for (final (label, name) in [('홈', 'home'), ('제한', 'limit'), ('놀이터', 'pets'), ('통계', 'stats'), ('설정', 'settings')]) {
    testWidgets(name, (tester) async {
      final timer = await open(tester, height: const {'home': 844.0, 'stats': 620.0}[name] ?? 1100);
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pump(const Duration(milliseconds: 500));
      await shot(tester, name);
      if (name == 'home') {
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump(const Duration(milliseconds: 500));
        await shot(tester, 'home-down');
        await tester.drag(find.byType(ListView).first, const Offset(0, -700));
        await tester.pump(const Duration(milliseconds: 500));
        await shot(tester, 'home-down2');
      }
      if (name == 'stats') {
        await tester.tap(find.text('주간'));
        await tester.pump(const Duration(milliseconds: 500));
        await shot(tester, 'stats-week');
      }
      await tester.pumpWidget(const SizedBox());
      debugDisableShadows = true;
      timer.dispose();
    });
  }
  for (final running in [true, false]) {
    testWidgets('timer $running', (tester) async {
      final timer = await open(tester, home: const TimerScreen(), running: running, height: 760);
      await shot(tester, running ? 'timer-running' : 'timer');
      await tester.pumpWidget(const SizedBox());
      debugDisableShadows = true;
      await timer.cancel();
      timer.dispose();
    });
  }
  for (final (name, payload) in [
    ('popup', PopupPayload(triggerType: TriggerType.usageExceeded, petImagePath: petPath, appName: '인스타그램', usedSeconds: 2040, limitSeconds: 1800)),
    ('popup-timer', PopupPayload(triggerType: TriggerType.timerComplete, petImagePath: petPath)),
  ]) {
    testWidgets(name, (tester) async {
      debugDisableShadows = false;
      tester.view.physicalSize = const Size(3600, 3600);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      final key = GlobalKey();
      await tester.runAsync(() async {
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Material(
            type: MaterialType.transparency,
            child: Center(
              child: RepaintBoundary(
                key: key,
                child: SizedBox(
                  width: 1104,
                  height: 1104,
                  child: FittedBox(
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: PetPopupCard(payload: payload, onClose: () {}),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ));
        await precacheImage(FileImage(File(petPath)), tester.element(find.byType(PetPopupCard)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await expectLater(find.byKey(key), matchesGoldenFile('shots/$name.png'));
      debugDisableShadows = true;
    });
  }
}
