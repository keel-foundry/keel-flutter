import 'dart:io';

import 'package:path/path.dart' as p;

import '../dart_format.dart';
import '../fs_utils.dart';
import '../naming.dart';
import '../template.dart';
import '../validation.dart';
import '../workspace.dart';
import 'base.dart';

const _layers = ['atoms', 'molecules', 'organisms'];

/// `keel component <Name> --layer <layer>`: a design system component.
class ComponentCommand extends ProjectCommand {
  ComponentCommand({super.out}) {
    argParser
      ..addOption(
        'layer',
        abbr: 'l',
        allowed: _layers,
        mandatory: true,
        help: 'Atomic Design layer of the component.',
        allowedHelp: {
          'atoms': 'Basic, indivisible (button, input).',
          'molecules': 'A composition of atoms with one responsibility.',
          'organisms': 'A larger section built from molecules and atoms.',
        },
      )
      ..addOption(
        'description',
        abbr: 'd',
        help: 'One-line description used as the class doc comment.',
        defaultsTo: 'Short description of what this component is for.',
      )
      ..addFlag(
        'no-test',
        help: 'Does not generate the widget test.',
        negatable: false,
      )
      ..addFlag(
        'no-story',
        help: 'Does not add the component to the storybook sample app.',
        negatable: false,
      );
  }

  @override
  String get name => 'component';

  @override
  String get description => 'Creates a design system component.';

  @override
  String get invocation => 'keel component <Name> --layer <layer>';

  /// Creates the story in the design system sample app (the storybook) and
  /// registers it in `stories.dart`, when the project has that app.
  void _addStory(Map<String, Object> vars) {
    if (argResults!['no-story'] as bool) return;
    final sampleDir = p.posix.join(
      'sample',
      '${config.app}_design_system_sample_app',
    );
    final sampleRoot = p.join(config.root, sampleDir);
    final storiesFile = p.join(sampleRoot, 'lib', 'stories', 'stories.dart');
    if (!File(storiesFile).existsSync()) {
      out('No storybook found at $sampleDir: story skipped.');
      return;
    }
    final files = renderTemplateSet('component_story', vars);
    writeFiles(root: sampleRoot, files: files, log: out);
    formatDart(root: sampleRoot, paths: files.keys.toList(), log: out);

    final storyFile = '${vars['ds_snake']}_${vars['snake']}_story.dart';
    final importLine = "import '$storyFile';";
    final entry = '${vars['story_var']},';
    final relative = '$sampleDir/lib/stories/stories.dart';
    final result = editFileResult(storiesFile, entry, (content) {
      var updated = insertAlphabetical(
        content: content,
        line: importLine,
        linePattern: RegExp(r"^import '.*_story\.dart';"),
      );
      updated = insertAlphabetical(
        content: updated,
        line: entry,
        linePattern: RegExp(r'^\s+[a-z][A-Za-z0-9]*Story,\s*$'),
        fallbackAnchor: '// keel:stories',
      );
      return updated.contains(entry) ? updated : content;
    });
    reportWiring(out, relative, '${vars['story_var']}', result);
  }

  @override
  Future<int> run() => guard(() async {
        final raw = requireName('component name');
        final layer = argResults!['layer'] as String;

        // Class name is <Prefix><Name>; drop a prefix the user already typed.
        var pascal = toPascalCase(raw);
        final prefix = config.dsPrefix;
        if (pascal.startsWith(prefix) && pascal.length > prefix.length) {
          pascal = pascal.substring(prefix.length);
        }
        final snake = toSnakeCase(pascal);
        if (!isIdentifier(snake)) {
          throw KeelException(
            '"$raw" is not a valid component name. Start with a letter and use '
            'only letters and digits (e.g. SearchField).',
          );
        }

        final description = argResults!['description'] as String;
        if (description.contains(RegExp(r"['$\\\r\n]"))) {
          throw KeelException(
            "The description must be one line without ', \$ or \\ (it is written "
            'in a string).',
          );
        }
        final vars = <String, Object>{
          'snake': snake,
          'pascal': pascal,
          'ds': prefix,
          'ds_snake': toSnakeCase(prefix),
          'ds_camel': toCamelCase(prefix),
          'layer': layer,
          'story_layer': const {
            'atoms': 'atom',
            'molecules': 'molecule',
            'organisms': 'organism',
          }[layer]!,
          'story_var': '${toCamelCase(prefix)}${pascal}Story',
          'description': description,
        };
        final dsRoot = p.join(config.root, config.designSystemPath);
        final widgetPath = 'lib/$layer/${vars['ds_snake']}_$snake.dart';
        if (File(p.join(dsRoot, widgetPath)).existsSync()) {
          throw KeelException('Component already exists: $widgetPath');
        }

        out('Scaffolding component $prefix$pascal ($layer)');
        final files = renderTemplateSet('component', vars);
        if (argResults!['no-test'] as bool) {
          files.removeWhere((path, _) => path.startsWith('test/'));
        }
        writeFiles(root: dsRoot, files: files, log: out);
        formatDart(root: dsRoot, paths: files.keys.toList(), log: out);

        final line = "export '$layer/${vars['ds_snake']}_$snake.dart';";
        reportWiring(
          out,
          '${config.designSystemPath}/lib/design_system.dart',
          line,
          editFileResult(
            p.join(dsRoot, 'lib', 'design_system.dart'),
            line,
            (content) => insertAlphabetical(
              content: content,
              line: line,
              linePattern: RegExp(
                  r"^export '(atoms|molecules|organisms|tokens)/.*\.dart';"),
            ),
          ),
        );

        _addStory(vars);

        out('');
        out('Done. Adapt the generated API to the real component, then run:');
        out('  flutter analyze ${config.designSystemPath}');
      });
}

/// Applies [update] to [path] and maps the outcome to a [WiringResult].
WiringResult editFileResult(
  String path,
  String what,
  String Function(String content) update,
) {
  final changed = editFile(path: path, what: what, update: update);
  return switch (changed) {
    true => WiringResult.changed,
    false => WiringResult.alreadyWired,
    null => WiringResult.anchorNotFound,
  };
}
