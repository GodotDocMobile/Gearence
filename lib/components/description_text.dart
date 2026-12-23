import 'package:bbob_dart/bbob_dart.dart' as bbob;
import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';

import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/components/bbob_code_text.dart';
import 'package:godotclassreference/components/bbob_code_text_multi_lang.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/helpers/semantic_helpers.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:godotclassreference/constants/colors.dart';
import 'package:godotclassreference/isar/manager/class_repository.dart';
import 'package:isar_plus/isar_plus.dart';

enum DescriptionUsedBy {
  Inherits,
  ChildClasses,
  BriefDescription,
  Description,
  Normal
}

class DescriptionText extends StatefulWidget {
  final String className;
  final String content;
  final DescriptionUsedBy descriptionUsedBy;
  final TextStyle? baseStyle;

  const DescriptionText({
    super.key,
    required this.className,
    required this.content,
    this.descriptionUsedBy = DescriptionUsedBy.Normal,
    this.baseStyle,
  });

  @override
  State<DescriptionText> createState() => _DescriptionTextState();
}

class _DescriptionTextState extends State<DescriptionText> {
  late List<bbob.Node> _parsed;

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(covariant DescriptionText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.content != widget.content) {
      _parse();
    }
  }

  void _parse() {
    _parsed = bbob.parse(widget.content, openTag: '[', closeTag: ']');
  }

  (List<InlineSpan>, String) _render(
      BuildContext context, String hintText, List<bbob.Node> parsed) {
    final docIsar = GetIt.I<Isar>(instanceName: MetadataKeys.docsIsarKey);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBody = widget.baseStyle ?? scaledTextStyle(context);
    final List<InlineSpan> rtn = [];

    parsed.forEach((element) {
      if (element.runtimeType == bbob.Text) {
        if (element.textContent == '\n') {
          rtn.add(const TextSpan(text: '\n\n'));
        } else {
          rtn.add(TextSpan(text: element.textContent));
        }
      } else {
        final e = element as bbob.Element;
        final tag = e.tag.split(' ').first;
        final name = e.tag.split(' ').last;
        switch (tag) {
          case 'method':
          case 'member':
          case 'signal':
          case 'enum':
          case 'annotation':
          case 'constant':
            hintText = "$hintText $name";
            rtn.add(WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Semantics(
                label: name,
                child: InkWell(
                  child: Text(
                    name + (tag == 'method' ? '()' : ''),
                    style: monoOptionalStyle(
                      context,
                      baseStyle: baseBody.copyWith(
                        fontSize: (baseBody.fontSize ?? 14) - 2,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  onTap: () {
                    final linkClassName = name.contains('.')
                        ? name.split('.').first
                        : widget.className;
                    final fieldName =
                        name.contains('.') ? name.split('.').last : name;
                    final args = TapEventArg(
                      propertyType: ClassRepository.resolvePropertyType(
                        linkClassName,
                        linkTypeFromString(tag),
                        fieldName,
                      ),
                      className: linkClassName,
                      fieldName: fieldName,
                    );
                    blocs.tapEventBloc.add(args);
                  },
                ),
              ),
            ));
            break;
          case 'b':
            rtn.add(TextSpan(
              text: e.textContent,
              style: baseBody.copyWith(fontWeight: FontWeight.bold),
            ));
            break;
          case 'i':
            rtn.add(TextSpan(
              text: e.textContent,
              style: baseBody.copyWith(fontStyle: FontStyle.italic),
            ));
            break;
          case 'center':
            rtn.add(TextSpan(text: e.textContent));
            break;
          case 'br':
            rtn.add(const TextSpan(text: '\n'));
            break;
          case 'u':
            rtn.add(TextSpan(
              text: e.textContent,
              style: baseBody.copyWith(decoration: TextDecoration.underline),
            ));
            break;
          case 's':
            rtn.add(TextSpan(
              text: e.textContent,
              style: baseBody.copyWith(decoration: TextDecoration.lineThrough),
            ));
            break;
          case 'url':
            if (e.attributes.isNotEmpty) {
              rtn.add(TextSpan(text: e.textContent));
            } else {
              rtn.add(TextSpan(text: e.textContent));
            }
            break;
          case 'param':
            rtn.add(WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  name,
                  style: monoOptionalStyle(
                    context,
                    baseStyle: baseBody.copyWith(
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ));
            break;
          case 'code':
            rtn.add(WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  e.textContent,
                  style: monoTextStyle(
                    context,
                    baseStyle: baseBody.copyWith(
                      fontSize: 12,
                      height: 1.2,
                    ),
                  ),
                ),
              ),
            ));
            break;
          case 'codeblock':
            rtn.add(WidgetSpan(
              child: BBOBCodeText(
                bbobNode: e,
              ),
            ));
            break;
          case 'codeblocks':
            rtn.add(WidgetSpan(
              child: BBOBCodeTextMultiLang(
                bbobElement: e,
              ),
            ));
            break;
          case 'kbd':
            rtn.add(WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.secondaryContainer,
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  e.textContent,
                  style: monoTextStyle(
                    context,
                    baseStyle: baseBody.copyWith(
                      fontSize: 11.5,
                      height: 1.2,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              ),
            ));
            break;
          case 'color':
            Color color;
            switch (e.attributes.keys.first) {
              case 'aqua':
                color = hexToColor('#00FFFF');
                break;
              case 'black':
                color = hexToColor('#000000');
                break;
              case 'blue':
                color = hexToColor('#0000FF');
                break;
              case 'fuchsia':
                color = hexToColor('#FF00FF');
                break;
              case 'gray':
              case 'grey':
                color = hexToColor('#808080');
                break;
              case 'green':
                color = hexToColor('#008000');
                break;
              case 'lime':
                color = hexToColor('#00FF00');
                break;
              case 'maroon':
                color = hexToColor('#800000');
                break;
              case 'navy':
                color = hexToColor('#000080');
                break;
              case 'olive':
                color = hexToColor('#808000');
                break;
              case 'purple':
                color = hexToColor('#800080');
                break;
              case 'red':
                color = hexToColor('#FF0000');
                break;
              case 'silver':
                color = hexToColor('#C0C0C0');
                break;
              case 'teal':
                color = hexToColor('#008008');
                break;
              case 'white':
                color = hexToColor('#FFFFFF');
                break;
              case 'yellow':
                color = hexToColor('#FFFF00');
                break;
              default:
                color = Color.fromARGB(1, 0, 0, 0);
                break;
            }
            if (isDark && color == const Color(0xFF000000)) {
              color = const Color(0xFFFFFFFF);
            } else if (!isDark && color == const Color(0xFFFFFFFF)) {
              color = const Color(0xFF000000);
            }
            rtn.add(TextSpan(
              text: e.textContent,
              style: baseBody.copyWith(color: color),
            ));
            break;
          default:
            if (docIsar.classContents.where().nameEqualTo(e.tag).count() > 0) {
              hintText = "$hintText ${getSpacedClassName(e.tag)}";
              rtn.add(WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: Semantics(
                  label: "class ${getSpacedClassName(e.tag)}",
                  child: InkWell(
                    child: ExcludeSemantics(
                      child: Text(
                        e.tag,
                        style: monoOptionalStyle(
                          context,
                          baseStyle: baseBody.copyWith(
                            fontSize: (baseBody.fontSize ?? 14) - 2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                    onTap: () {
                      final args = TapEventArg(
                        propertyType: PropertyType.Class,
                        className: tag,
                        fieldName: '',
                      );
                      blocs.tapEventBloc.add(args);
                    },
                  ),
                ),
              ));
            }
            break;
        }
      }
    });
    return (rtn, hintText);
  }

  @override
  Widget build(BuildContext context) {
    String hintText = '';
    switch (widget.descriptionUsedBy) {
      case DescriptionUsedBy.Inherits:
        hintText = "inherit chain: $hintText";
        break;
      case DescriptionUsedBy.ChildClasses:
        hintText = "child classes: $hintText";
        break;
      case DescriptionUsedBy.BriefDescription:
        hintText = "brief description: $hintText";
        break;
      case DescriptionUsedBy.Description:
        hintText = "description: $hintText";
        break;
      case DescriptionUsedBy.Normal:
        break;
    }

    final result = _render(context, hintText, _parsed);
    final rendered = result.$1;
    hintText = result.$2;

    return Semantics(
      label: hintText,
      child: Text.rich(
        TextSpan(
          style: widget.baseStyle ?? scaledTextStyle(context),
          children: rendered,
        ),
        textScaler: MediaQuery.textScalerOf(context),
      ),
    );
  }
}
