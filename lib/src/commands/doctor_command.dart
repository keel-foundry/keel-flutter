import 'dart:io';

import 'package:path/path.dart' as p;

import '../config.dart';
import '../fs_utils.dart';
import '../workspace.dart';
import 'base.dart';

/// A problem found by `keel doctor`.
class Finding {
  const Finding(this.rule, this.message);

  final String rule;
  final String message;

  @override
  String toString() => '[$rule] $message';
}

/// `keel doctor`: checks the project against the architecture conventions.
class DoctorCommand extends ProjectCommand {
  DoctorCommand({super.out});

  @override
  String get name => 'doctor';

  @override
  String get description => 'Checks the workspace against the conventions.';

  @override
  Future<int> run() async {
    final List<Finding> findings;
    try {
      findings = runDoctor(config);
    } on KeelException catch (e) {
      out('error: ${e.message}');
      return e.exitCode;
    }
    if (findings.isEmpty) {
      out('No problems found.');
      return 0;
    }
    for (final finding in findings) {
      out('$finding');
    }
    out('');
    out('${findings.length} problem(s) found.');
    return 1;
  }
}

/// Runs every check and returns the findings.
List<Finding> runDoctor(KeelConfig config) {
  final findings = <Finding>[];
  final packages = findPackages(config);
  final members = readWorkspaceMembers(config).toSet();

  // 1. Every package is a workspace member, and every member exists.
  for (final package in packages) {
    if (!members.contains(package.path)) {
      findings.add(
        Finding(
          'workspace',
          '${package.path} is not listed under `workspace:` in pubspec.yaml.',
        ),
      );
    }
  }
  for (final member in members) {
    if (!File(p.join(config.root, member, 'pubspec.yaml')).existsSync()) {
      findings.add(
        Finding('workspace', 'Workspace member "$member" has no pubspec.yaml.'),
      );
    }
  }

  // 2. Every feature is a dependency of the app and has its route exported.
  final appPubspec = File(p.join(config.root, config.app, 'pubspec.yaml'));
  final appText = appPubspec.existsSync() ? appPubspec.readAsStringSync() : '';
  final navBarrel = File(
    p.join(config.root, config.navigationPath, 'lib', 'navigation.dart'),
  );
  final navText = navBarrel.existsSync() ? navBarrel.readAsStringSync() : '';
  final features =
      packages.where((e) => e.kind == PackageKind.feature).toList();
  for (final feature in features) {
    if (!RegExp('^  ${feature.name}:', multiLine: true).hasMatch(appText)) {
      findings.add(
        Finding(
          'wiring',
          'Feature "${feature.name}" is not a dependency of ${config.app}.',
        ),
      );
    }
    if (!navText
        .contains('routes/${feature.name}/${feature.name}_routes.dart')) {
      findings.add(
        Finding(
          'wiring',
          'Routes of "${feature.name}" are not exported by the navigation barrel.',
        ),
      );
    }
    if (!Directory(p.join(config.root, feature.path, 'test')).existsSync()) {
      findings.add(
        Finding('tests', 'Feature "${feature.name}" has no test/ directory.'),
      );
    }
  }

  // 3. A feature is only imported through its navigation or its barrel.
  final featureNames = features.map((e) => e.name).toSet();
  final importPattern = RegExp(
      r'''^\s*(?:import|export)\s+['"]package:([a-z0-9_]+)/([^'"]+)['"]''',
      multiLine: true);
  for (final package in packages) {
    final dirs = [
      Directory(p.join(config.root, package.path, 'lib')),
      Directory(p.join(config.root, package.path, 'test'))
    ];
    for (final dir in dirs) {
      if (!dir.existsSync()) continue;
      for (final file in dir.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        final text = file.readAsStringSync();
        for (final match in importPattern.allMatches(text)) {
          final target = match.group(1)!;
          final subPath = match.group(2)!;
          if (target == package.name || !featureNames.contains(target)) {
            continue;
          }
          final allowed = subPath == '$target.dart' ||
              subPath == 'core/navigation/${target}_navigation.dart';
          if (!allowed) {
            findings.add(
              Finding(
                'feature-imports',
                '${p.relative(file.path, from: config.root)} imports '
                    'package:$target/$subPath. Import a feature only through its '
                    'navigation or its barrel.',
              ),
            );
          }
        }
      }
    }
  }

  // 4. No generated or build output is committed by mistake.
  final gitignore = File(p.join(config.root, '.gitignore'));
  if (gitignore.existsSync() &&
      !gitignore.readAsStringSync().contains('build/')) {
    findings.add(const Finding('git', '.gitignore does not ignore build/.'));
  }

  return findings;
}
