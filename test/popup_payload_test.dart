import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeogibwayong/core/constants.dart';
import 'package:yeogibwayong/overlay/pet_popup_card.dart';
import 'package:yeogibwayong/overlay/popup_payload.dart';

const exceeded = PopupPayload(
  triggerType: TriggerType.usageExceeded,
  petImagePath: '/missing.png',
  packageName: 'com.example.video',
  appName: '동영상',
  usedSeconds: 3900,
  limitSeconds: 3600,
  displaySeconds: 8,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('한도 초과 문구에 앱 이름과 사용 시간, 한도가 들어간다', () {
    expect(exceeded.message.title, '동영상 1시간 05분째');
    expect(exceeded.message.body, contains('하루 1시간'));
  });

  test('이름을 모르거나 이전 형식의 메시지여도 문구가 나온다', () {
    final nameless = PopupPayload.fromMap({
      OverlayDataKeys.triggerType: TriggerType.usageExceeded,
      OverlayDataKeys.usedSeconds: 600,
    });
    expect(nameless.message.title, '오늘 10분째');
    final old = PopupPayload.fromMap({OverlayDataKeys.petImagePath: '/a.png'});
    expect(old.message.title, '여기봐용!');
    expect(old.displaySeconds, 5);
  });

  test('메시지로 보낸 값이 그대로 돌아온다', () {
    expect(PopupPayload.fromMap(exceeded.toMap()).toMap(), exceeded.toMap());
  });

  test('저장한 팝업은 1분 안에만 이어서 쓴다', () async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime(2026, 12, 23, 21);
    expect(PopupPayload.restore(prefs, now), isNull);
    await exceeded.remember(prefs, now);
    expect(
      PopupPayload.restore(prefs, now.add(const Duration(seconds: 30)))
          ?.message
          .title,
      exceeded.message.title,
    );
    expect(
      PopupPayload.restore(prefs, now.add(const Duration(minutes: 2))),
      isNull,
    );
    await prefs.setString(PrefKeys.lastPopup, 'broken');
    expect(PopupPayload.restore(prefs, now), isNull);
  });

  testWidgets('이름이 길고 글씨가 커도 카드가 넘치지 않고 누르면 닫힌다', (tester) async {
    var closed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(3)),
          child: Scaffold(
            body: Center(
              child: PetPopupCard(
                payload: const PopupPayload(
                  triggerType: TriggerType.usageExceeded,
                  appName: '아주 길고 긴 이름을 가진 동영상 스트리밍 앱',
                  usedSeconds: 7500,
                  limitSeconds: 5400,
                ),
                onClose: () => closed++,
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(PetPopupCard)),
      const Size.square(PetPopupCard.size),
    );
    await tester.tap(find.byType(PetPopupCard));
    expect(closed, 1);
  });
}
