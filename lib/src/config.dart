import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'fs_utils.dart';
import 'validation.dart';

/// The name of the project configuration file, at the workspace root.
const configFileName = 'keel.yaml';

/// The version of Keel that this checkout implements.
const keelVersion = '0.1.0';

/// Project settings stored in `keel.yaml`.
class KeelConfig {
  const KeelConfig({
    required this.root,
    required this.app,
    this.org = 'com.example',
    this.modulePath = 'module',
    this.dsPrefix = 'Ds',
    this.aiTools = const [],
    this.version = keelVersion,
  });

  /// Absolute path of the workspace root (where `keel.yaml` lives).
  final String root;

  /// Directory and package name of the main app.
  final String app;

  /// Reverse-DNS organization used when creating platform folders.
  final String org;

  /// Directory that holds `core/` and `feature/`, relative to [root].
  final String modulePath;

  /// Class prefix of design system components and tokens (`Ds` -> `DsButton`).
  final String dsPrefix;

  /// AI tools the playbooks were installed for.
  final List<String> aiTools;

  /// The Keel version that last wrote this file.
  final String version;

  String get corePath => p.posix.join(modulePath, 'core');
  String get featurePath => p.posix.join(modulePath, 'feature');
  String get designSystemPath => p.posix.join(corePath, 'design_system');
  String get navigationPath => p.posix.join(corePath, 'navigation');

  KeelConfig copyWith({List<String>? aiTools}) => KeelConfig(
        root: root,
        app: app,
        org: org,
        modulePath: modulePath,
        dsPrefix: dsPrefix,
        aiTools: aiTools ?? this.aiTools,
        version: keelVersion,
      );

  /// Serializes to the `keel.yaml` format.
  String toYaml() => '''
# Keel project configuration. Commit this file.
# Docs: https://github.com/keel-foundry/keel-flutter
keel: $version

# Directory and package name of the main app.
app: $app

# Reverse-DNS organization used when creating platform folders.
org: $org

# Directory that holds core/ and feature/ modules.
module_path: $modulePath

# Prefix of design system classes (Ds -> DsButton, DsColors).
ds_prefix: $dsPrefix

# AI tools the playbooks are installed for (see: keel ai install).
ai_tools: [${aiTools.join(', ')}]
''';

  void save() => File(p.join(root, configFileName)).writeAsStringSync(toYaml());

  /// Reads `keel.yaml` from [root].
  static KeelConfig load(String root) {
    final file = File(p.join(root, configFileName));
    if (!file.existsSync()) {
      throw KeelException('$configFileName not found in $root');
    }
    final yaml = loadYaml(file.readAsStringSync());
    if (yaml is! YamlMap || yaml['app'] is! String) {
      throw KeelException('$configFileName must define "app".');
    }
    return KeelConfig(
      root: root,
      app: yaml['app'] as String,
      org: (yaml['org'] as String?) ?? 'com.example',
      modulePath: projectDirectory(
        (yaml['module_path'] as String?) ?? 'module',
        what: 'module_path in $configFileName',
      ),
      dsPrefix: (yaml['ds_prefix'] as String?) ?? 'Ds',
      aiTools: [
        for (final tool in (yaml['ai_tools'] as YamlList?) ?? const []) '$tool',
      ],
      version: (yaml['keel'] as Object?)?.toString() ?? keelVersion,
    );
  }

  /// Finds the project root by walking up from [from] to the nearest
  /// `keel.yaml`, then loads it.
  static KeelConfig discover({String? from}) {
    var dir = Directory(from ?? Directory.current.path).absolute;
    while (true) {
      if (File(p.join(dir.path, configFileName)).existsSync()) {
        return load(dir.path);
      }
      final parent = dir.parent;
      if (parent.path == dir.path) {
        throw KeelException(
          'No $configFileName found. Run this command inside a Keel project, '
          'or create one with `keel init <app_name>`.',
        );
      }
      dir = parent;
    }
  }
}
