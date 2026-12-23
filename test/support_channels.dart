import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 위젯 테스트에서 네이티브 플러그인 호출을 대신한다.
void mockNativeChannels({
  List<Map<String, Object?>> apps = const [],
  Set<int> grantedPermissions = const {},
  bool overlayGranted = false,
  bool usageGranted = false,
}) {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  void mock(String name, Object? Function(MethodCall call) reply) => messenger
      .setMockMethodCallHandler(MethodChannel(name), (call) async => reply(call));

  mock('dev.fluttercommunity.plus/sensors/method', (_) => null);
  mock('dev.fluttercommunity.plus/sensors/accelerometer', (_) => null);
  mock('com.cres.yeogibwayong/apps', (_) => apps);
  mock('usage_stats', (_) => usageGranted);
  mock('x-slayer/overlay_channel', (_) => overlayGranted);
  mock(
    'flutter.baseflow.com/permissions/methods',
    (call) => grantedPermissions.contains(call.arguments) ? 1 : 0,
  );
}
