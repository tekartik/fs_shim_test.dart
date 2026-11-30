import 'package:flutter/foundation.dart';
import 'package:tekartik_flutter_todo_scenario_app/todo_app.dart';

import 'src/exp1_setups.dart';

/// The fs_shim exp1 app, variant `merged`: what `fileSystemDefault` picks,
/// IndexedDB on the web and the files of the device elsewhere.
Future<void> main() async {
  todoEnsureInitialized();
  await runTodoApp(
    kIsWeb ? exp1FsWebSetup('merged') : await exp1FsIoSetup('merged'),
  );
}
