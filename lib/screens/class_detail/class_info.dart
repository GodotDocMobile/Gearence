import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';

import 'package:godotclassreference/components/description_text.dart';
import 'package:godotclassreference/components/link_text.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/trim_translate.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:isar_plus/isar_plus.dart';

class ClassInfo extends StatefulWidget {
  final ClassContent? clsContent;

  ClassInfo({Key? key, this.clsContent}) : super(key: key);

  @override
  State<ClassInfo> createState() => _ClassInfoState();
}

class _ClassInfoState extends State<ClassInfo>
    with AutomaticKeepAliveClientMixin {
  Map<String, String> translationCache = {};
  List<String> childClassNames = [];
  bool _showAllInheritedBy = false;

  @override
  void initState() {
    super.initState();
    childClassNames = GetIt.I<Isar>(instanceName: MetadataKeys.docsIsarKey)
        .classContents
        .where()
        .inheritsEqualTo(widget.clsContent!.name)
        .findAll()
        .map((c) => c.name!)
        .toList()
      ..sort();
    if (mounted) _prepareData();
  }

  void _prepareData() async {
    final translateResult = await Future.microtask(() => batchTranslate([
          UIInfoKeys.inherits,
          UIInfoKeys.inheritedBy,
          UIInfoKeys.briefDescription,
          widget.clsContent!.briefDescription ?? "",
          UIInfoKeys.version,
          UIInfoKeys.category,
          UIInfoKeys.description,
          widget.clsContent!.description ?? "",
          UIInfoKeys.demos,
          UIInfoKeys.tutorials
        ]));
    if (!mounted) return;
    setState(() {
      translationCache = translateResult;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final scheme = Theme.of(context).colorScheme;
    final content = widget.clsContent!;
    final briefDescription = translationCache[content.briefDescription] ??
        content.briefDescription ??
        '';
    final description =
        translationCache[content.description] ?? content.description ?? '';
    final demos = content.demos ?? '';
    final tutorials = content.tutorials ?? '';
    final visibleChildren = _showAllInheritedBy
        ? childClassNames
        : childClassNames.take(8).toList();

    Widget sectionLabel(String text) => Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            text,
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.4,
            ),
          ),
        );

    Widget section(String title, Widget child) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sectionLabel(title),
              child,
            ],
          ),
        );

    Widget metaChip(String label, String value) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label,
                  style:
                      TextStyle(color: scheme.onSurfaceVariant, fontSize: 12)),
              const SizedBox(width: 6),
              Text(value,
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      children: [
        if (content.version != null || content.category != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (content.version != null)
                  metaChip(
                      translationCache[UIInfoKeys.version] ??
                          UIInfoKeys.version,
                      content.version!),
                if (content.category != null)
                  metaChip(
                      translationCache[UIInfoKeys.category] ??
                          UIInfoKeys.category,
                      content.category!),
              ],
            ),
          ),
        if (content.inheritChain != null &&
            content.inheritChain!.trim().isNotEmpty)
          section(
            translationCache[UIInfoKeys.inherits] ?? UIInfoKeys.inherits,
            DescriptionText(
              className: content.name!,
              content: content.inheritChain!,
              descriptionUsedBy: DescriptionUsedBy.Inherits,
            ),
          ),
        if (childClassNames.isNotEmpty)
          section(
            "${translationCache[UIInfoKeys.inheritedBy] ?? UIInfoKeys.inheritedBy} (${childClassNames.length})",
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: visibleChildren
                      .map((name) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 5),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: LinkText(text: name),
                          ))
                      .toList(),
                ),
                if (childClassNames.length > 8)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: TextButton(
                      onPressed: () {
                        setState(() {
                          _showAllInheritedBy = !_showAllInheritedBy;
                        });
                      },
                      child: Text(_showAllInheritedBy
                          ? 'Show less'
                          : 'Show all ${childClassNames.length}'),
                    ),
                  ),
              ],
            ),
          ),
        if (briefDescription.trim().isNotEmpty)
          section(
            translationCache[UIInfoKeys.briefDescription] ??
                UIInfoKeys.briefDescription,
            DescriptionText(
              className: content.name!,
              content: briefDescription,
              descriptionUsedBy: DescriptionUsedBy.BriefDescription,
              baseStyle: scaledTextStyle(context).copyWith(
                fontSize: 16,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
            ),
          ),
        if (description.trim().isNotEmpty)
          section(
            translationCache[UIInfoKeys.description] ?? UIInfoKeys.description,
            DescriptionText(
              className: content.name!,
              content: description,
              descriptionUsedBy: DescriptionUsedBy.Description,
            ),
          ),
        if (demos.trim().isNotEmpty)
          section(
            translationCache[UIInfoKeys.demos] ?? UIInfoKeys.demos,
            Text(demos),
          ),
        if (tutorials.trim().isNotEmpty)
          section(
            translationCache[UIInfoKeys.tutorials] ?? UIInfoKeys.tutorials,
            Text(tutorials),
          ),
      ],
    );
  }

  @override
  bool get wantKeepAlive => true;
}
