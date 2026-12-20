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
    with AutomaticKeepAliveClientMixin {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  List<EnumDisplayItem> _displayItems = [];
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

    // Render the structure immediately
    if (mounted) {
      setState(() {
        _displayItems = flattened;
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

  void scrollTo(TapEventArg args) {
    if (widget.clsContent.name == args.className &&
        args.propertyType == PropertyType.Enum) {
      final targetFieldName = args.fieldName.split('.').last;

      // 3. Finding index is now a simple list search
      final index = _displayItems.indexWhere((item) =>
          item.type == EnumItemType.member &&
          item.constant?.name == targetFieldName);

      if (index != -1) {
        _scrollController.scrollTo(
          curve: Curves.easeInOutCubic,
          index: index,
          duration: Duration(milliseconds: 500),
        );
      }
    }
  }

  Widget _buildHeader(String name) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Row(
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
      ),
    );
  }

  Widget _buildMember(Constant clsConstant) {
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
        child: ScrollablePositionedList.builder(
          itemCount: _displayItems.length,
          itemScrollController: _scrollController,
          itemPositionsListener: _itemPositionsListener,
          itemBuilder: (context, index) {
            final item = _displayItems[index];
            if (item.type == EnumItemType.header) {
              return _buildHeader(item.enumName!);
            } else {
              return _buildMember(item.constant!);
            }
          },
        ),
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
