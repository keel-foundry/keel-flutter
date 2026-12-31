import 'dart:io';

import 'package:keel/keel.dart';
import 'package:keel/src/ai_installer.dart';
import 'package:keel/src/fs_utils.dart';
import 'package:keel/src/validation.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  late Directory sandbox;
  late List<String> output;
  void out(String line) => output.add(line);

  /// Runs `keel` with [args] from [directory].
  Future<int> keel(List<String> args, {String? directory}) async {
    final cwd = Directory.current;
    Directory.current = directory ?? sandbox.path;
    try {
      return await runKeel(args, out: out);
    } finally {
      Directory.current = cwd;
    }
  }

  /// A new workspace, without calling Flutter. Returns its directory.
  Future<String> workspace() async {
    final code = await keel([
      'init',
      'my_app',
      '--no-platforms',
      '--no-pub-get',
    ]);
    expect(code, 0, reason: output.join('\n'));
    return p.join(sandbox.path, 'my_app');
  }

  /// Fails when `dart format`, in the version the templates declare, would
  /// change the code of the workspace at [root].
  void expectFormatted(String root) {
    final result = Process.runSync(
      'dart',
      [
        'format',
        '--language-version=3.12',
        '--output=none',
        '--set-exit-if-changed',
        '.',
      ],
      workingDirectory: root,
      runInShell: Platform.isWindows,
    );
    expect(result.exitCode, 0, reason: '${result.stdout}');
  }

  Set<String> filesIn(String root) => {
        for (final file in Directory(root).listSync(recursive: true))
          if (file is File) p.relative(file.path, from: root),
      };

  setUp(() {
    output = [];
    sandbox = Directory.systemTemp.createTempSync('keel_safety_');
  });

  tearDown(() => sandbox.deleteSync(recursive: true));

  group('projectDirectory', () {
    group('GIVEN a path given by the user', () {
      group('WHEN it is inside the project', () {
        test('THEN it is written with / separators', () {
          // Act & Assert
          expect(projectDirectory('module', what: 'x'), 'module');
          expect(projectDirectory('./a/b/', what: 'x'), 'a/b');
          expect(projectDirectory(r'a\b', what: 'x'), 'a/b');
        });
      });

      group('WHEN it leaves the project or is absolute', () {
        test('THEN it is refused', () {
          // Act & Assert
          for (final raw in [
            '',
            '.',
            '..',
            '../a',
            'a/../../b',
            '/a',
            r'\a',
            'C:/a',
            r'C:\a',
            r'\\server\share',
            'a//b',
            'a b',
          ]) {
            expect(
              () => projectDirectory(raw, what: 'x'),
              throwsA(isA<KeelException>()),
              reason: raw,
            );
          }
        });
      });
    });
  });

  group('writeFile', () {
    group('GIVEN a path that leaves the root', () {
      group('WHEN it is written', () {
        test('THEN it is refused', () {
          // Act & Assert
          expect(
            () => writeFile(
              root: p.join(sandbox.path, 'root'),
              path: '../outside.txt',
              content: 'x',
            ),
            throwsA(isA<KeelException>()),
          );
          expect(sandbox.listSync(), isEmpty);
        });
      });
    });
  });

  group('keel init', () {
    group('GIVEN options that are not valid', () {
      group('WHEN the workspace is created', () {
        test('THEN it stops before writing anything', () async {
          // Arrange
          const base = ['init', 'my_app', '--no-platforms', '--no-pub-get'];

          // Act & Assert
          for (final options in [
            ['--module-path', p.join(sandbox.path, 'other')],
            ['--module-path', '../other'],
            ['--ds-prefix', '1a.'],
          ]) {
            expect(await keel([...base, ...options]), isNot(0));
          }
          for (final app in ['dio', 'common', 'flutter_test']) {
            expect(
              await keel(['init', app, '--no-platforms', '--no-pub-get']),
              isNot(0),
              reason: app,
            );
          }
          expect(sandbox.listSync(), isEmpty);
        });
      });
    });

    group('GIVEN a valid name', () {
      group('WHEN the workspace is created', () {
        test('THEN its Dart code is already formatted', () async {
          // Act
          final root = await workspace();

          // Assert
          expectFormatted(root);
        });

        test('THEN no command of the workspace needs a Unix shell', () async {
          // Act
          final root = await workspace();

          // Assert
          expect(
            File(p.join(root, 'pubspec.yaml')).readAsStringSync(),
            isNot(contains('.sh')),
          );
        });
      });
    });
  });

  group('GIVEN a workspace', () {
    group('WHEN a name or path is not valid', () {
      test('THEN no file is created or changed', () async {
        // Arrange
        final root = await workspace();
        final before = filesIn(root);
        final around = sandbox.listSync().length;

        // Act & Assert
        for (final args in [
          ['component', 'Foo.Bar', '-l', 'atoms'],
          ['component', '../../../oops', '-l', 'atoms'],
          ['component', '9', '-l', 'atoms'],
          ['component', 'Card', '-l', 'atoms', '-d', r'a \ b'],
          ['feature', 'dio'],
          ['feature', 'orders', '--context', '../..'],
          ['core', 'flutter_bloc'],
          ['core', 'storage', '--path', '../outside'],
          ['core', 'storage', '--path', p.join(sandbox.path, 'outside')],
        ]) {
          expect(await keel(args, directory: root), isNot(0), reason: '$args');
        }
        expect(filesIn(root), before);
        expect(sandbox.listSync(), hasLength(around));
      });
    });

    group('WHEN features are added after the code is formatted', () {
      test('THEN each one is still registered in the app', () async {
        // Arrange
        final root = await workspace();
        final main = File(p.join(root, 'my_app', 'lib', 'main.dart'));

        // Act
        for (final name in ['orders', 'profile']) {
          expect(await keel(['feature', name], directory: root), 0);
          Process.runSync(
            'dart',
            ['format', main.path],
            runInShell: Platform.isWindows,
          );
        }

        // Assert
        final code = main.readAsStringSync();
        expect(code, contains('OrdersNavigation(),'));
        expect(code, contains('ProfileNavigation(),'));
      });
    });

    group('WHEN a feature, a module and a component are added', () {
      test('THEN the Dart code is already formatted', () async {
        // Arrange
        final root = await workspace();

        // Act
        for (final args in [
          ['feature', 'orders', '--with-tests', '--local-source'],
          ['core', 'storage'],
          ['component', 'SearchField', '-l', 'molecules'],
        ]) {
          expect(await keel(args, directory: root), 0, reason: '$args');
        }

        // Assert
        expectFormatted(root);
      });
    });

    group('WHEN the list of the app cannot be found', () {
      test('THEN it asks to wire it by hand and leaves the file', () async {
        // Arrange
        final root = await workspace();
        final main = File(p.join(root, 'my_app', 'lib', 'main.dart'));
        const code = "import 'package:navigation/navigation.dart';\n"
            'final all = [AppNavigation()];\n';
        main.writeAsStringSync(code);

        // Act
        await keel(['feature', 'orders'], directory: root);

        // Assert
        expect(main.readAsStringSync(), code);
        expect(output.join('\n'), contains('wire manually'));
      });
    });

    group('WHEN its files have Windows line endings', () {
      test('THEN wiring a feature does not mix them', () async {
        // Arrange
        final root = await workspace();
        final pubspec = File(p.join(root, 'pubspec.yaml'));
        pubspec.writeAsStringSync(
          pubspec.readAsStringSync().replaceAll('\n', '\r\n'),
        );

        // Act
        await keel(['feature', 'orders'], directory: root);

        // Assert
        final text = pubspec.readAsStringSync();
        expect(text, contains('module/feature/orders\r\n'));
        expect(text.replaceAll('\r\n', ''), isNot(contains('\n')));
      });

      test('THEN an untouched playbook is not taken as edited', () async {
        // Arrange
        final root = await workspace();
        final config = KeelConfig.load(root);
        installAi(config: config, tools: ['claude']);
        final skill = File(
          p.join(root, '.claude/skills/project-setup/SKILL.md'),
        );
        skill.writeAsStringSync(
          skill.readAsStringSync().replaceAll('\n', '\r\n'),
        );

        // Act
        final report = installAi(config: config, tools: ['claude']);

        // Assert
        expect(report.skipped, isEmpty);
      });
    });
  });

  group('GIVEN templates checked out with Windows line endings', () {
    group('WHEN they are rendered', () {
      test('THEN the result has Unix ones', () {
        // Arrange
        File(p.join(sandbox.path, 'templates', 'x', 'a.txt.tmpl'))
          ..createSync(recursive: true)
          ..writeAsStringSync('a\r\nb\r\n');

        // Act
        final files = renderTemplateSet('x', {}, root: sandbox);

        // Assert
        expect(files['a.txt'], 'a\nb\n');
      });
    });
  });
}
