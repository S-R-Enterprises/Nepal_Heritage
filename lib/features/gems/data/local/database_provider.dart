import 'dart:io';

import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_database.dart';

/// Shared database file name. Both the foreground app and the Workmanager
/// isolate open this exact file.
const gemDatabaseFileName = 'gems.sqlite';

Future<Directory> gemStorageDirectory() async {
  try {
    final docs = await getApplicationDocumentsDirectory();
    return Directory(p.join(docs.path, 'gems'))..createSync(recursive: true);
  } on Object {
    // Only reachable in a bare Dart isolate where path_provider has no
    // plugin binding. The foreground app always uses the documents dir.
    final dir = Directory(
      p.join(Directory.systemTemp.path, 'nepal_heritage', 'gems'),
    );
    return dir..createSync(recursive: true);
  }
}

Future<String> gemDatabasePath() async {
  final docs = await gemStorageDirectory();
  return p.join(docs.parent.path, gemDatabaseFileName);
}

/// Opens the queue database in WAL mode. WAL lets the app and the background
/// worker read and write at the same time without locking each other out.
Future<AppDatabase> openGemDatabase({String? path}) async {
  final resolved = path ?? await gemDatabasePath();
  final db = AppDatabase(NativeDatabase(File(resolved)));
  await db.customStatement('PRAGMA journal_mode=WAL;');
  await db.customStatement('PRAGMA busy_timeout=5000;');
  return db;
}
