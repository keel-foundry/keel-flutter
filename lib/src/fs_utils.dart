import 'dart:io';

import 'package:path/path.dart' as p;

/// A user-facing failure. The CLI prints [message] and exits with [exitCode].
class KeelException implements Exception {
  KeelException(this.message, {this.exitCode = 1});

  final String message;
  final int exitCode;

  @override
  String toString() => message;
}

/// Writes [content] to [path] under [root], creating parent directories.
///
/// Refuses to overwrite an existing file unless [overwrite] is true. Returns
/// whether the file was written.
bool writeFile({
  required String root,
  required String path,
  required String content,
  bool overwrite = false,
  void Function(String line)? log,
}) {
  final file = File(p.join(root, path));
  if (!p.isWithin(root, file.path)) {
    throw KeelException('Refusing to write outside $root: $path');
  }
  if (file.existsSync() && !overwrite) {
    log?.call('  skip (exists): $path');
    return false;
  }
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
  log?.call('  ${overwrite ? 'write' : 'create'}: $path');
  return true;
}

/// Writes every entry of [files] under [root]. Returns the written paths.
List<String> writeFiles({
  required String root,
  required Map<String, String> files,
  bool overwrite = false,
  void Function(String line)? log,
}) {
  final written = <String>[];
  for (final entry in files.entries) {
    final wrote = writeFile(
      root: root,
      path: entry.key,
      content: entry.value,
      overwrite: overwrite,
      log: log,
    );
    if (wrote) written.add(entry.key);
  }
  return written;
}

/// [text] with `\n` line endings. Git on Windows may check files out with
/// `\r\n`.
String withUnixLineEndings(String text) => text.replaceAll('\r\n', '\n');

/// Reads [path] or throws a [KeelException] when it does not exist.
String readOrFail(String path) {
  final file = File(path);
  if (!file.existsSync()) {
    throw KeelException('Required file not found: $path');
  }
  return file.readAsStringSync();
}

/// Inserts [line] among sibling lines that must stay alphabetical.
///
/// [linePattern] matches the existing sibling lines; [sortKeyOf] derives the
/// ordering key of a line. When no sibling exists, [fallbackAnchor] (a marker
/// line such as `// keel:routes`) is used: the line is inserted right before
/// it. Returns the content unchanged when [line] is already present or no
/// anchor is found, so callers can report "wire manually".
String insertAlphabetical({
  required String content,
  required String line,
  required RegExp linePattern,
  String Function(String line)? sortKeyOf,
  String? fallbackAnchor,
}) {
  final trimmedNew = line.trimRight();
  final lines = content.split('\n');
  if (lines.any((l) => l.trim() == trimmedNew.trim())) return content;

  final key = sortKeyOf ?? (String l) => l.trim();
  final matchIndexes = <int>[
    for (var i = 0; i < lines.length; i++)
      if (linePattern.hasMatch(lines[i])) i,
  ];

  if (matchIndexes.isEmpty) {
    if (fallbackAnchor == null) return content;
    final anchorIndex = lines.indexWhere((l) => l.contains(fallbackAnchor));
    if (anchorIndex == -1) return content;
    final indent = RegExp(r'^\s*').firstMatch(lines[anchorIndex])!.group(0)!;
    lines.insert(anchorIndex, '$indent${trimmedNew.trim()}');
    return lines.join('\n');
  }

  final newKey = key(trimmedNew);
  var insertAt = matchIndexes.last + 1;
  for (final index in matchIndexes) {
    if (newKey.compareTo(key(lines[index])) < 0) {
      insertAt = index;
      break;
    }
  }
  final indent =
      RegExp(r'^\s*').firstMatch(lines[matchIndexes.first])!.group(0)!;
  lines.insert(insertAt, '$indent${trimmedNew.trim()}');
  return lines.join('\n');
}

/// Applies [update] to the file at [path] and writes it back when it changed.
///
/// [update] always sees `\n` line endings, and the file keeps the ones it had.
///
/// Returns `true` when the file changed, `false` when it was already wired,
/// and `null` when the anchor was not found (the caller should warn).
bool? editFile({
  required String path,
  required String what,
  required String Function(String content) update,
}) {
  final original = readOrFail(path);
  final content = withUnixLineEndings(original);
  final updated = update(content);
  if (updated != content) {
    File(path).writeAsStringSync(
      original.contains('\r\n') ? updated.replaceAll('\n', '\r\n') : updated,
    );
    return true;
  }
  return content.contains(what) ? false : null;
}
