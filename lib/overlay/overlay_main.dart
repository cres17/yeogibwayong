import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

import '../core/constants.dart';
import '../data/repositories/pet_repository.dart';
import 'pet_popup_card.dart';
import 'popup_payload.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 반드시 @pragma — overlay isolate 진입점
@pragma('vm:entry-point')
void overlayMain() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _OverlayApp());
}

class _OverlayApp extends StatefulWidget {
  const _OverlayApp();

  @override
  State<_OverlayApp> createState() => _OverlayAppState();
}

class _OverlayAppState extends State<_OverlayApp> with WidgetsBindingObserver {
  PopupPayload _payload = const PopupPayload(triggerType: '');
  Timer? _autoCloseTimer;
  StreamSubscription<dynamic>? _subscription;
  bool _receivedData = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _subscription = FlutterOverlayWindow.overlayListener.listen(_onData);
    _autoCloseTimer = Timer(const Duration(seconds: 30), _close);
    _loadFallback();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadFallback(force: true);
  }

  Future<void> _loadFallback({bool force = false}) async {
    // Native service startup can race the first shareData call.
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final remembered = PopupPayload.restore(prefs, DateTime.now());
      final pet = remembered == null ? await PetRepository().getActive() : null;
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
    try {
      if (await FlutterOverlayWindow.isActive()) {
        await FlutterOverlayWindow.closeOverlay().timeout(
          const Duration(seconds: 2),
          onTimeout: () => false,
        );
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
