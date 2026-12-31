import 'dart:io';

import 'package:path/path.dart' as p;

import '../dart_format.dart';
import '../fs_utils.dart';
import '../naming.dart';
import '../template.dart';
import '../validation.dart';
import '../workspace.dart';
import 'base.dart';

/// `keel core <name>`: a simple module without screens.
class CoreCommand extends ProjectCommand {
  CoreCommand({super.out}) {
    argParser.addOption(
      'path',
      help: 'Package path relative to the project root.',
      valueHelp: '<module_path>/core/<name>',
    );
  }

  @override
  String get name => 'core';

  @override
  String get description =>
      'Creates a core module or library (no screen skeleton).';

  @override
  String get invocation => 'keel core <name> [--path <dir>]';

  @override
  Future<int> run() => guard(() async {
        final raw = requireName('module name');
        final snake = toSnakeCase(raw);
        if (!isValidPackageName(snake)) {
          throw KeelException('"$raw" is not a valid package name ("$snake").');
        }
        final path = argResults!['path'] as String?;
        final packagePath = path == null
            ? p.posix.join(config.corePath, snake)
            : projectDirectory(path, what: '--path');
        if (Directory(p.join(config.root, packagePath)).existsSync()) {
          throw KeelException('Package already exists: $packagePath.');
        }
        if (findPackages(config).any((e) => e.name == snake)) {
          throw KeelException('A package named "$snake" already exists.');
        }
        if (externalPackages(config.root).contains(snake)) {
          throw KeelException(
            '"$snake" is the name of a package the project uses. Pick another '
            'module name.',
          );
        }

        out('Scaffolding core module "$snake" at $packagePath');
        final vars = <String, Object>{
          'snake': snake,
          'pascal': toPascalCase(snake),
        };
        writeFiles(
          root: p.join(config.root, packagePath),
          files: renderTemplateSet('core_module', vars),
          log: out,
        );
        formatDart(root: config.root, paths: [packagePath], log: out);
        reportWiring(
          out,
          'pubspec.yaml',
          '- $packagePath',
          addWorkspaceMember(config, packagePath),
        );

        out('');
        out('Done. Next steps:');
        out('  Declare the internal dependencies the module really uses.');
        out('  flutter pub get');
        out('  flutter analyze');
      });
}
