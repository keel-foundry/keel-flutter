import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../ai_installer.dart';
import '../ci_installer.dart';
import '../config.dart';
import '../dart_format.dart';
import '../fs_utils.dart';
import '../naming.dart';
import '../template.dart';
import '../validation.dart';

/// `keel init <app_name>`: a new modular Flutter workspace.
class InitCommand extends Command<int> {
  InitCommand({this.out = print}) {
    argParser
      ..addOption(
        'dir',
        help: 'Directory to create the workspace in. Defaults to <app_name>.',
      )
      ..addOption(
        'org',
        help: 'Reverse-DNS organization for the Android/iOS identifiers.',
        defaultsTo: 'com.example',
      )
      ..addOption(
        'module-path',
        help: 'Directory that holds core/ and feature/ modules.',
        defaultsTo: 'module',
      )
      ..addOption(
        'ds-prefix',
        help: 'Class prefix of design system components (Ds -> DsButton).',
        defaultsTo: 'Ds',
      )
      ..addOption(
        'ai',
        help: 'Installs the AI playbooks for these tools (comma separated: '
            '${aiToolNames.join(', ')}, all).',
      )
      ..addFlag(
        'ci',
        help: 'Installs the GitHub Actions workflows and the PR policy.',
        negatable: false,
      )
      ..addFlag(
        'samples',
        help: 'Creates the sample apps under sample/: the design system '
            'storybook and the screens sample.',
        defaultsTo: true,
      )
      ..addFlag(
        'platforms',
        help: 'Runs `flutter create` to generate the android/ios folders.',
        defaultsTo: true,
      )
      ..addFlag(
        'pub-get',
        help: 'Runs `flutter pub get` at the end.',
        defaultsTo: true,
      )
      ..addOption(
        'flutter',
        help: 'Flutter command to run (use "fvm flutter" with FVM).',
        defaultsTo: 'flutter',
      );
  }

  final void Function(String line) out;

  @override
  String get name => 'init';

  @override
  String get description => 'Creates a new modular Flutter workspace.';

  @override
  String get invocation => 'keel init <app_name> [options]';

  @override
  Future<int> run() async {
    try {
      await _run();
      return 0;
    } on KeelException catch (e) {
      out('error: ${e.message}');
      return e.exitCode;
    }
  }

