import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/components/argument_table.dart';
import 'package:godotclassreference/components/link_text.dart';
import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/components/zero_content_hint.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:godotclassreference/components/transient_scrollbar.dart';
import 'package:godotclassreference/components/tap_highlight_mixin.dart';

class ClassAnnotations extends StatefulWidget {
  final ClassContent? clsContent;
  const ClassAnnotations({Key? key, required this.clsContent})
      : super(key: key);

  @override
  State<ClassAnnotations> createState() => _ClassAnnotationsState();
}

class _ClassAnnotationsState extends State<ClassAnnotations>
    with AutomaticKeepAliveClientMixin, TapHighlightMixin<ClassAnnotations> {
  final ItemScrollController _scrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener =
      ItemPositionsListener.create();

  List<Annotation> _annotations = [];
  Map<String, String> _translationCache = {};

  @override
  void initState() {
    super.initState();
    if (_annotations.isEmpty && widget.clsContent != null) {
      _annotations = widget.clsContent!.annotations;
      if (mounted) _prepareData();
    }
  }

  void _prepareData() async {
    if (widget.clsContent!.annotations.isEmpty) return;

    final List<String> translationKeys = [UIInfoKeys.returnKey];

    // Collect descriptions for batch translation
    for (var a in _annotations) {
      if (a.description != null && a.description!.isNotEmpty) {
        translationKeys.add(a.description!);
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
        args.propertyType == PropertyType.Annotation) {
      final index = _annotations.indexWhere((w) => w.name == args.fieldName);
      if (index != -1) {
        highlightItem(_annotations[index].name);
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
    if (_annotations.isEmpty) {
      return ZeroContentHint(
        clsContent: widget.clsContent!,
        propertyType: PropertyType.Annotation,
      );
    }

    return BlocListener<TapEventBloc, TapEventArg>(
      bloc: blocs.tapEventBloc,
      listenWhen: (previous, current) => ModalRoute.of(context)!.isCurrent,
      listener: (context, state) {
        if (state.className == widget.clsContent!.name &&
            state.propertyType == PropertyType.Annotation) {
          scrollTo(state);
          blocs.tapEventBloc.reached();
        }
      },
      child: PositionedTransientScrollbar(
        itemPositionsListener: _itemPositionsListener,
        itemCount: _annotations.length,
        child: ScrollablePositionedList.builder(
          itemCount: _annotations.length,
          itemScrollController: _scrollController,
          itemPositionsListener: _itemPositionsListener,
          itemBuilder: (context, index) => _buildAnnotationTile(
            _annotations[index],
            highlighted: _annotations[index].name == highlightedItemName,
          ),
        ),
      ),
    );
  }

  Widget _buildAnnotationTile(Annotation m, {bool highlighted = false}) {
    final scheme = Theme.of(context).colorScheme;
    final args = m.params ?? [];
    final hasArgs = args.isNotEmpty;
    final rawName = m.name ?? '';
    final displayName = rawName.startsWith('@') ? rawName : '@$rawName';
    final returnType = m.annotationReturn?.type;
    final description = _translationCache[m.description] ?? m.description ?? '';
    final signature =
        '$displayName(${args.map((a) => a.name ?? '').join(', ')})';

    final returnWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('→ ', style: TextStyle(color: scheme.onSurfaceVariant)),
        if (returnType != null &&
            returnType.trim().isNotEmpty &&
            returnType != 'void')
          LinkText(text: returnType)
        else
          Text(
            'void',
            style: apiCodeStyle(context,
                fontSize: 14, fontWeight: FontWeight.w500),
          ),
      ],
    );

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
          if (hasArgs) ArgumentTable(arguments: args),
          if (hasArgs && descriptionWidget != null) const SizedBox(height: 10),
          if (descriptionWidget != null) descriptionWidget,
        ],
      );
    }

    return ApiMemberCard(
      header: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        runSpacing: 4,
        children: [
          Text(signature, style: apiCodeStyle(context, fontSize: 18)),
          returnWidget,
        ],
      ),
      body: body,
      highlighted: highlighted,
    );
  }

  @override
  bool get wantKeepAlive => true;
}
