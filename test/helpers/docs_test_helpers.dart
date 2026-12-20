import 'dart:convert';
import 'dart:io';

import 'package:isar_plus/isar_plus.dart';

bool _isarInitialized = false;

/// Initializes the native Isar library bundled by `isar_plus_flutter_libs`.
///
/// Returns `false` when the native library cannot be located for the current
/// platform (tests should then be skipped).
Future<bool> ensureTestIsarInitialized() async {
  if (_isarInitialized) return true;
  final packageConfigFile = File('.dart_tool/package_config.json');
  if (!packageConfigFile.existsSync()) return false;
  final packageConfig =
      jsonDecode(packageConfigFile.readAsStringSync()) as Map<String, dynamic>;
  final packages = packageConfig['packages'] as List<dynamic>;
  final isarPackage = packages.cast<Map<String, dynamic>>().where(
        (pkg) => pkg['name'] == 'isar_plus_flutter_libs',
      );
  if (isarPackage.isEmpty) return false;
  final rootUri = packageConfigFile.parent.uri
      .resolveUri(Uri.parse(isarPackage.first['rootUri'] as String));
  final rootPath = rootUri.toFilePath();
  final sep = Platform.pathSeparator;
  final root = rootPath.endsWith(sep) ? rootPath : '$rootPath$sep';
  String? libraryPath;
  if (Platform.isLinux) {
    libraryPath = '${root}linux${sep}libisar_plus.so';
  } else if (Platform.isWindows) {
    libraryPath = '${root}windows${sep}isar_plus.dll';
  }
  if (libraryPath == null || !File(libraryPath).existsSync()) return false;
  await Isar.initialize(libraryPath);
  _isarInitialized = true;
  return true;
}

bool docsAssetsAvailable() {
  if (!File('assets/config.json').existsSync()) return false;
  return File('assets/godot_4_8.isar').existsSync();
}
