import 'package:args/command_runner.dart';

import '../config.dart';
import '../fs_utils.dart';

/// Base class for commands that run inside an existing Keel project.
abstract class ProjectCommand extends Command<int> {
  ProjectCommand({this.out = _stdout});

  /// Where output lines go. Tests replace it to capture the output.
  final void Function(String line) out;

  KeelConfig? _config;

  /// The project config, discovered from the working directory (or the
  /// `--project` option when the command defines one).
  KeelConfig get config => _config ??= KeelConfig.discover(from: projectDir);

  /// Directory to start looking for `keel.yaml` from. Tests set it.
  String? projectDir;

  /// The single positional argument, or a usage error.
  String requireName(String what) {
    final rest = argResults!.rest;
    if (rest.isEmpty) {
      throw UsageException('Missing $what.', usage);
    }
    if (rest.length > 1) {
      throw UsageException(
          'Unexpected arguments: ${rest.skip(1).join(' ')}', usage);
    }
    return rest.single;
  }

  /// Runs [body] and converts a [KeelException] into an exit code.
  Future<int> guard(Future<void> Function() body) async {
    try {
      await body();
      return 0;
    } on KeelException catch (e) {
      out('error: ${e.message}');
      return e.exitCode;
    }
  }
}

void _stdout(String line) => print(line);
