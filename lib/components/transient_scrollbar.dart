import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// A Material transient scrollbar for a standard [ScrollView] with a
/// [ScrollController]. The thumb fades in while scrolling and out afterwards.
class TransientScrollbar extends StatelessWidget {
  final ScrollController controller;
  final Widget child;

  const TransientScrollbar({
    super.key,
    required this.controller,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ScrollbarTheme(
      data: ScrollbarTheme.of(context).copyWith(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          final alpha = states.contains(WidgetState.dragged) ? 0.72 : 0.42;
          return scheme.onSurface.withValues(alpha: alpha);
        }),
      ),
      child: Scrollbar(
        controller: controller,
        interactive: true,
        thickness: 4,
        radius: const Radius.circular(8),
        child: child,
      ),
    );
  }
}

/// A transient scrollbar for [ScrollablePositionedList], which doesn't expose
/// its internal [ScrollController]. Position is estimated from the visible
/// item positions reported by [ItemPositionsListener].
class PositionedTransientScrollbar extends StatefulWidget {
  final ItemPositionsListener itemPositionsListener;
  final int itemCount;
  final Widget child;
  final double thickness;

  const PositionedTransientScrollbar({
    super.key,
    required this.itemPositionsListener,
    required this.itemCount,
    required this.child,
    this.thickness = 4,
  });

  @override
  State<PositionedTransientScrollbar> createState() =>
      _PositionedTransientScrollbarState();
}

class _PositionedTransientScrollbarState
    extends State<PositionedTransientScrollbar> {
  bool _visible = false;
  bool _hadPositions = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    widget.itemPositionsListener.itemPositions.addListener(_onPositionsChanged);
  }

  @override
  void didUpdateWidget(covariant PositionedTransientScrollbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.itemPositionsListener != widget.itemPositionsListener) {
      oldWidget.itemPositionsListener.itemPositions
          .removeListener(_onPositionsChanged);
      widget.itemPositionsListener.itemPositions
          .addListener(_onPositionsChanged);
    }
  }

  void _onPositionsChanged() {
    final positions = widget.itemPositionsListener.itemPositions.value;
    if (positions.isEmpty) {
      _hadPositions = false;
      return;
    }
    // Ignore the initial layout positions; only show on actual movement.
    if (!_hadPositions) {
      _hadPositions = true;
      return;
    }
    if (!_visible && mounted) {
      setState(() => _visible = true);
    }
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.itemPositionsListener.itemPositions
        .removeListener(_onPositionsChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        Positioned(
          right: 2,
          top: 4,
          bottom: 4,
          width: widget.thickness,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: AnimatedOpacity(
                opacity: _visible ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: ValueListenableBuilder<Iterable<ItemPosition>>(
                  valueListenable: widget.itemPositionsListener.itemPositions,
                  builder: (context, positions, _) {
                    final list = positions.toList();
                    if (list.isEmpty) return const SizedBox.shrink();
                    final visibleCount = list.length;
                    final maxTopIndex = widget.itemCount - visibleCount;
                    if (maxTopIndex <= 0) return const SizedBox.shrink();
                    final first = list.reduce(
                      (a, b) => a.index < b.index ? a : b,
                    );
                    final leading =
                        (-first.itemLeadingEdge).clamp(0.0, 1.0).toDouble();
                    final topFraction = ((first.index + leading) / maxTopIndex)
                        .clamp(0.0, 1.0)
                        .toDouble();
                    final visibleFraction = (visibleCount / widget.itemCount)
                        .clamp(0.0, 1.0)
                        .toDouble();

                    return LayoutBuilder(
                      builder: (context, constraints) {
                        final track = constraints.maxHeight;
                        if (track <= 0) return const SizedBox.shrink();
                        final thumb = (track * visibleFraction)
                            .clamp(36.0, track)
                            .toDouble();
                        final top = ((track - thumb) * topFraction)
                            .clamp(0.0, track - thumb)
                            .toDouble();
                        return Stack(
                          children: [
                            Positioned(
                              top: top,
                              left: 0,
                              right: 0,
                              height: thumb,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color:
                                      scheme.onSurface.withValues(alpha: 0.42),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
