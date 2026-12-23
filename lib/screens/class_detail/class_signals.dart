import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/components/argument_table.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/zero_content_hint.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/components/tap_highlight_mixin.dart';

class ClassSignals extends StatefulWidget {
  final ClassContent? clsContent;

  ClassSignals({Key? key, this.clsContent}) : super(key: key);

  @override
  _ClassSignalsState createState() => _ClassSignalsState();
}

class _ClassSignalsState extends State<ClassSignals>
    with AutomaticKeepAliveClientMixin, TapHighlightMixin<ClassSignals> {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  List<Signal> _signals = [];
  Map<String, String> _translationCache = {};

  @override
  void initState() {
    super.initState();
    if (_signals.isEmpty && widget.clsContent != null) {
      _signals = widget.clsContent!.signals;
      if (mounted) _prepareData();
    }
  }

  void _prepareData() async {
    if (widget.clsContent!.signals.isEmpty) return;

    final List<String> translationKeys = [];

    // Collect signal descriptions for batch translation
    for (var s in _signals) {
      if (s.description != null && s.description!.isNotEmpty) {
        translationKeys.add(s.description!);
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
        args.propertyType == PropertyType.Signal) {
      final index = _signals.indexWhere((w) => w.name == args.fieldName);
      if (index != -1) {
        highlightItem(_signals[index].name);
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
    if (_signals.isEmpty) {
      return ZeroContentHint(
        clsContent: widget.clsContent!,
        propertyType: PropertyType.Signal,
      );
    }

    return BlocListener<TapEventBloc, TapEventArg>(
      bloc: blocs.tapEventBloc,
      listenWhen: (previous, current) => ModalRoute.of(context)!.isCurrent,
      listener: (context, state) {
        if (state.className == widget.clsContent!.name &&
            state.propertyType == PropertyType.Signal) {
          scrollTo(state);
          blocs.tapEventBloc.reached();
        }
      },
      child: PositionedTransientScrollbar(
        itemPositionsListener: _itemPositionsListener,
        itemCount: _signals.length,
        child: ScrollablePositionedList.builder(
          itemCount: _signals.length,
          itemScrollController: _scrollController,
          itemPositionsListener: _itemPositionsListener,
          itemBuilder: (context, index) => _buildSignalTile(
            _signals[index],
            highlighted: _signals[index].name == highlightedItemName,
          ),
        ),
      ),
    );
  }

  Widget _buildSignalTile(Signal s, {bool highlighted = false}) {
    final scheme = Theme.of(context).colorScheme;
    final args = s.arguments ?? [];
    final hasArgs = args.isNotEmpty;
    final description = _translationCache[s.description] ?? s.description ?? '';
    final signature =
        '${s.name ?? ''}(${args.map((a) => a.name ?? '').join(', ')})';

    final descriptionWidget = description.trim().isEmpty
        ? null
        : DescriptionText(
            className: widget.clsContent!.name!,
            content: description,
          );

    Widget? body;
    if (hasArgs || descriptionWidget != null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasArgs)
            ArgumentTable(
              arguments: args
                  .map((e) => MethodArgument()
                    ..index = e.index
                    ..name = e.name
                    ..type = e.type)
                  .toList(),
            ),
          if (hasArgs && descriptionWidget != null) const SizedBox(height: 10),
          if (descriptionWidget != null) descriptionWidget,
        ],
      );
    }

    return ApiMemberCard(
      header: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(signature, style: apiCodeStyle(context, fontSize: 18)),
          ),
          const SizedBox(width: 8),
          ApiBadge(
            'signal',
            backgroundColor: scheme.tertiaryContainer,
            foregroundColor: scheme.onTertiaryContainer,
          ),
        ],
      ),
      body: body,
      highlighted: highlighted,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
