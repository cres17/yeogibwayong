import 'dart:io';

import 'package:flutter/material.dart';

import 'popup_payload.dart';

/// 다른 앱 위에 뜨는 카드. 창 크기가 고정이라 글자가 길거나 커도 사진 영역이 줄어들 뿐
/// 카드를 넘지 않는다.
class PetPopupCard extends StatelessWidget {
  const PetPopupCard({super.key, required this.payload, required this.onClose});

  static const size = 220.0;

  final PopupPayload payload;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final message = payload.message;
    final path = payload.petImagePath;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Semantics(
        button: true,
        label: '펫 알림 닫기',
        child: GestureDetector(
          onTap: onClose,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(24),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 16,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: path != null && File(path).existsSync()
                          ? Image.file(File(path), fit: BoxFit.cover)
                          : const FittedBox(
                              child: Icon(Icons.pets, color: Colors.pinkAccent),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  message.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF3A2329),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF6B5158),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
