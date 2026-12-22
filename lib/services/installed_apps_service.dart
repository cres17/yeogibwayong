import 'package:flutter/services.dart';

class InstalledApp {
  const InstalledApp({
    required this.packageName,
    required this.appName,
    this.icon,
  });
  final String packageName;
  final String appName;
  final Uint8List? icon;
}

class InstalledAppsService {
  static const _channel = MethodChannel('com.cres.yeogibwayong/apps');
  static Map<String, String> _names = const {};

  /// 패키지 이름 → 앱 이름. 앱 목록을 한 번 읽은 뒤에는 그 결과를 다시 쓴다.
  static Future<Map<String, String>> appNames() async {
    if (_names.isEmpty) await getInstalledApplications();
    return _names;
  }

  static Future<List<InstalledApp>> getInstalledApplications() async {
    final rows =
        await _channel.invokeListMethod<dynamic>('listLaunchableApps') ?? [];
    final apps = rows
        .map(
          (row) => InstalledApp(
            packageName: row['packageName'] as String,
            appName: row['appName'] as String,
            icon: row['icon'] as Uint8List?,
          ),
        )
        .toList();
    _names = {for (final app in apps) app.packageName: app.appName};
    return apps;
  }
}
