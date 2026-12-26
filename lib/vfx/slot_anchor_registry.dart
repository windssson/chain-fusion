import 'package:material_ui/material_ui.dart';

/// Bridges Flutter widget layout coordinates (`GlobalKey`) to the transparent
/// Flame `ArenaVfxGame` overlay so particle bursts spawn directly on card slots.
class SlotAnchorRegistry {
  final GlobalKey overlayKey = GlobalKey();
  final Map<String, GlobalKey> _anchors = {};

  GlobalKey keyFor(String slotId) =>
      _anchors.putIfAbsent(slotId, GlobalKey.new);

  /// Returns the center of `slotId` relative to the Flame overlay, or `null`
  /// if not currently mounted.
  Offset? centerOf(String slotId) {
    final overlayBox =
        overlayKey.currentContext?.findRenderObject() as RenderBox?;
    final targetBox =
        _anchors[slotId]?.currentContext?.findRenderObject() as RenderBox?;
    if (overlayBox == null || targetBox == null || !targetBox.hasSize) {
      return null;
    }
    final globalCenter = targetBox.localToGlobal(
      targetBox.size.center(Offset.zero),
    );
    return overlayBox.globalToLocal(globalCenter);
  }
}
