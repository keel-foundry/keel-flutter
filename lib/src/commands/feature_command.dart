import 'dart:io';

import 'package:path/path.dart' as p;

import '../dart_format.dart';
import '../fs_utils.dart';
import '../naming.dart';
import '../template.dart';
import '../validation.dart';
import '../workspace.dart';
import 'base.dart';

/// `keel feature <name>`: a feature module with every screen layer.
class FeatureCommand extends ProjectCommand {
  FeatureCommand({super.out}) {
    argParser
      ..addOption(
        'context',
        abbr: 'c',
        help: 'Groups the feature under <module_path>/feature/<context>/.',
      )
      ..addOption(
        'business-context',
        abbr: 'b',
        help:
            'Business area that owns the screen (a value of the BusinessContext '
            'enum in the analytics module).',
        defaultsTo: 'general',
      )
      ..addFlag(
        'local-source',
        help: 'Generates a local and a remote data source orchestrated by the '
            'repository (cache, storage or database plus the API).',
        negatable: false,
      )
      ..addFlag(
        'with-tests',
        help: 'Generates the view model and navigation tests.',
        negatable: false,
      )
      ..addFlag(
        'no-app-wiring',
        help:
            'Only creates the package and its routes; does not touch the app.',
        negatable: false,
      );
  }

  @override
  String get name => 'feature';

  @override
  String get description => 'Creates a feature module (all screen layers).';

  @override
  String get invocation => 'keel feature <name> [options]';

  /// Maps a vendor value (`customer_identity`) to the `BusinessContext` enum
  /// member the DI uses (`customerIdentity`). The list is closed: an unknown
  /// value stops the command and lists the valid ones.
  String _resolveBusinessContext(String requested) {
    final source = readOrFail(
      p.join(
        config.root,
        config.corePath,
        'analytics',
        'lib',
        'constants',
        'business_context.dart',
      ),
    );
    final entry = RegExp(
      // `dart format` drops the comma of the last value.
      r"^\s*([a-z][A-Za-z0-9]*)\('([a-z0-9_]+)'\)\s*(?:[,;]|//|$)",
      multiLine: true,
    );
    final contexts = {
      for (final match in entry.allMatches(source))
        match.group(2)!: match.group(1)!,
    };
    final member = contexts[requested];
    if (member != null) return member;
    throw KeelException(
      'Unknown business context "$requested". Valid values: '
      '${contexts.keys.join(', ')}. Add a new area to BusinessContext in the '
      'analytics module first.',
      exitCode: 64,
    );
  }

  @override
  Future<int> run() => guard(() async {
        final raw = requireName('feature name');
        final snake = toSnakeCase(raw);
        if (!isValidPackageName(snake)) {
          throw KeelException('"$raw" is not a valid package name ("$snake").');
        }
        if (coreModuleNames.contains(snake) || snake == config.app) {
          throw KeelException(
              '"$snake" is reserved. Pick another feature name.');
        }
        final context = argResults!['context'] == null
            ? null
            : toSnakeCase(argResults!['context'] as String);
        if (context != null && !isIdentifier(context)) {
          throw KeelException(
            '--context must start with a letter and have only letters, digits and '
            'underscores. Got "${argResults!['context']}".',
          );
        }
        final localSource = argResults!['local-source'] as bool;
        final withTests = argResults!['with-tests'] as bool;
        final wireApp = !(argResults!['no-app-wiring'] as bool);

        final packagePath = p.posix.joinAll([
          config.featurePath,
          if (context != null) context,
          snake,
        ]);
        if (Directory(p.join(config.root, packagePath)).existsSync()) {
          throw KeelException(
            'Package already exists: $packagePath. Refusing to overwrite it.',
          );
        }
        final knownNames = findPackages(config).map((e) => e.name);
        if (knownNames.contains(snake)) {
          throw KeelException('A package named "$snake" already exists.');
        }
        if (externalPackages(config.root).contains(snake)) {
          throw KeelException(
            '"$snake" is the name of a package the project uses. Pick another '
            'feature name.',
          );
        }

        final businessContext = _resolveBusinessContext(
          argResults!['business-context'] as String,
        );

        final vars = <String, Object>{
          'snake': snake,
          'pascal': toPascalCase(snake),
          'camel': toCamelCase(snake),
          'business_context': businessContext,
          'local_source': localSource,
          'with_tests': withTests,
        };

        out('Scaffolding feature "$snake" at $packagePath');
        final files = <String, String>{
          ...renderTemplateSet('feature', vars),
          if (localSource) ...renderTemplateSet('feature_local', vars),
          if (withTests) ...renderTemplateSet('feature_tests', vars),
          if (withTests && localSource)
            ...renderTemplateSet('feature_local_tests', vars),
        };
        writeFiles(
            root: p.join(config.root, packagePath), files: files, log: out);

        out('Wiring (alphabetical insertion):');
        final routeFiles = renderTemplateSet('feature_routes', vars);
        writeFiles(
          root: p.join(config.root, config.navigationPath),
          files: routeFiles,
          log: out,
        );
        final navBarrel = p.posix.join(
          config.navigationPath,
          'lib',
          'navigation.dart',
        );
        reportWiring(
            out, navBarrel, 'routes export', addRouteExport(config, snake));
        reportWiring(
          out,
          'pubspec.yaml',
          '- $packagePath',
          addWorkspaceMember(config, packagePath),
        );
        if (wireApp) {
          reportWiring(
            out,
            '${config.app}/pubspec.yaml',
            '$snake:',
            addInternalDependency(
                p.join(config.root, config.app, 'pubspec.yaml'), snake),
          );
          reportWiring(
            out,
            '${config.app}/lib/main.dart',
            '${toPascalCase(snake)}Navigation()',
            addAppNavigation(config, snake, toPascalCase(snake)),
          );
        } else {
          out('Skipping app wiring (--no-app-wiring).');
        }
        formatDart(
          root: config.root,
          paths: [
            packagePath,
            navBarrel,
            for (final path in routeFiles.keys)
              p.posix.join(config.navigationPath, path),
          ],
          log: out,
        );

        out('');
        out('Done. Next steps:');
        out('  flutter pub get');
        out('  dart run melos generate     # freezed / retrofit codegen');
        out('  flutter analyze');
        if (withTests) out('  flutter test $packagePath');
        out('  git status                  # confirm no build/ is staged');
        if (localSource) {
          out('');
          out(
            'Note: the local source reads SessionCache from the root scope. '
            'Register an InMemorySessionCache in an AppModule of the host.',
          );
        }
      });
}
