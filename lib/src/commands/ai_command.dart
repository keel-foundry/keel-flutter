import 'package:args/command_runner.dart';

import '../ai_installer.dart';
import '../fs_utils.dart';
import 'base.dart';

/// `keel ai ...`: install and update the AI-agent playbooks.
class AiCommand extends Command<int> {
  AiCommand({void Function(String)? out}) {
    addSubcommand(_AiInstall(out: out ?? print));
    addSubcommand(_AiUpdate(out: out ?? print));
    addSubcommand(_AiList(out: out ?? print));
  }

  @override
  String get name => 'ai';

  @override
  String get description =>
      'Installs the playbooks (skills and rules) for your AI coding tools.';
}

void _addInstallOptions(Command<int> command) {
  command.argParser
    ..addOption(
      'skills',
      help: 'Comma separated skills to install. Defaults to all.',
    )
    ..addFlag(
      'force',
      help: 'Overwrites files you edited locally.',
      negatable: false,
    )
    ..addFlag(
      'dry-run',
      help: 'Shows what would change without writing.',
      negatable: false,
    );
}

class _AiInstall extends ProjectCommand {
  _AiInstall({super.out}) {
    argParser.addOption(
      'tools',
      abbr: 't',
      help:
          'Comma separated tools: ${aiToolNames.join(', ')}, all. Defaults to '
          'the tools in keel.yaml, or "agents".',
    );
    _addInstallOptions(this);
  }

  @override
  String get name => 'install';

  @override
  String get description => 'Installs the playbooks for the chosen tools.';

  @override
  Future<int> run() => guard(() async {
        final raw = argResults!['tools'] as String?;
        final tools = raw != null
            ? parseAiTools(raw)
            : (config.aiTools.isNotEmpty ? config.aiTools : ['agents']);
        final skills = argResults!['skills'] as String?;
        final dryRun = argResults!['dry-run'] as bool;
        installAi(
          config: config,
          tools: tools,
          onlySkills: skills?.split(',').map((e) => e.trim()).toList(),
          force: argResults!['force'] as bool,
          dryRun: dryRun,
          log: out,
        );
        if (!dryRun) {
          final merged = {...config.aiTools, ...tools}.toList()..sort();
          config.copyWith(aiTools: merged).save();
        }
      });
}

class _AiUpdate extends ProjectCommand {
  _AiUpdate({super.out}) {
    _addInstallOptions(this);
  }

  @override
  String get name => 'update';

  @override
  String get description =>
      'Reinstalls the playbooks for the tools recorded in keel.yaml.';

  @override
  Future<int> run() => guard(() async {
        if (config.aiTools.isEmpty) {
          throw KeelException(
            'No AI tools recorded in keel.yaml. Run `keel ai install --tools ...`.',
          );
        }
        final skills = argResults!['skills'] as String?;
        installAi(
          config: config,
          tools: config.aiTools,
          onlySkills: skills?.split(',').map((e) => e.trim()).toList(),
          force: argResults!['force'] as bool,
          dryRun: argResults!['dry-run'] as bool,
          log: out,
        );
      });
}

class _AiList extends ProjectCommand {
  _AiList({super.out});

  @override
  String get name => 'list';

  @override
  String get description => 'Lists the bundled skills and rules.';

  @override
  Future<int> run() => guard(() async {
        final bundle = loadAiBundle();
        out('Rules (always on):');
        for (final rule in bundle.rules) {
          out('  ${rule.name}: ${rule.description}');
        }
        out('');
        out('Skills:');
        for (final skill in bundle.skills) {
          out('  ${skill.name}');
        }
      });
}
