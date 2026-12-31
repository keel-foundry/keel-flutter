import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

import 'fs_utils.dart';

/// The directory that holds `templates/` and `ai/` (the package root).
///
/// Set `KEEL_HOME` to override it, for example when running a checkout.
Directory packageRoot() {
  final override = Platform.environment['KEEL_HOME'];
  if (override != null && override.isNotEmpty) return Directory(override);
  final lib =
      Isolate.resolvePackageUriSync(Uri.parse('package:keel/keel.dart'));
  if (lib == null) {
    throw StateError('Cannot locate the keel package. Set KEEL_HOME.');
  }
  return Directory(p.dirname(p.dirname(lib.toFilePath())));
}

/// Renders a template [source] with [vars].
///
/// Supported syntax:
/// - `{{name}}` is replaced by the variable value (an unknown name is an error).
/// - `{{#if name}}...{{else}}...{{/if}}` and `{{#unless name}}...{{/unless}}`.
///   A variable is truthy when it is `true` or a non-empty string.
///
/// A block tag alone on its line leaves no blank line behind.
String renderTemplate(String source, Map<String, Object> vars) {
  final standalone = RegExp(
    r'^[ \t]*(\{\{(?:#if [^}]+|#unless [^}]+|else|/if|/unless)\}\})[ \t]*\r?\n',
    multiLine: true,
  );
  final text = source.replaceAllMapped(standalone, (m) => m.group(1)!);

  final tag = RegExp(r'\{\{(.+?)\}\}', dotAll: true);
  final out = StringBuffer();
  // Each frame: whether the enclosing content is active, and whether the
  // current branch of this block is active.
  final stack = <({bool parentActive, bool condition, bool inElse})>[];
  var active = true;
  var cursor = 0;

  bool truthy(String name) {
    if (!vars.containsKey(name)) {
      throw FormatException('Unknown template variable "$name"');
    }
    final value = vars[name];
    return value == true || (value is String && value.isNotEmpty);
  }

  for (final match in tag.allMatches(text)) {
    if (active) out.write(text.substring(cursor, match.start));
    cursor = match.end;
    final body = match.group(1)!.trim();

    if (body.startsWith('#if ') || body.startsWith('#unless ')) {
      final negate = body.startsWith('#unless ');
      final name = body.substring(negate ? 8 : 4).trim();
      final condition = truthy(name) != negate;
      stack.add((parentActive: active, condition: condition, inElse: false));
      active = active && condition;
    } else if (body == 'else') {
      final frame = stack.removeLast();
      stack.add(
        (
          parentActive: frame.parentActive,
          condition: frame.condition,
          inElse: true,
        ),
      );
      active = frame.parentActive && !frame.condition;
    } else if (body == '/if' || body == '/unless') {
      active = stack.removeLast().parentActive;
    } else if (active) {
      if (!vars.containsKey(body)) {
        throw FormatException('Unknown template variable "$body"');
      }
      out.write(vars[body]);
    }
  }
  if (stack.isNotEmpty) {
    throw const FormatException('Unclosed block in template');
  }
  if (active) out.write(text.substring(cursor));
  return out.toString();
}

/// Renders `[name]` tokens in a template file path and strips the `.tmpl`
/// suffix. A leading `dot_` becomes `.` so templates can describe dotfiles.
String renderPath(String relativePath, Map<String, Object> vars) {
  var result = relativePath.replaceAllMapped(RegExp(r'\[([a-z_]+)\]'), (m) {
    final value = vars[m.group(1)!];
    if (value == null) {
      throw FormatException('Unknown path variable "${m.group(1)}"');
    }
    return '$value';
  });
  if (result.endsWith('.tmpl')) {
    result = result.substring(0, result.length - 5);
  }
  return result
      .split('/')
      .map((s) => s.startsWith('dot_') ? '.${s.substring(4)}' : s)
      .join('/');
}

/// Loads every file under `templates/<set>` and returns
/// `output relative path -> rendered content`.
Map<String, String> renderTemplateSet(
  String set,
  Map<String, Object> vars, {
  Directory? root,
}) {
  final base =
      Directory(p.join((root ?? packageRoot()).path, 'templates', set));
  if (!base.existsSync()) {
    throw StateError('Template set not found: ${base.path}');
  }
  final result = <String, String>{};
  final files = base.listSync(recursive: true).whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final relative = p.relative(file.path, from: base.path);
    if (p.basename(relative) == '.DS_Store') continue;
    final posix = p.posix.joinAll(p.split(relative));
    result[renderPath(posix, vars)] = renderTemplate(
      withUnixLineEndings(file.readAsStringSync()),
      vars,
    );
  }
  return result;
}
