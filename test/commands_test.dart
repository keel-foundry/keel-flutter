import 'dart:io';

import 'package:keel/keel.dart';
import 'package:keel/src/ai_installer.dart';
import 'package:keel/src/commands/doctor_command.dart';
import 'package:keel/src/fs_utils.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// A minimal project: root pubspec, app, navigation barrel and `keel.yaml`.
KeelConfig _project() {
  final dir = Directory.systemTemp.createTempSync('keel_project_');
  final root = dir.path;
  void write(String path, String content) {
    File(p.join(root, path))
      ..parent.createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  write('pubspec.yaml',
      'name: w\nworkspace:\n  - module/core/navigation\n  - my_app\n\ndependencies:\n  x: 1\n');
  write('my_app/pubspec.yaml',
      'name: my_app\ndependencies:\n  # Internal Dependencies\n  common:\n  navigation:\n\ndev_dependencies:\n');
  write(
    'my_app/lib/main.dart',
    "import 'package:navigation/navigation.dart';\n\nvoid main() {\n  final n = [\n    AppNavigation(),\n  ];\n}\n",
  );
  write(
    'module/core/analytics/lib/constants/business_context.dart',
    "enum BusinessContext {\n  general('general'),\n  // hidden('hidden'),\n  customerIdentity('customer_identity'),\n  ;\n}\n",
  );
  write('module/core/navigation/pubspec.yaml', 'name: navigation\n');
  write('module/core/navigation/lib/navigation.dart',
      "export 'routing/app_route.dart';\n// keel:routes\n");
  final config = KeelConfig(root: root, app: 'my_app')..save();
  return config;
}

void main() {
  late List<String> output;
  void out(String line) => output.add(line);

  setUp(() => output = []);

  group('keel feature', () {
    group('GIVEN a project', () {
      group('WHEN a feature is created with tests and a local source', () {
        test('THEN it writes the package and wires the workspace and the app',
            () async {
          // Arrange
          final config = _project();
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);

          // Act
          final code = await runKeel(
            [
              'feature',
              'order-list',
              '--context',
              'sales',
              '--with-tests',
              '--local-source'
            ],
            out: out,
          );

          // Assert
          expect(code, 0, reason: output.join('\n'));
          String read(String path) =>
              File(p.join(config.root, path)).readAsStringSync();
          expect(
              File(p.join(config.root,
                      'module/feature/sales/order_list/pubspec.yaml'))
                  .existsSync(),
              isTrue);
          expect(
            File(p.join(config.root,
                    'module/feature/sales/order_list/lib/screen/order_list/data/datasource/order_list_local_data_source.dart'))
                .existsSync(),
            isTrue,
          );
          expect(read('pubspec.yaml'),
              contains('  - module/feature/sales/order_list'));
          expect(read('my_app/pubspec.yaml'), contains('  order_list:'));
          expect(
              read('my_app/lib/main.dart'), contains('OrderListNavigation(),'));
          expect(read('module/core/navigation/lib/navigation.dart'),
              contains("export 'routes/order_list/order_list_routes.dart';"));
        });

        test('THEN the workspace list stays alphabetical', () async {
          // Arrange
          final config = _project();
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);

          // Act
          await runKeel(['feature', 'zeta'], out: out);
          await runKeel(['feature', 'alpha'], out: out);

          // Assert
          final lines = File(p.join(config.root, 'pubspec.yaml'))
              .readAsLinesSync()
              .where((l) => l.startsWith('  - '))
              .toList();
          expect(lines, [...lines]..sort());
          expect(lines, contains('  - module/feature/alpha'));
        });

        test('THEN creating the same feature twice is refused', () async {
          // Arrange
          final config = _project();
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);
          await runKeel(['feature', 'orders'], out: out);

          // Act
          final code = await runKeel(['feature', 'orders'], out: out);

          // Assert
          expect(code, isNot(0));
          expect(output.last, contains('already exists'));
        });

        test(
            'THEN the business context is mapped, and an unknown one is refused',
            () async {
          // Arrange
          final config = _project();
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);

          // Act
          final ok = await runKeel(
            ['feature', 'login', '--business-context', 'customer_identity'],
            out: out,
          );
          final bad = await runKeel(
            ['feature', 'other', '--business-context', 'hidden'],
            out: out,
          );

          // Assert
          expect(ok, 0, reason: output.join('\n'));
          final module = File(
            p.join(config.root,
                'module/feature/login/lib/screen/login/di/login_module.dart'),
          ).readAsStringSync();
          expect(module, contains('BusinessContext.customerIdentity'));
          expect(bad, isNot(0));
          expect(output.last,
              contains('Valid values: general, customer_identity'));
        });

        test('THEN a reserved name is refused', () async {
          // Arrange
          final config = _project();
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);

          // Act
          final code = await runKeel(['feature', 'common'], out: out);

          // Assert
          expect(code, isNot(0));
        });
      });
    });
  });

  group('keel component', () {
    group('GIVEN a project with a design system and a storybook', () {
      group('WHEN a component is created', () {
        test(
            'THEN it adds the widget, the barrel export and the registered story',
            () async {
          // Arrange
          final config = _project();
          void write(String path, String content) {
            File(p.join(config.root, path))
              ..parent.createSync(recursive: true)
              ..writeAsStringSync(content);
          }

          write(
            'module/core/design_system/lib/design_system.dart',
            "export 'atoms/ds_primary_button.dart';\nexport 'tokens/ds_colors.dart';\n",
          );
          write(
            'sample/my_app_design_system_sample_app/lib/stories/stories.dart',
            "import 'ds_primary_button_story.dart';\nimport 'story.dart';\n\nfinal List<Story> allStories = [\n  dsPrimaryButtonStory,\n];\n",
          );
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);

          // Act
          final code = await runKeel(
            ['component', 'SearchField', '--layer', 'molecules'],
            out: out,
          );

          // Assert
          expect(code, 0, reason: output.join('\n'));
          String read(String path) =>
              File(p.join(config.root, path)).readAsStringSync();
          expect(
            read('module/core/design_system/lib/design_system.dart'),
            "export 'atoms/ds_primary_button.dart';\nexport 'molecules/ds_search_field.dart';\nexport 'tokens/ds_colors.dart';\n",
          );
          final stories = read(
              'sample/my_app_design_system_sample_app/lib/stories/stories.dart');
          expect(stories, contains("import 'ds_search_field_story.dart';"));
          expect(stories.indexOf('dsPrimaryButtonStory'),
              lessThan(stories.indexOf('dsSearchFieldStory')));
          expect(
            read(
                'sample/my_app_design_system_sample_app/lib/stories/ds_search_field_story.dart'),
            contains('layer: StoryLayer.molecule'),
          );
        });
      });
    });
  });

  group('keel doctor', () {
    group('GIVEN a feature imported through its internals', () {
      group('WHEN the doctor runs', () {
        test('THEN it reports the feature-imports violation', () async {
          // Arrange
          final config = _project();
          final cwd = Directory.current;
          Directory.current = config.root;
          addTearDown(() => Directory.current = cwd);
          await runKeel(['feature', 'orders'], out: out);
          await runKeel(['feature', 'profile'], out: out);
          File(p.join(config.root, 'module/feature/profile/lib/leak.dart'))
              .writeAsStringSync(
                  "import 'package:orders/screen/orders/domain/model/orders_model.dart';\n");
          output.clear();

          // Act
          final findings = runDoctor(KeelConfig.load(config.root));

          // Assert
          expect(
              findings.where((f) => f.rule == 'feature-imports'), hasLength(1));
        });
      });
    });

    group('GIVEN a package that is not a workspace member', () {
      group('WHEN the doctor runs', () {
        test('THEN it reports the workspace problem', () {
          // Arrange
          final config = _project();
          File(p.join(config.root, 'module/core/stray/pubspec.yaml'))
            ..parent.createSync(recursive: true)
            ..writeAsStringSync('name: stray\n');

          // Act
          final findings = runDoctor(config);

          // Assert
          expect(
              findings.any(
                  (f) => f.rule == 'workspace' && f.message.contains('stray')),
              isTrue);
        });
      });
    });
  });

  group('keel ai', () {
    group('GIVEN a project', () {
      group('WHEN the playbooks are installed for several tools', () {
        test('THEN each tool gets its own layout', () {
          // Arrange
          final config = _project();

          // Act
          final report = installAi(
            config: config,
            tools: ['kiro', 'claude', 'copilot', 'cursor', 'agents'],
          );

          // Assert
          bool exists(String path) =>
              File(p.join(config.root, path)).existsSync();
          expect(report.written, isNotEmpty);
          expect(
              exists('.kiro/skills/feature-module-generator/SKILL.md'), isTrue);
          expect(exists('.kiro/steering/keel-architecture.md'), isTrue);
          expect(exists('.claude/skills/feature-module-generator/SKILL.md'),
              isTrue);
          expect(exists('CLAUDE.md'), isTrue);
          expect(exists('.agents/skills/unit-test-generator/SKILL.md'), isTrue);
          expect(
              exists('.claude/skills/project-kickoff/references/'
                  'blueprint-template.md'),
              isTrue);
          expect(
              exists('.claude/skills/project-kickoff/references/'
                  'history-template.md'),
              isTrue);
          expect(exists('.claude/skills/design-review/references/criteria.md'),
              isTrue);
          expect(exists('.github/copilot-instructions.md'), isTrue);
          expect(exists('.cursor/rules/keel-architecture.mdc'), isTrue);
          expect(exists('AGENTS.md'), isTrue);
          expect(exists('.keel/manifest.json'), isTrue);
        });

        test('THEN a file edited locally is not overwritten without --force',
            () {
          // Arrange
          final config = _project();
          installAi(config: config, tools: ['kiro']);
          final skill =
              File(p.join(config.root, '.kiro/skills/project-setup/SKILL.md'));
          skill.writeAsStringSync('my own version');

          // Act
          final report = installAi(config: config, tools: ['kiro']);

          // Assert
          expect(
              report.skipped, contains('.kiro/skills/project-setup/SKILL.md'));
          expect(skill.readAsStringSync(), 'my own version');

          // Act again with force
          installAi(config: config, tools: ['kiro'], force: true);
          expect(skill.readAsStringSync(), isNot('my own version'));
        });

        test('THEN text outside the managed block survives an update', () {
          // Arrange
          final config = _project();
          File(p.join(config.root, 'AGENTS.md'))
              .writeAsStringSync('# Team notes\n\nKeep this.\n');

          // Act
          installAi(config: config, tools: ['agents']);
          installAi(config: config, tools: ['agents']);

          // Assert
          final text =
              File(p.join(config.root, 'AGENTS.md')).readAsStringSync();
          expect(text, contains('Keep this.'));
          expect('<!-- keel:begin -->'.allMatches(text), hasLength(1));
        });

        test('THEN an unknown tool is rejected', () {
          // Act & Assert
          expect(() => parseAiTools('vim'), throwsA(isA<KeelException>()));
        });
      });
    });
  });
}
