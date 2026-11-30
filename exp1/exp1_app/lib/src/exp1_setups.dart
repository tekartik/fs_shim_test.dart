import 'package:flutter/foundation.dart';
import 'package:fs_exp1_common/fs_exp1_common.dart';
import 'package:fs_shim/fs_idb.dart' show newFileSystemIdb;
import 'package:fs_shim/fs_opfs_web.dart' show fileSystemOpfsWeb;
import 'package:fs_shim/fs_shim.dart';
import 'package:idb_sqflite/idb_client_sqflite.dart' show getIdbFactorySqflite;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart'
    show DatabaseFactory, databaseFactorySqflitePlugin;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart'
    show databaseFactoryFfiWeb;
import 'package:sqflite_ffi/sqflite_ffi.dart' show sqfliteDatabaseFactoryFfi;
import 'package:tekartik_flutter_todo_scenario_app/todo_app.dart';

/// The directory of the store in the file systems rooted at `/` (the
/// browser ones, the ones in a database).
const _exp1Root = '/exp1';

/// The files of the device (`fileSystemIo`), in the application support
/// directory. Not on the web.
Future<TodoAppSetup> exp1FsIoSetup(String variant) async {
  var dir = await getApplicationSupportDirectory();
  return TodoAppSetup(
    variant: variant,
    implementation: 'fs_shim fileSystemIo (files)',
    store: FsTodoStore(fileSystemIo, join(dir.path, 'fs_io', 'exp1')),
  );
}

/// IndexedDB in the browser (`fileSystemWeb`).
TodoAppSetup exp1FsWebSetup(String variant) => TodoAppSetup(
  variant: variant,
  implementation: 'fs_shim fileSystemWeb (IndexedDB)',
  store: FsTodoStore(fileSystemWeb, _exp1Root),
);

/// The origin private file system of the browser (`fileSystemOpfsWeb`).
TodoAppSetup exp1FsOpfsSetup(String variant) => TodoAppSetup(
  variant: variant,
  implementation: 'fs_shim fileSystemOpfsWeb (OPFS)',
  store: FsTodoStore(fileSystemOpfsWeb, _exp1Root),
);

/// A file system in a SQLite database (`newFileSystemIdb` on idb_sqflite):
/// the sqflite plugin on Android, iOS and macOS, sqflite_ffi on Linux and
/// Windows, sqflite_common_ffi_web (wasm in a shared worker) on the web.
Future<TodoAppSetup> exp1FsIdbSqfliteSetup(String variant) async {
  DatabaseFactory factory;
  String on;
  if (kIsWeb) {
    factory = databaseFactoryFfiWeb;
    on = 'sqflite_common_ffi_web (wasm, worker)';
  } else {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        factory = databaseFactorySqflitePlugin;
        on = 'the sqflite plugin';
      case TargetPlatform.linux:
      case TargetPlatform.windows:
      case TargetPlatform.fuchsia:
        // The default databases path of sqflite_ffi is in the current
        // directory.
        factory = sqfliteDatabaseFactoryFfi;
        var supportDir = await getApplicationSupportDirectory();
        await factory.setDatabasesPath(join(supportDir.path, 'fs_idb_sqflite'));
        on = 'sqflite_ffi (sqlite3 bundled)';
    }
  }
  return TodoAppSetup(
    variant: variant,
    implementation: 'fs_shim on idb_sqflite on $on',
    store: FsTodoStore(
      newFileSystemIdb(getIdbFactorySqflite(factory), 'exp1_fs.db'),
      _exp1Root,
    ),
  );
}
