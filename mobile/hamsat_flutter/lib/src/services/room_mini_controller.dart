import 'package:flutter/material.dart';

class _RoomMiniData {
  const _RoomMiniData({required this.title, required this.onTap});
  final String title;
  final VoidCallback onTap;
}

class RoomMiniController {
  RoomMiniController._();

  static final ValueNotifier<_RoomMiniData?> _state = ValueNotifier(null);

  static void show(String title, VoidCallback onTap) {
    _state.value = _RoomMiniData(title: title, onTap: onTap);
  }

  static void hide() {
    _state.value = null;
  }
}

class RoomMiniBubbleOverlay extends StatelessWidget {
  const RoomMiniBubbleOverlay({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<_RoomMiniData?>(
    valueListenable: RoomMiniController._state,
    builder: (context, data, _) {
      if (data == null) return const SizedBox.shrink();
      return PositionedDirectional(
        end: 14,
        bottom: MediaQuery.of(context).padding.bottom + 82,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(28),
            onTap: data.onTap,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 230),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 11),
              decoration: BoxDecoration(
                color: const Color(0xFF1B1711),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Color(0xFFD4AF37), width: 1.3),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 14,
                    offset: Offset(0, 5),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.graphic_eq,
                    color: Color(0xFF2D8C82),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      data.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.keyboard_arrow_up, color: Color(0xFFD4AF37)),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
