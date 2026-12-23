import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/engine never imports flutter, dart:ui, or dart:io', () {
    final engineDir = Directory('lib/engine');
    expect(engineDir.existsSync(), isTrue);

    final forbiddenPattern = RegExp(
      r'''^\s*(import|export)\s+['"](package:flutter|package:material_ui|dart:ui|dart:io)''',
      multiLine: true,
    );

    final dartFiles = engineDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    expect(dartFiles, isNotEmpty);

    for (final file in dartFiles) {
      final content = file.readAsStringSync();
      final match = forbiddenPattern.firstMatch(content);
      expect(
        match,
        isNull,
        reason: 'Forbidden import in ${file.path}: ${match?.group(0) ?? ''}',
      );
    }
  });
}
