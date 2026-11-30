# exp1: one todo app, every fs_shim file system

A small todo app (lists and their tasks) stored as json files through
[fs_shim](https://pub.dev/packages/fs_shim), run on every file system, with
a scenario tool checking it end to end: hot reload, hot restart and restart
with a write in progress, and two tabs of one browser.

The app, its UI and the scenarios are shared with the other storage
experiments (`tekartik_flutter_todo_scenario_app` and
`tekartik_flutter_todo_scenario` in
[app_build.dart](https://github.com/tekartik/app_build.dart)); this folder
holds what is specific to fs_shim.

## Layout

| Package | Content |
|---|---|
| [exp1_common](exp1_common) | `FsTodoStore`: the todo store on a `FileSystem`, the same code for every file system |
| [exp1_app](exp1_app) | the Flutter app, one entry point per file system |
| [exp1_support](exp1_support) | the variants and the scenario tool |

| Variant | Entry point | File system | Platforms |
|---|---|---|---|
| `fs_io` | `lib/main_fs_io.dart` | `fileSystemIo`, the files of the device | Android, iOS, macOS, Linux, Windows |
| `fs_web` | `lib/main_fs_web.dart` | `fileSystemWeb` (IndexedDB) | web |
| `fs_opfs` | `lib/main_fs_opfs.dart` | `fileSystemOpfsWeb` (origin private file system) | web |
| `fs_idb_sqflite` | `lib/main_fs_idb_sqflite.dart` | `newFileSystemIdb` on idb_sqflite: a file system in a SQLite database (the sqflite plugin, sqflite_ffi or sqflite_common_ffi_web) | all |
| `merged` | `lib/main.dart` | what `fileSystemDefault` picks: IndexedDB on the web, the files of the device elsewhere | all |

## Files

([fs_todo_store.dart](exp1_common/lib/src/fs_todo_store.dart))

```text
<root>/meta.json                    {"lastId": 7}
<root>/lists/<list id>.json         {"name": ..., "created": ...}
<root>/tasks/<list id>/<id>.json    {"title": ..., "done": ..., "created": ...}
```

The store only uses the `FileSystem` it is given (`fs.directory`,
`dir.file`, `fs.path`): directories created recursively, a directory
listed, files written whole with `flush: true`, a directory deleted with its
content when a list is deleted. A file system has no transaction: a file
that is not valid json, a write that did not complete, is skipped.

## Run the app

Platform folders are not checked in:

```bash
cd exp1_app
flutter create --org com.tekartik.exp1 --platforms linux,web .
# web, fs_idb_sqflite variant: SQLite wasm binary and the sqflite worker
dart run sqflite_common_ffi_web:setup
flutter run -d linux -t lib/main_fs_io.dart
```

The scenario tool does both for you. The lists page menu has two dev
actions: *Reset demo data* and *Hold a write*, which writes the whole
content of a task to a file that is never closed nor flushed.

## Scenario tool

```bash
cd exp1_support
# variants, scenarios and connected devices
dart run tool/scenario_run.dart --list
# all scenarios of the merged variant on the host desktop
dart run tool/scenario_run.dart
# every variant of a device, but fs_idb_sqflite in a browser (on request
# there)
dart run tool/scenario_run.dart -v all -d chrome
# SQLite in Chrome, when asked
dart run tool/scenario_run.dart -v fs_idb_sqflite -d chrome
# two windows of one Chrome, on the desktop to watch them
dart run tool/scenario_run.dart -v fs_web -d chrome -s two-tabs --chrome visible
```

The scenarios (`crud`, `hot-reload`, `hot-restart`, `restart`, `two-tabs`)
and the options are described in
[tekartik_flutter_todo_scenario](https://github.com/tekartik/app_build.dart/tree/main/packages/flutter_todo_scenario).
Each web variant has its fixed port (8791 to 8794): the storage of a browser
is per origin, port included.

## Results

2026-11-30, Flutter 3.50.1 stable, Linux desktop and Chrome 157: every
scenario passes with every variant (12 runs on Linux, 20 in Chrome).

| Variant | A held write, after a restart | Note |
|---|---|---|
| `fs_io` | the file is there, whole | |
| `fs_web` | nothing | |
| `fs_opfs` | nothing | |
| `fs_idb_sqflite` | nothing | its scenarios take 2 to 3 times longer than with `fs_io` on Linux; on the web: on request |
| `merged` | as `fs_io` elsewhere, as `fs_web` on the web | |

- **A file never closed**: with the files of the device, the bytes reach
  the file as they are added (the task is listed after a restart); the
  other file systems write a file when it is closed, nothing is left of
  it. Close a file (or `writeAsString(flush: true)`) before counting on
  its content.
- **No store stays locked**: after a hot restart or a restart with a file
  left open, every variant reads and writes again.
- **Two tabs**: `fs_web`, `fs_opfs` and `fs_idb_sqflite` read the files
  written by the other tab; no file system tells a tab of a change, the
  tabs tell each other (a `BroadcastChannel` of the app).
- **fs_idb_sqflite on the web** (SQLite wasm in a worker) passes
  everything without being worth every run: `-v all` leaves it out in a
  browser, `-v fs_idb_sqflite -d chrome` runs it.
