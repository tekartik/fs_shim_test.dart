import 'package:tekartik_flutter_todo_scenario_app/todo_app.dart';

import 'src/exp1_setups.dart';

/// The fs_shim exp1 app, variant `fs_io`: the files of the device (Android, iOS, macOS, Linux, Windows).
Future<void> main() async {
  todoEnsureInitialized();
  await runTodoApp(await exp1FsIoSetup('fs_io'));
}
