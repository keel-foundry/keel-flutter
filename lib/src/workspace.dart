import 'dart:io';

import 'package:path/path.dart' as p;

import 'config.dart';
import 'fs_utils.dart';

/// The result of wiring one file.
enum WiringResult { changed, alreadyWired, anchorNotFound }

/// Prints the outcome of a wiring step in the CLI format.
void reportWiring(
  void Function(String) log,
  String path,
  String what,
  WiringResult result,
) {
  switch (result) {
    case WiringResult.changed:
      log('  wire: $path (+ $what)');
    case WiringResult.alreadyWired:
      log('  ok (already wired): $path');
    case WiringResult.anchorNotFound:
      log('  WARN (anchor not found, wire manually): $path -> $what');
  }
}

WiringResult _apply(String path, String what, String Function(String) update) {
  final changed = editFile(path: path, what: what, update: update);
  return switch (changed) {
    true => WiringResult.changed,
    false => WiringResult.alreadyWired,
    null => WiringResult.anchorNotFound,
  };
}

/// Adds [packagePath] (relative to the root) to the `workspace:` list of the
/// root `pubspec.yaml`, keeping the list alphabetical.
WiringResult addWorkspaceMember(KeelConfig config, String packagePath) {
  final path = p.join(config.root, 'pubspec.yaml');
  return _apply(path, '  - $packagePath', (content) {
    final lines = content.split('\n');
    final start = lines.indexWhere((l) => l.trim() == 'workspace:');
    if (start == -1) return content;

    final entry = RegExp(r'^  - (\S+)\s*$');
    final indexes = <int>[];
    for (var i = start + 1; i < lines.length; i++) {
      if (entry.hasMatch(lines[i])) {
        indexes.add(i);
      } else if (lines[i].trim().isEmpty ||
          lines[i].trimLeft().startsWith('#')) {
        continue;
      } else {
        break;
      }
    }
    if (indexes
        .any((i) => entry.firstMatch(lines[i])!.group(1) == packagePath)) {
      return content;
    }

    var insertAt = indexes.isEmpty ? start + 1 : indexes.last + 1;
    for (final i in indexes) {
      if (packagePath.compareTo(entry.firstMatch(lines[i])!.group(1)!) < 0) {
        insertAt = i;
        break;
      }
    }
    lines.insert(insertAt, '  - $packagePath');
    return lines.join('\n');
  });
}

/// Adds `<name>:` to the `# Internal Dependencies` block of the pubspec at
/// [pubspecPath], keeping the block alphabetical.
WiringResult addInternalDependency(String pubspecPath, String name) {
  return _apply(pubspecPath, '  $name:', (content) {
    if (RegExp('^  $name:\\s*\$', multiLine: true).hasMatch(content)) {
      return content;
    }
    final lines = content.split('\n');
    final start =
        lines.indexWhere((l) => l.contains('# Internal Dependencies'));
    if (start == -1) return content;

    final entry = RegExp(r'^  [a-z_][a-z0-9_]*:\s*$');
    final entries = <int>[];
    for (var i = start + 1; i < lines.length; i++) {
      if (entry.hasMatch(lines[i])) {
        entries.add(i);
      } else if (lines[i].trim().isEmpty ||
          lines[i].trimLeft().startsWith('#')) {
        break;
      }
    }
    var insertAt = entries.isEmpty ? start + 1 : entries.last + 1;
    for (final i in entries) {
      if (name.compareTo(lines[i].trim().replaceAll(':', '')) < 0) {
        insertAt = i;
        break;
      }
    }
    lines.insert(insertAt, '  $name:');
    return lines.join('\n');
  });
}

/// Exports a feature's routes from the navigation package barrel.
WiringResult addRouteExport(KeelConfig config, String snake) {
  final path = p.join(
    config.root,
    config.navigationPath,
    'lib',
    'navigation.dart',
  );
  final line = "export 'routes/$snake/${snake}_routes.dart';";
  return _apply(
    path,
    line,
    (content) => insertAlphabetical(
      content: content,
      line: line,
      linePattern: RegExp(r"^export 'routes/.*_routes\.dart';"),
      fallbackAnchor: '// keel:routes',
    ),
  );
}

