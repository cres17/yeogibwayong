import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeogibwayong/core/constants.dart';
import 'package:yeogibwayong/overlay/overlay_main.dart';
import 'package:yeogibwayong/overlay/popup_payload.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const overlay = MethodChannel('x-slayer/overlay_channel');
  late bool active;
  late int closeCalls;
  late int petReads;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    active = false;
    closeCalls = 0;
    petReads = 0;
    messenger.setMockMethodCallHandler(overlay, (call) async {
      if (call.method == 'isOverlayActive') return active;
      if (call.method == 'closeOverlay') {
        closeCalls++;
        active = false;
        return true;
      }
      return null;
    });
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(overlay, null);
  });

  Widget overlayApp() => PetOverlayApp(
    loadActivePet: () async {
      petReads++;
      return null;
    },
  );

  Future<void> send(PopupPayload payload) => messenger.handlePlatformMessage(
    'x-slayer/overlay_messenger',
    const JSONMessageCodec().encodeMessage(payload.toMap()),
    (_) {},
  );

  testWidgets('창이 뜨기 전에는 DB를 열지 않고 나중에 뜬 팝업도 닫지 않는다', (tester) async {
    await tester.pumpWidget(overlayApp());
    await tester.pump(const Duration(seconds: 29));
    expect(petReads, 0);

    active = true;
    await tester.pump(const Duration(seconds: 2));
    expect(closeCalls, 0);

    // 창이 뜨면 플러그인이 resumed를 보내고, 그때 반려동물을 읽는다.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 100));
    expect(petReads, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('메시지를 놓친 창은 방금 저장한 팝업을 보여 주고 정한 시간에 닫는다', (tester) async {
    const payload = PopupPayload(
      triggerType: TriggerType.timerComplete,
      displaySeconds: 3,
    );
    await payload.remember(
      await SharedPreferences.getInstance(),
      DateTime.now(),
    );
    active = true;
    await tester.pumpWidget(overlayApp());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();
    expect(find.text('집중 완료!'), findsOneWidget);
    expect(petReads, 0);

    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(closeCalls, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('눌러서 닫은 팝업의 타이머가 다음 팝업을 닫지 않는다', (tester) async {
    active = true;
    await tester.pumpWidget(overlayApp());
    await send(
      const PopupPayload(
        triggerType: TriggerType.timerComplete,
        displaySeconds: 10,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('집중 완료!'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(closeCalls, 1);

    // 새 창은 떴지만 메시지가 아직 도착하지 않은 사이에 이전 시간이 지난다.
    active = true;
    await tester.pump(const Duration(seconds: 11));
    expect(closeCalls, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
