import 'package:material_ui/material_ui.dart';
import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';

class ZeroContentHint extends StatelessWidget {
  final ClassContent clsContent;
  final PropertyType propertyType;

  const ZeroContentHint(
      {super.key, required this.clsContent, required this.propertyType});

  String _typeLabel() {
    switch (propertyType) {
      case PropertyType.Method:
        return 'methods';
      case PropertyType.Property:
        return 'properties';
      case PropertyType.Signal:
        return 'signals';
      case PropertyType.Constant:
        return 'constants';
      case PropertyType.Enum:
        return 'enumerations';
      case PropertyType.ThemeItem:
        return 'theme properties';
      case PropertyType.Annotation:
        return 'annotations';
      default:
        return 'items';
    }
  }

  List<String> _ancestorNames() {
    final chain = clsContent.inheritChain;
    if (chain != null && chain.trim().isNotEmpty) {
      final names = RegExp(r'\[([^\]]+)\]')
          .allMatches(chain)
          .map((m) => m.group(1)!.trim())
          .where((name) => name.isNotEmpty)
          .toList();
      if (names.isNotEmpty) return names.toSet().toList();
    }
    final parent = clsContent.inherits;
    if (parent != null && parent.trim().isNotEmpty) return [parent.trim()];
    return [];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final typeName = _typeLabel();
    final ancestors = _ancestorNames();

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline, color: scheme.onSurfaceVariant, size: 40),
            const SizedBox(height: 10),
            Text(
              "No $typeName declared on this class",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: scheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (ancestors.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                "Inherited $typeName may be available on:",
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: ancestors
                    .map((name) => _AncestorChip(
                          name: name,
                          propertyType: propertyType,
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
              Text(
                "Tap an ancestor to open its $typeName tab",
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AncestorChip extends StatelessWidget {
  final String name;
  final PropertyType propertyType;

  const _AncestorChip({required this.name, required this.propertyType});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: () {
        blocs.tapEventBloc.add(
          TapEventArg(
            className: name,
            propertyType: propertyType,
            fieldName: '',
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          name,
          style: TextStyle(
            color: scheme.onPrimaryContainer,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
