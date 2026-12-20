import 'package:material_ui/material_ui.dart';
import 'package:get_it/get_it.dart';

import 'package:godotclassreference/bloc/blocs.dart';
import 'package:godotclassreference/constants/keys.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';
import 'package:godotclassreference/theme/themes.dart';
import 'package:isar_plus/isar_plus.dart';

class LinkText extends StatelessWidget {
  final String text;

  const LinkText({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    final Isar docIsar = GetIt.I(instanceName: MetadataKeys.docsIsarKey);
    final isClass = docIsar.classContents.where().nameEqualTo(text).count() > 0;
    final scheme = Theme.of(context).colorScheme;
    final textStyle = monoOptionalStyle(
      context,
      baseStyle: TextStyle(
        fontSize: 14,
        color: isClass ? scheme.primary : scheme.onSurface,
      ),
    );
    return isClass
        ? InkWell(
            child: Text(text, style: textStyle),
            onTap: () {
              blocs.tapEventBloc.add(
                TapEventArg(
                  className: text,
                  propertyType: PropertyType.Class,
                  fieldName: '',
                ),
              );
            },
          )
        : Text(text, style: textStyle);
  }
}
