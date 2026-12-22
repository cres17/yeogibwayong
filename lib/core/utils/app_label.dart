const _genericSegments = {'android', 'app', 'apps', 'client', 'main', 'mobile'};

/// 화면에 보일 앱 이름. 설치된 앱의 이름이 없으면(삭제된 앱 등) 패키지 이름에서
/// 앱을 구분할 수 있는 부분을 쓴다. `com.instagram.android`는 `instagram`이 된다.
String appLabel(String packageName, Map<String, String> names) {
  final name = names[packageName]?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return packageName
      .split('.')
      .lastWhere(
        (part) =>
            part.isNotEmpty && !_genericSegments.contains(part.toLowerCase()),
        orElse: () => packageName,
      );
}
