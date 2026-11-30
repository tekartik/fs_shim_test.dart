import 'package:tekartik_flutter_todo_scenario_app/todo_app.dart';

import 'src/exp1_setups.dart';

/// The fs_shim exp1 app, variant `fs_opfs`: the origin private file system (web).
Future<void> main() async {
  todoEnsureInitialized();
  await runTodoApp(exp1FsOpfsSetup('fs_opfs'));
}
