/// Scenario tool of the fs_shim exp1 app: its variants, one per file
/// system, run by the shared todo scenarios
/// (`tekartik_flutter_todo_scenario`).
library;

import 'package:dev_build/shell.dart';
import 'package:path/path.dart';
import 'package:tekartik_flutter_todo_scenario/todo_scenario.dart';

/// The exp1 folder, found from the current directory or the script.
String get exp1Dir => todoFindDir(join('exp1_app', 'pubspec.yaml'));

const _ioPlatforms = {'android', 'ios', 'macos', 'linux', 'windows'};

TodoVariant _variant(
  String name,
  Set<String> platforms, {
  String? target,
  int? webPort,
  TodoHeldWrite heldWrite = TodoHeldWrite.rolledBack,
  Map<String, TodoHeldWrite> heldWriteByPlatform = const {},
  Set<String> onRequestPlatforms = const {},
}) => TodoVariant(
  name,
  platforms,
  dir: join(exp1Dir, 'exp1_app'),
  target: target,
  // The storage of a browser is per origin (port included): fixed ports.
  webPort: webPort,
  onRequestPlatforms: onRequestPlatforms,
  createArguments: const ['--org', 'com.tekartik.exp1'],
  heldWrite: heldWrite,
  heldWriteByPlatform: heldWriteByPlatform,
);

/// The variants: one app, one entry point per file system.
///
/// A held write (the content of a task written to a file never closed nor
/// flushed) is there after a restart with the files of the device, whose
/// bytes reach the file as they are added, and gone (the default
/// expectation) with the other file systems, which write a file when it is
/// closed.
final exp1Variants = [
  // The files of the device.
  _variant(
    'fs_io',
    _ioPlatforms,
    target: 'lib/main_fs_io.dart',
    heldWrite: TodoHeldWrite.committed,
  ),
  // IndexedDB.
  _variant('fs_web', {'web'}, target: 'lib/main_fs_web.dart', webPort: 8791),
  // The origin private file system.
  _variant('fs_opfs', {'web'}, target: 'lib/main_fs_opfs.dart', webPort: 8792),
  // A file system in a SQLite database.
  _variant(
    'fs_idb_sqflite',
    {..._ioPlatforms, 'web'},
    target: 'lib/main_fs_idb_sqflite.dart',
    webPort: 8793,
    // On the web (sqlite in a worker): when asked, `-v all` leaves it out.
    onRequestPlatforms: const {'web'},
  ),
  // IndexedDB on the web, the files of the device elsewhere.
  _variant(
    'merged',
    {..._ioPlatforms, 'web'},
    webPort: 8794,
    heldWrite: TodoHeldWrite.committed,
    heldWriteByPlatform: const {'web': TodoHeldWrite.rolledBack},
  ),
];

/// The sqflite web binaries (`sqlite3.wasm`, `sqflite_sw.js`) of the app
/// for the web, used by the fs_idb_sqflite variant: the setup rebuilds the
/// worker when the version of sqflite_common_ffi_web changed (a cached copy
/// otherwise).
Future<void> exp1Prepare(TodoVariant variant, String platform) async {
  if (platform == 'web') {
    await Shell(workingDirectory: variant.dir)
        .run('dart run sqflite_common_ffi_web:setup');
  }
}

/// The exp1 scenario tool.
final exp1ScenarioTool = todoScenarioTool(
  variants: exp1Variants,
  prepare: exp1Prepare,
  defaultVariant: 'merged',
);
