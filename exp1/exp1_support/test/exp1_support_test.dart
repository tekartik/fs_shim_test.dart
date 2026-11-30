import 'dart:io';

import 'package:fs_exp1_support/fs_exp1_support.dart';
import 'package:path/path.dart';
import 'package:test/test.dart';

void main() {
  test('variants', () {
    expect(exp1Variants.map((variant) => variant.name), [
      'fs_io',
      'fs_web',
      'fs_opfs',
      'fs_idb_sqflite',
      'merged',
    ]);
    for (var variant in exp1Variants) {
      expect(basename(variant.dir), 'exp1_app');
      // Each entry point exists.
      expect(
        File(join(variant.dir, variant.target ?? 'lib/main.dart')).existsSync(),
        isTrue,
        reason: variant.name,
      );
    }
    // sqlite on the web: on request.
    expect(exp1ScenarioTool.selectVariants('all', 'web').map((v) => v.name), [
      'fs_web',
      'fs_opfs',
      'merged',
    ]);
    expect(
      exp1ScenarioTool.selectVariants('fs_idb_sqflite', 'web').single.webPort,
      8793,
    );
    expect(exp1ScenarioTool.selectVariants('all', 'linux').map((v) => v.name), [
      'fs_io',
      'fs_idb_sqflite',
      'merged',
    ]);
    expect(exp1ScenarioTool.parser.parse([]).option('variant'), 'merged');
  });
}
