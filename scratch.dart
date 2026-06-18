// File description: Scratch file used for quick Dart or Flutter experiments during development. It is
// separate from the production app flow and helps verify small ideas before moving them
// into the main codebase.

import 'dart:io';

void main() {
  final dir = Directory('C:\\USER\\Desktop\\flutter_app\\HowManyCals\\lib');
  final files = dir.listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'));

  for (final file in files) {
    String content = file.readAsStringSync();
    bool changed = false;

    // Fix .withOpacity(x) -> .withValues(alpha: x)
    final opacityRegex = RegExp(r'\.withOpacity\((.*?)\)');
    if (opacityRegex.hasMatch(content)) {
      content = content.replaceAllMapped(opacityRegex, (match) => '.withValues(alpha: ${match.group(1)})');
      changed = true;
    }

    // Fix background: in ColorScheme in main.dart
    if (file.path.endsWith('main.dart')) {
      if (content.contains('background:  AppColors.surfaceAlt,')) {
        content = content.replaceAll('background:  AppColors.surfaceAlt,', '');
        changed = true;
      }
    }

    // Fix onPopInvoked in main_shell.dart
    if (file.path.endsWith('main_shell.dart')) {
      if (content.contains('onPopInvoked: (didPop) {')) {
        content = content.replaceAll('onPopInvoked: (didPop) {', 'onPopInvokedWithResult: (didPop, _) {');
        changed = true;
      }
    }

    // Fix unnecessary_underscores (e.g. _)
    final underscoreRegex = RegExp(r'_\s*,\s*__');
    if (underscoreRegex.hasMatch(content)) {
      content = content.replaceAll(underscoreRegex, '_, _');
      changed = true;
    }
    
    final underscoreRegex2 = RegExp(r'builder:\s*\(\s*_\s*,\s*__\s*\)');
    if (underscoreRegex2.hasMatch(content)) {
      content = content.replaceAll(underscoreRegex2, 'builder: (_, _)');
      changed = true;
    }
    
    // Any remaining `__` or `___` parameters.
    final underscoreRegex3 = RegExp(r'\(\s*_\s*,\s*__\s*,\s*___\s*\)');
    if (underscoreRegex3.hasMatch(content)) {
      content = content.replaceAll(underscoreRegex3, '(_, _, _)');
      changed = true;
    }

    if (changed) {
      file.writeAsStringSync(content);
      //print('Updated ${file.path}');
    }
  }
}
