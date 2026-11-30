import 'dart:async';
import 'dart:convert';

import 'package:fs_shim/fs_shim.dart';
import 'package:tekartik_flutter_todo_scenario_app/todo_store.dart';

/// The todo lists and their tasks as json files in a directory of a
/// fs_shim file system:
///
/// ```text
/// <root>/meta.json                    {"lastId": 7}
/// <root>/lists/<list id>.json         {"name": ..., "created": ...}
/// <root>/tasks/<list id>/<id>.json    {"title": ..., "done": ..., "created": ...}
/// ```
///
/// The same code runs on every implementation, only the [fs] changes: the
/// files of the device (io), IndexedDB or OPFS in the browser, SQLite
/// through idb_sqflite.
///
/// A file system has no transaction: a file that is not valid json (a write
/// in progress when the app stopped) is skipped.
class FsTodoStore implements TodoStore {
  /// The file system of the variant.
  final FileSystem fs;

  /// The directory of the store.
  final String root;

  var _open = false;

  // Kept open on purpose (holdWrite).
  final _heldSinks = <StreamSink<List<int>>>[];

  /// Todo store in the directory [root] of [fs].
  FsTodoStore(this.fs, this.root);

  Directory get _rootDir => fs.directory(root);
  Directory get _listsDir => _rootDir.directory('lists');
  Directory get _tasksDir => _rootDir.directory('tasks');
  File get _metaFile => _rootDir.file('meta.json');
  File _listFile(int id) => _listsDir.file('$id.json');
  Directory _listTasksDir(int listId) => _tasksDir.directory('$listId');

  @override
  String get path => '${fs.name}:$root';

  @override
  bool get isOpen => _open;

  @override
  Stream<void>? get externalChanges => null;

  /// Every read goes to the file system: nothing to load.
  @override
  Future<void> reload() async {}

  void _checkOpen() {
    if (!_open) {
      throw StateError('$root not open');
    }
  }

  @override
  Future<bool> open() async {
    var created = !await _metaFile.exists();
    if (created) {
      await _listsDir.create(recursive: true);
      await _tasksDir.create(recursive: true);
      await _writeJson(_metaFile, {'lastId': 0});
    }
    _open = true;
    return created;
  }

  @override
  Future<void> close() async {
    _open = false;
  }

  @override
  Future<void> delete() async {
    await close();
    if (await _rootDir.exists()) {
      await _rootDir.delete(recursive: true);
    }
  }

  Future<void> _writeJson(File file, Map<String, Object?> value) =>
      file.writeAsString(jsonEncode(value), flush: true);

  /// The json map of [file], null when it is missing or not valid json.
  Future<Map<String, Object?>?> _readJson(File file) async {
    try {
      var decoded = jsonDecode(await file.readAsString());
      if (decoded is Map) {
        return decoded.cast<String, Object?>();
      }
    } on FormatException catch (_) {
      // A write that did not complete.
    } on FileSystemException catch (_) {
      // Gone meanwhile.
    }
    return null;
  }

  /// The ids are not reused: the last one is kept in the meta file.
  Future<int> _nextId() async {
    var id = ((await _readJson(_metaFile))?['lastId'] as int? ?? 0) + 1;
    await _writeJson(_metaFile, {'lastId': id});
    return id;
  }

  /// The ids of the `<id>.json` files of [dir], sorted.
  Future<List<int>> _ids(Directory dir) async {
    if (!await dir.exists()) {
      return [];
    }
    var ids = <int>[];
    await for (var entity in dir.list()) {
      var name = fs.path.basename(entity.path);
      if (name.endsWith('.json')) {
        var id = int.tryParse(name.substring(0, name.length - 5));
        if (id != null) {
          ids.add(id);
        }
      }
    }
    return ids..sort();
  }

  Future<TodoList?> _list(int id) async {
    var value = await _readJson(_listFile(id));
    if (value == null) {
      return null;
    }
    var tasks = await getTasks(id);
    return TodoList(
      id: id,
      name: value['name'] as String,
      taskCount: tasks.length,
      doneCount: tasks.where((task) => task.done).length,
    );
  }

  @override
  Future<List<TodoList>> getLists() async {
    _checkOpen();
    var lists = <TodoList>[];
    for (var id in await _ids(_listsDir)) {
      var list = await _list(id);
      if (list != null) {
        lists.add(list);
      }
    }
    return lists..sort((a, b) => a.name.compareTo(b.name));
  }

  @override
  Future<TodoList?> getList(int id) async {
    _checkOpen();
    return _list(id);
  }

  /// The tasks of a list in id order, the order they were added.
  @override
  Future<List<Task>> getTasks(int listId) async {
    _checkOpen();
    var dir = _listTasksDir(listId);
    var tasks = <Task>[];
    for (var id in await _ids(dir)) {
      var value = await _readJson(dir.file('$id.json'));
      if (value != null) {
        tasks.add(
          Task(
            id: id,
            listId: listId,
            title: value['title'] as String,
            done: value['done'] == true,
          ),
        );
      }
    }
    return tasks;
  }

  @override
  Future<int> addList(String name) async {
    _checkOpen();
    var id = await _nextId();
    await _writeJson(_listFile(id), {
      'name': name,
      'created': DateTime.now().millisecondsSinceEpoch,
    });
    await _listTasksDir(id).create(recursive: true);
    return id;
  }

  /// The file of the list, then the directory of its tasks.
  @override
  Future<void> deleteList(int id) async {
    _checkOpen();
    var file = _listFile(id);
    if (await file.exists()) {
      await file.delete();
    }
    var dir = _listTasksDir(id);
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  Map<String, Object?> _taskValue(String title) => {
    'title': title,
    'done': false,
    'created': DateTime.now().millisecondsSinceEpoch,
  };

  Future<File> _newTaskFile(int listId) async {
    var dir = _listTasksDir(listId);
    await dir.create(recursive: true);
    return dir.file('${await _nextId()}.json');
  }

  @override
  Future<int> addTask(int listId, String title) async {
    _checkOpen();
    var file = await _newTaskFile(listId);
    await _writeJson(file, _taskValue(title));
    return int.parse(fs.path.basenameWithoutExtension(file.path));
  }

  /// The file of the task [id], looked for in the directory of each list.
  Future<File?> _taskFile(int id) async {
    if (!await _tasksDir.exists()) {
      return null;
    }
    await for (var entity in _tasksDir.list()) {
      var file = fs.directory(entity.path).file('$id.json');
      if (await file.exists()) {
        return file;
      }
    }
    return null;
  }

  @override
  Future<void> setTaskDone(int id, bool done) async {
    _checkOpen();
    var file = await _taskFile(id);
    var value = file == null ? null : await _readJson(file);
    if (file != null && value != null) {
      await _writeJson(file, {...value, 'done': done});
    }
  }

  @override
  Future<void> deleteTask(int id) async {
    _checkOpen();
    await (await _taskFile(id))?.delete();
  }

  /// The whole content of the task is written to a file that is never
  /// closed nor flushed: with the files of the device the bytes may already
  /// be there, with a file system writing on close nothing is.
  @override
  Future<void> holdWrite(int listId) async {
    _checkOpen();
    var file = await _newTaskFile(listId);
    var sink = file.openWrite();
    sink.add(utf8.encode(jsonEncode(_taskValue(todoHeldTaskTitle))));
    _heldSinks.add(sink);
  }
}
