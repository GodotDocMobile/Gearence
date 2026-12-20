import 'package:material_ui/material_ui.dart';
import 'package:godotclassreference/components/api_member_card.dart';
import 'package:godotclassreference/components/link_text.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';

class ArgumentTable extends StatelessWidget {
  final List<MethodArgument>? arguments;

  const ArgumentTable({Key? key, required this.arguments}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (arguments == null || arguments!.isEmpty) {
      return const SizedBox.shrink();
    }

    final scheme = Theme.of(context).colorScheme;
    final hasDefaults = arguments!.any(
        (a) => a.defaultValue != null && a.defaultValue!.trim().isNotEmpty);

    Widget cell(Widget child) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: child,
        );

    final rows = <TableRow>[
      TableRow(
        children: [
          cell(const ApiSectionLabel('Name')),
          cell(const ApiSectionLabel('Type')),
          if (hasDefaults) cell(const ApiSectionLabel('Default')),
        ],
      ),
      ...arguments!.map((element) {
        return TableRow(
          children: [
            cell(
              Text(
                element.name ?? '',
                style: apiCodeStyle(context,
                    fontSize: 13, fontWeight: FontWeight.w500),
              ),
            ),
            cell(LinkText(text: element.type ?? '')),
            if (hasDefaults)
              cell(
                element.defaultValue == null ||
                        element.defaultValue!.trim().isEmpty
                    ? const SizedBox.shrink()
                    : Text(
                        '= ${element.defaultValue}',
                        style: apiCodeStyle(context,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurfaceVariant),
                      ),
              ),
          ],
        );
      }),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ApiSectionLabel('Parameters'),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Table(
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              border: TableBorder(
                horizontalInside: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
              columnWidths: {
                0: const IntrinsicColumnWidth(),
                1: const IntrinsicColumnWidth(),
                if (hasDefaults) 2: const IntrinsicColumnWidth(),
              },
              children: rows,
            ),
          ),
        ),
      ],
    );
  }
}
