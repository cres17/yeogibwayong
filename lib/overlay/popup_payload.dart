import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/utils/time_formatter.dart';

/// 팝업 한 번에 필요한 내용. 메인 앱과 감시 서비스가 만들고 오버레이가 읽는다.
class PopupPayload {
  const PopupPayload({
    required this.triggerType,
    this.petImagePath,
    this.packageName = '',
    this.appName = '',
    this.usedSeconds = 0,
    this.limitSeconds = 0,
    this.displaySeconds = 5,
  });

  final String triggerType;
  final String? petImagePath;
  final String packageName;
  final String appName;
  final int usedSeconds;
  final int limitSeconds;
  final int displaySeconds;

  factory PopupPayload.fromMap(Map<dynamic, dynamic> map) {
    int number(String key) => (map[key] as num?)?.toInt() ?? 0;
    return PopupPayload(
      triggerType: map[OverlayDataKeys.triggerType] as String? ?? '',
      petImagePath: map[OverlayDataKeys.petImagePath] as String?,
      packageName: map[OverlayDataKeys.packageName] as String? ?? '',
      appName: map[OverlayDataKeys.appName] as String? ?? '',
      usedSeconds: number(OverlayDataKeys.usedSeconds),
      limitSeconds: number(OverlayDataKeys.limitSeconds),
      displaySeconds: map[OverlayDataKeys.displaySeconds] == null
          ? 5
          : number(OverlayDataKeys.displaySeconds).clamp(3, 30),
    );
  }

  Map<String, dynamic> toMap() => {
    OverlayDataKeys.triggerType: triggerType,
    OverlayDataKeys.petImagePath: petImagePath,
    OverlayDataKeys.packageName: packageName,
    OverlayDataKeys.appName: appName,
    OverlayDataKeys.usedSeconds: usedSeconds,
    OverlayDataKeys.limitSeconds: limitSeconds,
    OverlayDataKeys.displaySeconds: displaySeconds,
  };

  /// 왜 나타났는지 한눈에 알 수 있는 문구.
  ({String title, String body}) get message {
    if (triggerType == TriggerType.usageExceeded && usedSeconds > 0) {
      final used = TimeFormatter.formatHHMM(usedSeconds);
      return (
        title: appName.isEmpty ? '오늘 $used째' : '$appName $used째',
        body: limitSeconds > 0
            ? '하루 ${TimeFormatter.formatLimitMinutes(limitSeconds)}으로 정했어요.\n잠깐 쉬어갈까요?'
            : '잠깐 쉬어갈까요?',
      );
    }
    return switch (triggerType) {
      TriggerType.timerComplete => (title: '집중 완료!', body: '수고했어요. 잠깐 쉬어가요.'),
      TriggerType.preview => (
        title: '여기봐용!',
        body: '정한 시간이 지나면\n이렇게 찾아와요.',
      ),
      _ => (title: '여기봐용!', body: '잠깐 여기 좀 봐줄래요?'),
    };
  }

  // 오버레이 엔진이 늦게 시작하면 첫 메시지를 놓칠 수 있다. 방금 띄운 팝업의 내용을
  // 남겨 두고, 오버레이는 1분 안에 저장된 것만 이어서 쓴다.
  static const _restoreWindow = Duration(minutes: 1);

  Future<void> remember(SharedPreferences prefs, DateTime now) =>
      prefs.setString(
        PrefKeys.lastPopup,
        jsonEncode({...toMap(), 'shownAt': now.millisecondsSinceEpoch}),
      );

  static PopupPayload? restore(SharedPreferences prefs, DateTime now) {
    try {
      final raw = prefs.getString(PrefKeys.lastPopup);
      if (raw == null) return null;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final shownAt = DateTime.fromMillisecondsSinceEpoch(
        map['shownAt'] as int,
      );
      if (now.difference(shownAt).abs() > _restoreWindow) return null;
      return PopupPayload.fromMap(map);
    } catch (_) {
      return null;
    }
  }
}
