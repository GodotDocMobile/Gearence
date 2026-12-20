import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:isar_plus/isar_plus.dart';
import 'package:path/path.dart' as p;

Future<Isar> openIsarSafe({
  required List<IsarGeneratedSchema> schemas,
  required String directory,
  String name = 'default',
  bool inspector = false,
  Future<void> Function()? onRecoveryNeeded,
}) async {
  try {
    // 1. Attempt to open normally
    return Isar.open(
      schemas: schemas,
      directory: directory,
      name: name,
      inspector: inspector,
    );
  } catch (e) {
    // 2. Log the failure and recover by removing the stale database.
    debugPrint('Isar open failed, likely a version mismatch: $e');

    // 3. Define the file paths ([name].isar and [name].isar.lock).
    final dbFile = File(p.join(directory, '$name.isar'));
    final lockFile = File(p.join(directory, '$name.isar.lock'));

    // 4. Delete the corrupted/old files
    if (dbFile.existsSync()) {
      await dbFile.delete();
      debugPrint('Deleted old .isar file');
    }
    if (lockFile.existsSync()) {
      await lockFile.delete();
      debugPrint('Deleted old .lock file');
    }

    // 5. Trigger the optional recovery callback.
    if (onRecoveryNeeded != null) {
      debugPrint('Executing recovery callback...');
      await onRecoveryNeeded();
    }

    // 6. Try opening again with a fresh database.
    return Isar.open(
      schemas: schemas,
      directory: directory,
      name: name,
      inspector: inspector,
    );
  }
}
