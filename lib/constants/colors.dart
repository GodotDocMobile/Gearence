import 'package:material_ui/material_ui.dart';
import 'package:godotclassreference/isar/schema/class_content.dart';

Color hexToColor(String hexString, {String alphaChannel = 'FF'}) {
  return Color(int.parse(hexString.replaceFirst('#', '0x$alphaChannel')));
}

// Node tag colors for light mode.
final Map<classNodeType, Color> tagColor = {
  classNodeType.D2: const Color(0xFFD6E8FA),
  classNodeType.D3: const Color(0xFFFAD9D9),
  classNodeType.Control: const Color(0xFFD7F0E0),
  classNodeType.VisualScript: const Color(0xFFE9E2F8),
  classNodeType.VisualShader: const Color(0xFFF8E9D2),
  classNodeType.Other: const Color(0xFFE4EAF0),
  classNodeType.None: const Color(0xFFE4EAF0),
};

// Node tag text colors for light mode.
final Map<classNodeType, Color> tagTextColor = {
  classNodeType.D2: const Color(0xFF124B77),
  classNodeType.D3: const Color(0xFF7A2626),
  classNodeType.Control: const Color(0xFF175A36),
  classNodeType.VisualScript: const Color(0xFF4D357C),
  classNodeType.VisualShader: const Color(0xFF6B4715),
  classNodeType.Other: const Color(0xFF3A4A5A),
  classNodeType.None: const Color(0xFF3A4A5A),
};

// Node tag colors for dark mode.
final Map<classNodeType, Color> tagColorDark = {
  classNodeType.D2: const Color(0xFF234560),
  classNodeType.D3: const Color(0xFF5C2A2A),
  classNodeType.Control: const Color(0xFF244C37),
  classNodeType.VisualScript: const Color(0xFF3E3058),
  classNodeType.VisualShader: const Color(0xFF57401F),
  classNodeType.Other: const Color(0xFF2E3A46),
  classNodeType.None: const Color(0xFF2E3A46),
};

// Node tag text colors for dark mode.
final Map<classNodeType, Color> tagTextColorDark = {
  classNodeType.D2: const Color(0xFFD4E9FC),
  classNodeType.D3: const Color(0xFFFADADA),
  classNodeType.Control: const Color(0xFFD6F1E0),
  classNodeType.VisualScript: const Color(0xFFEAE3FA),
  classNodeType.VisualShader: const Color(0xFFFAEAD4),
  classNodeType.Other: const Color(0xFFDEE7F0),
  classNodeType.None: const Color(0xFFDEE7F0),
};
