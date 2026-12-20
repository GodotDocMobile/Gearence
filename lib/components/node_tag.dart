import 'package:flutter/material.dart';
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
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(5),
          ),
          width: 50,
          height: 20,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: background,
              borderRadius:
                  BorderRadius.circular(4), // Slightly sharper fits Godot style
            ),
            child: Text(
              tagName[nodeType] ?? 'Node',
              style: TextStyle(
                color: foreground,
                fontSize: 12, // Reduced slightly to feel less "cramped"
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
