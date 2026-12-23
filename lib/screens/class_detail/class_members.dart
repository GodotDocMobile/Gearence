import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:godotclassreference/components/link_text.dart';
import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/zero_content_hint.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/components/tap_highlight_mixin.dart';

class ClassMembers extends StatefulWidget {
  final ClassContent? clsContent;

  ClassMembers({Key? key, this.clsContent}) : super(key: key);

  @override
  _ClassMembersState createState() => _ClassMembersState();
}

class _ClassMembersState extends State<ClassMembers>
    with AutomaticKeepAliveClientMixin, TapHighlightMixin<ClassMembers> {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  List<Member> _members = [];
  Map<String, String> _translationCache = {};

  // Reusable strings to avoid redundant context.translate calls
  String _setterLabel = UIInfoKeys.setterKey;
  String _getterLabel = UIInfoKeys.getterKey;

  @override
  void initState() {
    super.initState();
    _members = widget.clsContent!.members;
    if (mounted) _prepareData();
  }

  void _prepareData() async {
    if (widget.clsContent!.members.isEmpty) return;

    final List<String> translationKeys = [
      UIInfoKeys.setterKey,
      UIInfoKeys.getterKey
    ];

    // 1. Collect all keys for batch translation
    for (var m in _members) {
      if (m.memberText != null) {
        translationKeys.add(m.memberText!);
      }
    }

    final translateResult =
        await Future.microtask(() => batchTranslate(translationKeys));
    setState(() {
      _translationCache = translateResult;
      // Cache static labels
      _setterLabel =
          _translationCache[UIInfoKeys.setterKey] ?? UIInfoKeys.setterKey;
      _getterLabel =
          _translationCache[UIInfoKeys.getterKey] ?? UIInfoKeys.getterKey;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (blocs.tapEventBloc.state.fieldName.isNotEmpty) {
        scrollTo(blocs.tapEventBloc.state);
        blocs.tapEventBloc.reached();
      }
    });
  }

  void scrollTo(TapEventArg args) {
    if (widget.clsContent?.name == args.className &&
        args.propertyType == PropertyType.Property) {
      final index = _members.indexWhere((w) => w.name == args.fieldName);
      if (index != -1) {
        highlightItem(_members[index].name);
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
    if (_members.isEmpty) {
      return ZeroContentHint(
        clsContent: widget.clsContent!,
        propertyType: PropertyType.Property,
      );
    }

    return BlocListener<TapEventBloc, TapEventArg>(
      bloc: blocs.tapEventBloc,
      listenWhen: (previous, current) => ModalRoute.of(context)!.isCurrent,
      listener: (context, state) {
        if (state.className == widget.clsContent!.name &&
            state.propertyType == PropertyType.Property) {
          scrollTo(state);
          blocs.tapEventBloc.reached();
        }
      },
      child: PositionedTransientScrollbar(
        itemPositionsListener: _itemPositionsListener,
        itemCount: _members.length,
        child: ScrollablePositionedList.builder(
          itemCount: _members.length,
          itemScrollController: _scrollController,
          itemPositionsListener: _itemPositionsListener,
          itemBuilder: (context, index) => _buildMemberTile(
            _members[index],
            highlighted: _members[index].name == highlightedItemName,
          ),
        ),
      ),
    );
  }

  Widget _buildMemberTile(Member m, {bool highlighted = false}) {
    final scheme = Theme.of(context).colorScheme;
    final getter = m.getter;
    final setter = m.setter;
    final description = _translationCache[m.memberText] ?? m.memberText ?? '';

    final badges = <Widget>[
      if (getter != null && getter.isNotEmpty)
        ApiBadge(
          _getterLabel,
          backgroundColor: scheme.primaryContainer,
          foregroundColor: scheme.onPrimaryContainer,
        ),
      if (setter != null && setter.isNotEmpty)
        ApiBadge(
          _setterLabel,
          backgroundColor: scheme.tertiaryContainer,
          foregroundColor: scheme.onTertiaryContainer,
        ),
    ];

    final bodyChildren = <Widget>[
      if (getter != null && getter.isNotEmpty)
        Text(
          '$getter()',
          style:
              apiCodeStyle(context, fontSize: 14, fontWeight: FontWeight.w500),
        ),
      if (getter != null &&
          getter.isNotEmpty &&
          setter != null &&
          setter.isNotEmpty)
        const SizedBox(height: 4),
      if (setter != null && setter.isNotEmpty)
        Text(
          '$setter(value)',
          style:
              apiCodeStyle(context, fontSize: 14, fontWeight: FontWeight.w500),
        ),
      if (((getter != null && getter.isNotEmpty) ||
              (setter != null && setter.isNotEmpty)) &&
          description.trim().isNotEmpty)
        const SizedBox(height: 10),
      if (description.trim().isNotEmpty)
        DescriptionText(
          className: widget.clsContent!.name!,
          content: description,
        ),
    ];

    return ApiMemberCard(
      header: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 2,
              runSpacing: 4,
              children: [
                Text('${m.name ?? ''}: ',
                    style: apiCodeStyle(context, fontSize: 18)),
                LinkText(text: m.type ?? ''),
              ],
            ),
          ),
          if (badges.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Wrap(spacing: 4, children: badges),
            ),
        ],
      ),
      body: bodyChildren.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bodyChildren,
            ),
      highlighted: highlighted,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