  Future<void> _run() async {
    final rest = argResults!.rest;
    if (rest.length != 1) {
      throw UsageException('Pass exactly one app name.', usage);
    }
    final app = toSnakeCase(rest.single);
    if (!isValidPackageName(app)) {
      throw KeelException(
        '"${rest.single}" is not a valid Dart package name ("$app"). Use '
        'lowercase letters, digits and underscores, starting with a letter.',
      );
    }
    final org = argResults!['org'] as String;
    if (!RegExp(r'^[a-z][a-z0-9]*(\.[a-z][a-z0-9_]*)+$').hasMatch(org)) {
      throw KeelException(
          '"$org" is not a valid organization (e.g. com.acme).');
    }
    final modulePath = projectDirectory(
      argResults!['module-path'] as String,
      what: '--module-path',
    );
    final prefix = toPascalCase(argResults!['ds-prefix'] as String);
    if (!isIdentifier(toSnakeCase(prefix))) {
      throw KeelException(
        '--ds-prefix must start with a letter and have only letters and '
        'digits (e.g. Ds).',
      );
    }

    final root = p.normalize(
      p.absolute((argResults!['dir'] as String?) ?? app),
    );
    final rootDir = Directory(root);
    if (rootDir.existsSync() &&
        rootDir.listSync().any((e) => p.basename(e.path) != '.git')) {
      throw KeelException('Directory is not empty: $root');
    }
    final tools = argResults!['ai'] == null
        ? <String>[]
        : parseAiTools(argResults!['ai'] as String);

    final samples = argResults!['samples'] as bool;
    final vars = <String, Object>{
      'app': app,
      'app_title': toPascalCase(app),
      'module_path': modulePath,
      'ds': prefix,
      'ds_snake': toSnakeCase(prefix),
      'ds_camel': toCamelCase(prefix),
      'samples': samples,
    };
    // Directories (relative to the root) that are Flutter apps.
    final appDirs = [
      app,
      if (samples) 'sample/${app}_design_system_sample_app',
      if (samples) 'sample/${app}_screens_sample_app',
    ];

    final files = renderTemplateSet('workspace', vars)
      ..removeWhere((path, _) => !samples && path.startsWith('sample/'));
    if (coreModuleNames.contains(app) ||
        declaredPackages(files['pubspec.yaml']!).contains(app)) {
      throw KeelException(
        '"$app" is the name of a package the workspace uses. Pick another '
        'app name.',
      );
    }

    out('Creating workspace "$app" in $root');
    rootDir.createSync(recursive: true);

    final flutter = (argResults!['flutter'] as String).split(' ');
    if (argResults!['platforms'] as bool) {
      for (final dir in appDirs) {
        await _createPlatforms(flutter, root, dir, org);
      }
    }

    // Keep the files `flutter create` made for the platforms, but replace the
    // ones that define the architecture.
    writeFiles(root: root, files: files, overwrite: true, log: out);
    for (final dir in appDirs) {
      _cleanFlutterCreateLeftovers(root, dir);
    }
    formatDart(root: root, paths: dartSourceDirectories(files.keys), log: out);

    final config = KeelConfig(
      root: root,
      app: app,
      org: org,
      modulePath: modulePath,
      dsPrefix: prefix,
      aiTools: tools,
    )..save();
    out('  create: $configFileName');

    if (tools.isNotEmpty) {
      out('Installing AI playbooks for: ${tools.join(', ')}');
      installAi(config: config, tools: tools, log: out);
    }
    if (argResults!['ci'] as bool) {
      out('Installing CI workflows and PR policy');
      installCi(config: config, log: out);
    }

    if (argResults!['pub-get'] as bool) {
      out('Resolving dependencies (flutter pub get)...');
      final code = await _run1(flutter, ['pub', 'get'], root);
      if (code != 0) {
        out('WARN: `flutter pub get` failed. Fix the error and run it again.');
      }
    }

    out('');
    out('Workspace ready. Next steps:');
    out('  cd ${p.relative(root)}');
    if (!(argResults!['pub-get'] as bool)) out('  flutter pub get');
    out('  dart run melos generate      # after your first feature');
    out('  keel feature <name> --with-tests');
    out('  cd $app && flutter run');
  }

  Future<void> _createPlatforms(
    List<String> flutter,
    String root,
    String dir,
    String org,
  ) async {
    out('Generating platform folders for $dir (flutter create)...');
    final code = await _run1(
        flutter,
        [
          'create',
          '--template=app',
          '--project-name',
          p.basename(dir),
          '--org',
          org,
          '--platforms',
          'android,ios',
          p.join(root, dir),
        ],
        root);
    if (code != 0) {
      out(
        'WARN: `flutter create` failed or Flutter was not found. The '
        'android/ and ios/ folders were not generated; run '
        '`flutter create --platforms android,ios .` inside $dir/ later.',
      );
      Directory(p.join(root, dir)).createSync(recursive: true);
    }
  }

  void _cleanFlutterCreateLeftovers(String root, String dir) {
    final widgetTest = File(p.join(root, dir, 'test', 'widget_test.dart'));
    // The template writes its own widget_test.dart for the samples; only the
    // default one generated by `flutter create` must go, so delete it only when
    // it still references `MyApp`.
    if (widgetTest.existsSync() &&
        widgetTest.readAsStringSync().contains('MyApp')) {
      widgetTest.deleteSync();
    }
    final testDir = Directory(p.join(root, dir, 'test'));
    if (testDir.existsSync() && testDir.listSync().isEmpty) {
      testDir.deleteSync();
    }
    final readme = File(p.join(root, dir, 'README.md'));
    if (readme.existsSync()) readme.deleteSync();
  }

  Future<int> _run1(List<String> flutter, List<String> args, String cwd) async {
    try {
      final process = await Process.start(
        flutter.first,
        [...flutter.skip(1), ...args],
        workingDirectory: cwd,
        mode: ProcessStartMode.inheritStdio,
        runInShell: Platform.isWindows,
      );
      return await process.exitCode;
    } on ProcessException {
      return 127;
    }
  }
}
