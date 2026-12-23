import 'package:flutter_test/flutter_test.dart';
import 'package:yeogibwayong/core/utils/app_label.dart';

void main() {
  test('설치된 앱은 앱 이름으로 표시한다', () {
    expect(
      appLabel('com.instagram.android', {'com.instagram.android': 'Instagram'}),
      'Instagram',
    );
  });

  test('이름을 모르는 앱도 서로 구분되는 이름으로 표시한다', () {
    expect(appLabel('com.instagram.android', const {}), 'instagram');
    expect(appLabel('com.twitter.android', const {}), 'twitter');
    expect(appLabel('com.kakao.talk', const {'com.kakao.talk': ' '}), 'talk');
    expect(appLabel('android', const {}), 'android');
  });
}