/// Registers a feature in the app: import and `FeatureNavigation` entry in
/// `main.dart`.
WiringResult addAppNavigation(KeelConfig config, String snake, String pascal) {
  final path = p.join(config.root, config.app, 'lib', 'main.dart');
  final import =
      "import 'package:$snake/core/navigation/${snake}_navigation.dart';";
  final entry = '${pascal}Navigation(),';
  return _apply(path, entry, (content) {
    var updated = insertAlphabetical(
      content: content,
      line: import,
      linePattern: RegExp(r"^import 'package:.*;"),
    );
    updated = insertAlphabetical(
      content: updated,
      line: entry,
      linePattern: RegExp(r'^\s*[A-Z][A-Za-z0-9]*Navigation\(\),\s*$'),
      fallbackAnchor: '// keel:navigations',
    );
    // An import without its entry would hide that the feature is not wired.
    return updated.contains(entry) ? updated : content;
  });
}

/// A package found in the workspace.
class WorkspacePackage {
  const WorkspacePackage({
    required this.name,
    required this.path,
    required this.kind,
  });

  final String name;

  /// Path relative to the workspace root, with `/` separators.
  final String path;
  final PackageKind kind;
}

enum PackageKind { app, core, feature, other }

/// Finds every package (directory with a `pubspec.yaml`) of the project: the
/// app and everything under the module path.
List<WorkspacePackage> findPackages(KeelConfig config) {
  final result = <WorkspacePackage>[];

  void scan(Directory dir) {
    if (!dir.existsSync()) return;
    for (final entity in dir.listSync(recursive: true, followLinks: false)) {
      if (entity is! File || p.basename(entity.path) != 'pubspec.yaml') {
        continue;
      }
      final parts = p.split(p.relative(entity.path, from: config.root));
      if (parts.any((s) =>
          s == '.dart_tool' || s == 'build' || s == 'ios' || s == 'android')) {
        continue;
      }
      final relative = p.posix.joinAll(p.split(
        p.relative(p.dirname(entity.path), from: config.root),
      ));
      final name = _pubspecName(entity.readAsStringSync());
      if (name == null) continue;
      final kind = relative.startsWith('${config.corePath}/')
          ? PackageKind.core
          : relative.startsWith('${config.featurePath}/')
              ? PackageKind.feature
              : PackageKind.other;
      result.add(WorkspacePackage(name: name, path: relative, kind: kind));
    }
  }

  final appDir = Directory(p.join(config.root, config.app));
  if (File(p.join(appDir.path, 'pubspec.yaml')).existsSync()) {
    result.add(
      WorkspacePackage(
        name: _pubspecName(
              File(p.join(appDir.path, 'pubspec.yaml')).readAsStringSync(),
            ) ??
            config.app,
        path: config.app,
        kind: PackageKind.app,
      ),
    );
  }
  scan(Directory(p.join(config.root, config.modulePath)));
  result.sort((a, b) => a.path.compareTo(b.path));
  return result;
}

String? _pubspecName(String pubspec) =>
    RegExp(r'^name:\s*(\S+)', multiLine: true).firstMatch(pubspec)?.group(1);

/// The `workspace:` entries of the root pubspec.
List<String> readWorkspaceMembers(KeelConfig config) {
  final file = File(p.join(config.root, 'pubspec.yaml'));
  if (!file.existsSync()) return const [];
  final lines = file.readAsLinesSync();
  final start = lines.indexWhere((l) => l.trim() == 'workspace:');
  if (start == -1) return const [];
  final members = <String>[];
  for (var i = start + 1; i < lines.length; i++) {
    final match = RegExp(r'^  - (\S+)\s*$').firstMatch(lines[i]);
    if (match != null) {
      members.add(match.group(1)!);
    } else if (lines[i].trim().isNotEmpty &&
        !lines[i].trimLeft().startsWith('#')) {
      break;
    }
  }
  return members;
}
