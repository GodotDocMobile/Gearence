import 'package:material_ui/material_ui.dart';
import 'package:godotclassreference/theme/themes.dart';

TextStyle apiCodeStyle(
  BuildContext context, {
  double fontSize = 16,
  FontWeight fontWeight = FontWeight.w600,
  Color? color,
}) {
  final fallback = TextStyle(
    fontSize: fontSize,
    fontWeight: fontWeight,
    color: color ?? Theme.of(context).colorScheme.onSurface,
  );
  return monoOptionalStyle(context, baseStyle: fallback);
}

class ApiSectionLabel extends StatelessWidget {
  final String text;

  const ApiSectionLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.6,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class ApiBadge extends StatelessWidget {
  final String text;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const ApiBadge(
    this.text, {
    super.key,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor ?? scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: foregroundColor ?? scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class ApiMemberCard extends StatelessWidget {
  final Widget header;
  final Widget? body;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final bool highlighted;

  const ApiMemberCard({
    super.key,
    required this.header,
    this.body,
    this.margin = const EdgeInsets.fromLTRB(12, 4, 12, 8),
    this.padding = const EdgeInsets.fromLTRB(14, 12, 14, 12),
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final highlightFill = Color.alphaBlend(
      scheme.primary.withValues(alpha: 0.12),
      scheme.surface,
    );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: highlighted ? highlightFill : scheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: highlighted ? scheme.primary : scheme.outlineVariant,
          width: highlighted ? 2 : 1,
        ),
        boxShadow: highlighted
            ? [
                BoxShadow(
                  color: scheme.primary.withValues(alpha: 0.22),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          if (body != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: body!,
            ),
        ],
      ),
    );
  }
}
