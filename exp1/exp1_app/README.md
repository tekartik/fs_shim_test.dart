# exp1_app

The fs_shim exp1 todo app: one Flutter app, one entry point per file system
(`lib/main_fs_io.dart`, `lib/main_fs_web.dart`, `lib/main_fs_opfs.dart`,
`lib/main_fs_idb_sqflite.dart`, and `lib/main.dart` for the merged variant).

The UI comes from `tekartik_flutter_todo_scenario_app`, the store from
[exp1_common](../exp1_common). See the [exp1 README](../README.md) to run it
and its scenarios. Platform folders are generated (`flutter create`), not
checked in.
