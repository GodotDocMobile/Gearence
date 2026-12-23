import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Briefly highlights a member card after a tap-event link scrolls to it.
mixin TapHighlightMixin<T extends StatefulWidget> on State<T> {
  static const Duration highlightDuration = Duration(milliseconds: 2200);

  String? highlightedItemName;
  Timer? _tapHighlightTimer;

  void highlightItem(String? name) {
    _tapHighlightTimer?.cancel();
    if (!mounted) return;
    if (highlightedItemName != name) {
      setState(() {
        highlightedItemName = name;
      });
    }
    if (name != null) {
      _tapHighlightTimer = Timer(highlightDuration, () {
        if (mounted) {
          setState(() {
            highlightedItemName = null;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _tapHighlightTimer?.cancel();
    super.dispose();
  }
}
