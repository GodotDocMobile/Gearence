import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:godotclassreference/components/link_text.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/zero_content_hint.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/components/tap_highlight_mixin.dart';

class ClassThemeItems extends StatefulWidget {
  final ClassContent? clsContent;

  ClassThemeItems({Key? key, this.clsContent}) : super(key: key);

  @override
  _ClassThemeItemsState createState() => _ClassThemeItemsState();
}

class _ClassThemeItemsState extends State<ClassThemeItems>
    with AutomaticKeepAliveClientMixin, TapHighlightMixin<ClassThemeItems> {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  List<ThemeItem> _themeItems = [];
  Map<String, String> _translationCache = {};

  @override
  void initState() {
    super.initState();
    if (_themeItems.isEmpty && widget.clsContent != null) {
      _themeItems = widget.clsContent!.themeItems;
      if (mounted) _prepareData();
    }
  }

  void _prepareData() async {
    final List<String> translationKeys = [];

    // 1. Collect descriptions for batch translation
    for (var t in _themeItems) {
      if (t.description != null && t.description!.isNotEmpty) {
        translationKeys.add(t.description!);
      }
    }

    final translateResult =
        await Future.microtask(() => batchTranslate(translationKeys));
    setState(() {
      _translationCache = translateResult;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (blocs.tapEventBloc.state.fieldName.isNotEmpty) {
        try {
          scrollTo(blocs.tapEventBloc.state);
        } catch (_) {}
        blocs.tapEventBloc.reached();
      }
    });
  }

  void scrollTo(TapEventArg args) {
    if (widget.clsContent?.name == args.className &&
        args.propertyType == PropertyType.ThemeItem) {
      final index = _themeItems.indexWhere((w) => w.name == args.fieldName);
      if (index != -1) {
        highlightItem(_themeItems[index].name);
        _scrollController.scrollTo(
          curve: Curves.easeInOutCubic,
          index: index,
          duration: const Duration(milliseconds: 500),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_themeItems.isEmpty) {
      return ZeroContentHint(
        clsContent: widget.clsContent!,
        propertyType: PropertyType.ThemeItem,
      );
    }

    return BlocListener<TapEventBloc, TapEventArg>(
      bloc: blocs.tapEventBloc,
      listenWhen: (previous, current) => ModalRoute.of(context)!.isCurrent,
      listener: (context, state) {
        if (state.className == widget.clsContent!.name &&
            state.propertyType == PropertyType.ThemeItem) {
          scrollTo(state);
          blocs.tapEventBloc.reached();
        }
      },
      child: PositionedTransientScrollbar(
        itemPositionsListener: _itemPositionsListener,
        itemCount: _themeItems.length,
        child: ScrollablePositionedList.builder(
          itemCount: _themeItems.length,
          itemScrollController: _scrollController,
          itemPositionsListener: _itemPositionsListener,
          itemBuilder: (context, index) => _buildThemeItemTile(
            _themeItems[index],
            highlighted: _themeItems[index].name == highlightedItemName,
          ),
        ),
      ),
    );
  }

  Widget _buildThemeItemTile(ThemeItem t, {bool highlighted = false}) {
    final description = _translationCache[t.description] ?? t.description ?? '';
    final descriptionWidget = description.trim().isEmpty
        ? null
        : DescriptionText(
            className: widget.clsContent!.name!,
            content: description,
          );

    return ApiMemberCard(
      header: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 2,
        runSpacing: 4,
        children: [
          Text('${t.name ?? ''}: ', style: apiCodeStyle(context, fontSize: 18)),
          LinkText(text: t.type ?? ''),
        ],
      ),
      body: descriptionWidget,
      highlighted: highlighted,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
