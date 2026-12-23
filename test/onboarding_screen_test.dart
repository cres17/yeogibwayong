import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeogibwayong/screens/onboarding/onboarding_screen.dart';

import 'support_channels.dart';

void main() {
  testWidgets('거절한 다음 단계가 이미 허용돼 있으면 건너뛴다', (tester) async {
    mockNativeChannels(overlayGranted: true, usageGranted: true);
    await tester.pumpWidget(const MaterialApp(home: OnboardingScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('알림을 보내도 될까요?'), findsOneWidget);

    await tester.ensureVisible(find.text('거절'));
    await tester.tap(find.text('거절'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('다른 앱 위에 펫을 띄워도 될까요?'), findsNothing);
    expect(find.text('배터리 최적화에서 제외할까요?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
