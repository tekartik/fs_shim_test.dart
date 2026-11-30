import 'package:tekartik_flutter_todo_scenario_app/todo_app.dart';

import 'src/exp1_setups.dart';

/// The fs_shim exp1 app, variant `fs_idb_sqflite`: a file system in a SQLite database, on every platform.
Future<void> main() async {
  todoEnsureInitialized();
  await runTodoApp(await exp1FsIdbSqfliteSetup('fs_idb_sqflite'));
}
