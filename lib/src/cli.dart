import 'package:args/command_runner.dart';

import 'commands/ai_command.dart';
import 'commands/ci_command.dart';
import 'commands/component_command.dart';
import 'commands/core_command.dart';
import 'commands/doctor_command.dart';
import 'commands/feature_command.dart';
import 'commands/init_command.dart';
import 'config.dart';

/// Builds the `keel` command runner.
CommandRunner<int> buildRunner({void Function(String line) out = print}) {
  final runner = CommandRunner<int>(
    'keel',
    'Architecture, scaffolding and AI-agent playbooks for Flutter apps.',
  )
    ..addCommand(InitCommand(out: out))
    ..addCommand(FeatureCommand(out: out))
    ..addCommand(CoreCommand(out: out))
    ..addCommand(ComponentCommand(out: out))
    ..addCommand(AiCommand(out: out))
    ..addCommand(CiCommand(out: out))
    ..addCommand(DoctorCommand(out: out));
  runner.argParser.addFlag(
    'version',
    help: 'Prints the Keel version.',
    negatable: false,
  );
  return runner;
}

/// Runs `keel` with [args] and returns the process exit code.
Future<int> runKeel(List<String> args,
    {void Function(String line) out = print}) async {
  final runner = buildRunner(out: out);
  try {
    final results = runner.parse(args);
    if (results['version'] as bool) {
      out('keel $keelVersion');
      return 0;
    }
    return await runner.runCommand(results) ?? 0;
  } on UsageException catch (e) {
    out(e.toString());
    return 64;
  }
}
