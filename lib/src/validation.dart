import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'fs_utils.dart';

/// The core modules every workspace has. No other package can use their names.
const coreModuleNames = {
  'analytics',
  'common',
  'design_system',
  'feature_flags',
  'navigation',
  'network',
  'observability',
  'tracking',
};

/// Packages that come with the SDK, so no pubspec needs to list them.
const _sdkPackages = {
  'flutter',
  'flutter_driver',
  'flutter_localizations',
  'flutter_test',
  'flutter_web_plugins',
  'integration_test',
  'sky_engine',
};

final _directoryName = RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_.\-]*$');
final _identifier = RegExp(r'^[a-z][a-z0-9_]*$');

/// Normalizes [raw], a directory inside the project, to `/` separators.
///
/// Throws a [KeelException] naming [what] when it is absolute, leaves the
/// project or has characters that are not safe in a path.
String projectDirectory(String raw, {required String what}) {
  final path = raw.trim().replaceAll(r'\', '/').replaceAll(RegExp(r'/+$'), '');
  final segments = path.split('/').where((s) => s != '.').toList();
  if (segments.isEmpty ||
      segments.any((s) => s == '..' || !_directoryName.hasMatch(s))) {
    throw KeelException(
      '$what must be a directory inside the project, such as '
      '"packages/core". Got "$raw".',
    );
  }
  return segments.join('/');
}

/// Whether [snake] can start a file name and a Dart identifier.
bool isIdentifier(String snake) => _identifier.hasMatch(snake);

/// The external packages the workspace at [root] uses, directly or not.
Set<String> externalPackages(String root) {
  final names = <String>{..._sdkPackages};
  final pubspec = File(p.join(root, 'pubspec.yaml'));
  if (pubspec.existsSync()) {
    names.addAll(declaredPackages(pubspec.readAsStringSync()));
  }
  final lock = File(p.join(root, 'pubspec.lock'));
  if (lock.existsSync()) {
    names.addAll(_keysOf(loadYaml(lock.readAsStringSync()), 'packages'));
  }
  return names;
}

/// The packages a [pubspec] lists as dependencies, plus the ones of the SDK.
Set<String> declaredPackages(String pubspec) {
  final yaml = loadYaml(pubspec);
  return {
    ..._sdkPackages,
    ..._keysOf(yaml, 'dependencies'),
    ..._keysOf(yaml, 'dev_dependencies'),
  };
}

Iterable<String> _keysOf(Object? yaml, String section) {
  final entries = yaml is YamlMap ? yaml[section] : null;
  return entries is YamlMap
      ? entries.keys.map((key) => '$key')
      : const <String>[];
}
