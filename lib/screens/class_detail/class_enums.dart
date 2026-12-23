import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:material_ui/material_ui.dart';

import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/zero_content_hint.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/components/tap_highlight_mixin.dart';

// 1. Helper class to represent a flat row in the ListView
enum EnumItemType { header, member }

class EnumDisplayItem {
  final EnumItemType type;
  final String? enumName; // For headers
  final Constant? constant; // For members
  final bool isLastInGroup; // For drawing correct dividers

  EnumDisplayItem.header(this.enumName)
      : type = EnumItemType.header,
        constant = null,
        isLastInGroup = false;
  EnumDisplayItem.member(this.constant, {this.isLastInGroup = false})
      : type = EnumItemType.member,
        enumName = null;
}

class ClassEnums extends StatefulWidget {
  final ClassContent clsContent;

  ClassEnums({Key? key, required this.clsContent}) : super(key: key);

  @override
  _ClassEnumsState createState() => _ClassEnumsState();
}

class _ClassEnumsState extends State<ClassEnums>
    with AutomaticKeepAliveClientMixin, TapHighlightMixin<ClassEnums> {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  List<EnumDisplayItem> _displayItems = [];
  List<int> _itemHeaderIndex = [];
  Map<String, String> _translationCache = {};

  @override
  void initState() {
    super.initState();
    if (mounted) _prepareData();
  }

  void _prepareData() async {
    if (widget.clsContent.constants.isEmpty) return;

    final Map<String, List<Constant>> groups = {};
    final List<EnumDisplayItem> flattened = [];
    final List<String> translationKeys = [];

    // Stage 1: Structural Processing (Grouping & Sorting)
    for (var c in widget.clsContent.constants) {
      final enumName = c.enumValue;
      if (enumName != null && enumName.isNotEmpty) {
        groups.putIfAbsent(enumName, () => []).add(c);
        if (c.constantText != null) translationKeys.add(c.constantText!);
      }
    }
    if (groups.isEmpty) return;

    final sortedEnumNames = groups.keys.toList()..sort();
    for (var enumName in sortedEnumNames) {
      final members = groups[enumName]!;
      members.sort((a, b) {
        final ai = int.tryParse(a.value ?? '');
        final bi = int.tryParse(b.value ?? '');
        if (ai != null && bi != null) return ai.compareTo(bi);
        return (a.value ?? '').compareTo(b.value ?? '');
      });
      flattened.add(EnumDisplayItem.header(enumName));
      for (int i = 0; i < members.length; i++) {
        flattened.add(EnumDisplayItem.member(members[i],
            isLastInGroup: i == members.length - 1));
      }
    }

    final headerIndexByItem = <int>[];
    var currentHeaderIndex = 0;
    for (var i = 0; i < flattened.length; i++) {
      if (flattened[i].type == EnumItemType.header) {
        currentHeaderIndex = i;
      }
      headerIndexByItem.add(currentHeaderIndex);
    }

    // Render the structure immediately
    if (mounted) {
      setState(() {
        _displayItems = flattened;
        _itemHeaderIndex = headerIndexByItem;
      });
    }

    // Stage 2: Heavy Lifting (Translations)
    // On your hardware, calling this via compute() or ensuring it's async is key
    final results =
        await Future.microtask(() => batchTranslate(translationKeys));

    if (mounted) {
      setState(() {
        _translationCache = results;
      });

      // Final Stage: Handle pending scrolls now that list is built
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (blocs.tapEventBloc.state.fieldName.isNotEmpty) {
          scrollTo(blocs.tapEventBloc.state);
          // Note: Only call reached() if the scroll actually happened
        }
      });
    }
  }

  double _pinnedHeaderHeight(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    // Padding (8 + 8) plus the enum badge/text row height.
    return 16.0 + 18.0 * 1.35 * textScale;
  }

  void scrollTo(TapEventArg args) {
    if (widget.clsContent.name == args.className &&
        args.propertyType == PropertyType.Enum) {
      final targetFieldName = args.fieldName.split('.').last;

      // Find the enum member, or fall back to the enum group header.
      var index = _displayItems.indexWhere((item) =>
          item.type == EnumItemType.member &&
          item.constant?.name == targetFieldName);
      if (index == -1) {
        index = _displayItems.indexWhere((item) =>
            item.type == EnumItemType.header &&
            item.enumName == targetFieldName);
      }

      if (index != -1) {
        if (_displayItems[index].type == EnumItemType.member) {
          highlightItem(_displayItems[index].constant?.name ?? targetFieldName);
        }
        final viewportHeight =
            context.size?.height ?? MediaQuery.sizeOf(context).height;
        final topInset = _pinnedHeaderHeight(context) + 16.0;
        final alignment = viewportHeight > 0
            ? (topInset / viewportHeight).clamp(0.0, 0.5).toDouble()
            : 0.0;
        _scrollController.scrollTo(
          curve: Curves.easeInOutCubic,
          index: index,
          alignment: _displayItems[index].type == EnumItemType.header
              ? 0.0
              : alignment,
          duration: Duration(milliseconds: 500),
        );
      }
    }
  }

  Widget _buildHeaderRow(String name) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        ApiBadge(
          'enum',
          backgroundColor: scheme.secondaryContainer,
          foregroundColor: scheme.onSecondaryContainer,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(name, style: apiCodeStyle(context, fontSize: 18)),
        ),
      ],
    );
  }

  Widget _buildHeader(String name) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: _buildHeaderRow(name),
    );
  }

  Widget _buildStickyHeaderOverlay(
    BuildContext context,
    Iterable<ItemPosition> positions,
    double viewportHeight,
  ) {
    if (positions.isEmpty || _displayItems.isEmpty || viewportHeight <= 0) {
      return const SizedBox.shrink();
    }
    final posList = positions.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    ItemPosition? firstVisible;
    for (final p in posList) {
      if (p.index < _itemHeaderIndex.length && p.itemTrailingEdge > 0) {
        firstVisible = p;
        break;
      }
    }
    if (firstVisible == null) return const SizedBox.shrink();

    final firstIndex = firstVisible.index;
    final headerIndex = _itemHeaderIndex[firstIndex];
    final headerItem = _displayItems[headerIndex];
    if (headerItem.type != EnumItemType.header) {
      return const SizedBox.shrink();
    }

    // While the original header is at the top, the list renders it directly.
    final headerAtTop =
        firstIndex == headerIndex && firstVisible.itemLeadingEdge >= 0;
    if (headerAtTop) return const SizedBox.shrink();

    // Find the next group's header and slide the pinned header out as it
    // approaches the top, so the new header visually pushes it away.
    ItemPosition? nextHeaderPos;
    for (final p in posList) {
      if (p.index > headerIndex &&
          p.index < _displayItems.length &&
          _displayItems[p.index].type == EnumItemType.header) {
        if (nextHeaderPos == null || p.index < nextHeaderPos.index) {
          nextHeaderPos = p;
        }
      }
    }

    double pushProgress = 0;
    if (nextHeaderPos != null) {
      final nextTopPx = nextHeaderPos.itemLeadingEdge * viewportHeight;
      final pinnedHeight = _pinnedHeaderHeight(context);
      if (nextTopPx < pinnedHeight) {
        pushProgress =
            ((pinnedHeight - nextTopPx) / pinnedHeight).clamp(0.0, 1.0);
      }
    }
    if (pushProgress >= 1.0) return const SizedBox.shrink();

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: FractionalTranslation(
        translation: Offset(0, -pushProgress),
        child: _buildPinnedHeader(headerItem.enumName!),
      ),
    );
  }

  Widget _buildPinnedHeader(String name) {
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Material(
        color: scheme.surfaceContainerLowest,
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: _buildHeaderRow(name),
        ),
      ),
    );
  }

  Widget _buildMember(Constant clsConstant, {bool highlighted = false}) {
    final scheme = Theme.of(context).colorScheme;
    final value = clsConstant.value?.toString() ?? '';
    final description = _translationCache[clsConstant.constantText] ??
        clsConstant.constantText ??
        '';
    final descriptionWidget = description.trim().isEmpty
        ? null
        : DescriptionText(
            className: widget.clsContent.name!,
            content: description,
          );

    return ApiMemberCard(
      header: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              clsConstant.name ?? '',
              style: apiCodeStyle(context,
                  fontSize: 16, fontWeight: FontWeight.w600),
            ),
          ),
          if (value.isNotEmpty) ...[
            const SizedBox(width: 8),
            ApiBadge(
              value,
              backgroundColor: scheme.surfaceContainerHighest,
              foregroundColor: scheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
      body: descriptionWidget,
      highlighted: highlighted,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_displayItems.isEmpty) {
      return ZeroContentHint(
        clsContent: widget.clsContent,
        propertyType: PropertyType.Enum,
      );
    }

    return BlocListener<TapEventBloc, TapEventArg>(
      bloc: blocs.tapEventBloc,
      listenWhen: (previous, current) => ModalRoute.of(context)!.isCurrent,
      listener: (context, state) {
        if (state.className == widget.clsContent.name &&
            state.propertyType == PropertyType.Enum) {
          scrollTo(state);
          blocs.tapEventBloc.reached();
        }
      },
      child: PositionedTransientScrollbar(
        itemPositionsListener: _itemPositionsListener,
        itemCount: _displayItems.length,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final viewportHeight = constraints.maxHeight;
            return Stack(
              fit: StackFit.expand,
              children: [
                ScrollablePositionedList.builder(
                  padding: const EdgeInsets.only(top: 6, bottom: 24),
                  itemCount: _displayItems.length,
                  itemScrollController: _scrollController,
                  itemPositionsListener: _itemPositionsListener,
                  itemBuilder: (context, index) {
                    final item = _displayItems[index];
                    if (item.type == EnumItemType.header) {
                      return _buildHeader(item.enumName!);
                    } else {
                      return _buildMember(
                        item.constant!,
                        highlighted: item.constant!.name == highlightedItemName,
                      );
                    }
                  },
                ),
                ValueListenableBuilder<Iterable<ItemPosition>>(
                  valueListenable: _itemPositionsListener.itemPositions,
                  builder: (context, positions, _) => _buildStickyHeaderOverlay(
                    context,
                    positions,
                    viewportHeight,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
