import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import '../core/constants.dart';
import '../data/models/pet_model.dart';
import '../data/repositories/pet_repository.dart';
import 'pet_popup_card.dart';
import 'popup_payload.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 반드시 @pragma — overlay isolate 진입점
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PetOverlayApp());
}

class PetOverlayApp extends StatefulWidget {
  const PetOverlayApp({super.key, this.messages, this.loadActivePet});

  /// 테스트에서만 넣는다. 플러그인의 스트림은 한 번만 구독할 수 있다.
  final Stream<dynamic>? messages;
  final Future<PetModel?> Function()? loadActivePet;

  @override
  State<PetOverlayApp> createState() => _PetOverlayAppState();
}

class _PetOverlayAppState extends State<PetOverlayApp>
    with WidgetsBindingObserver {
  PopupPayload _payload = const PopupPayload(triggerType: '');
  Timer? _autoCloseTimer;
  StreamSubscription<dynamic>? _subscription;
  bool _receivedData = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = (widget.messages ?? FlutterOverlayWindow.overlayListener)
        .listen(_onData);
    unawaited(_prepareIfShown());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_prepareIfShown(force: true));
    }
  }

  /// 플러그인은 팝업을 띄울 때가 아니라 앱을 켤 때 이 엔진을 미리 실행한다. 창이 없을 때
  /// DB를 열면 앱이 처음 DB를 만드는 중에 끼어들어 앱 시작이 실패하고, 닫기 타이머를 걸면
  /// 그사이에 뜬 팝업을 바로 닫는다. 그래서 창이 떠 있을 때만 준비한다.
  Future<void> _prepareIfShown({bool force = false}) async {
    try {
      if (!await FlutterOverlayWindow.isActive() || !mounted) return;
    } catch (error) {
      debugPrint('Overlay state unavailable: $error');
      return;
    }
    if (_autoCloseTimer?.isActive != true) {
      _autoCloseTimer = Timer(const Duration(seconds: 30), _close);
    }
    await _loadFallback(force: force);
  }

  Future<void> _loadFallback({required bool force}) async {
    // Native service startup can race the first shareData call.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final remembered = PopupPayload.restore(prefs, DateTime.now());
      final pet = remembered == null
          ? await (widget.loadActivePet ?? PetRepository().getActive)()
          : null;
      if (!mounted || (_receivedData && !force)) return;
      _apply(
        remembered ??
            PopupPayload(
              triggerType: '',
              petImagePath: pet?.imagePath,
              displaySeconds:
                  (prefs.getInt(PrefKeys.overlayDurationSeconds) ?? 5).clamp(
                    3,
                    30,
                  ),
            ),
      );
    } catch (_) {
      /* The 30-second watchdog still closes the overlay. */
    }
  }

  void _onData(dynamic data) {
    if (data is Map) _apply(PopupPayload.fromMap(data));
  }

  void _apply(PopupPayload payload) {
    if (!mounted) return;
    _receivedData = true;
    setState(() => _payload = payload);
    _autoCloseTimer?.cancel();
    _autoCloseTimer = Timer(Duration(seconds: payload.displaySeconds), _close);
  }

  Future<void> _close() async {
    // 닫는 동안 새 팝업이 뜨면 타이머가 바뀐다. 지금 닫는 팝업의 타이머만 멈춘다.
    final timer = _autoCloseTimer;
    try {
      if (await FlutterOverlayWindow.isActive()) {
        await FlutterOverlayWindow.closeOverlay().timeout(
          const Duration(seconds: 2),
          onTimeout: () => false,
        );
        timer?.cancel();
      }
    } catch (error) {
      debugPrint('Overlay close failed: $error');
    }
  }

  @override
  void dispose() {
    _autoCloseTimer?.cancel();
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // No Provider, no Navigator — completely standalone
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: PetPopupCard(payload: _payload, onClose: _close),
        ),
      ),
    );
  }
}
