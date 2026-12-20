import 'package:material_ui/material_ui.dart';
import 'package:godotclassreference/constants/colors.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';

import 'package:godotclassreference/theme/themes.dart';

class NodeTag extends StatelessWidget {
  final ClassContent? classContent;

  const NodeTag({Key? key, this.classContent}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nodeType = classContent!.nodeType;
    final background =
        (isDark ? tagColorDark : tagColor)[nodeType] ?? Colors.blueGrey;
    final foreground =
        (isDark ? tagTextColorDark : tagTextColor)[nodeType] ?? Colors.white;

    return MediaQuery(
      data: nonScaledMediaQueryData(context),
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minWidth: 50, minHeight: 22),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: foreground.withValues(alpha: 0.16),
              width: 1,
            ),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              tagName[nodeType] ?? 'Node',
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                height: 1.1,
                letterSpacing: 0.2,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
