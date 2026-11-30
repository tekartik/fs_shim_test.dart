import 'dart:io' as io;

import 'package:fs_exp1_common/fs_exp1_common.dart';
import 'package:fs_shim/fs_memory.dart';
import 'package:fs_shim/fs_shim.dart';
import 'package:path/path.dart';
import 'package:tekartik_flutter_todo_scenario/todo_store_test.dart';
import 'package:test/test.dart';

void main() {
  group('memory', () {
    var fs = newFileSystemMemory();
    todoStoreTests(() => FsTodoStore(fs, '/exp1'));
  });

  group('io', () {
    var root = join(io.Directory.systemTemp.path, 'fs_exp1_common_test');
    todoStoreTests(() => FsTodoStore(fileSystemIo, root));
  });

  test('a file that is not json is skipped', () async {
    var fs = newFileSystemMemory();
    var store = FsTodoStore(fs, '/exp1');
    expect(store.path, 'idb:/exp1');
    await store.open();
    var listId = await store.addList('List');
    await store.addTask(listId, 'Task');
    // A write that did not complete.
    await fs
        .file('/exp1/tasks/$listId/99.json')
        .writeAsString('{"title": "Cut');
    await fs.file('/exp1/lists/98.json').writeAsString('');

    expect((await store.getLists()).map((list) => '$list'), [
      'List (1 tasks, 0 done)',
    ]);
    expect((await store.getTasks(listId)).map((task) => '$task'), ['Task']);
    await store.close();
  });
}
