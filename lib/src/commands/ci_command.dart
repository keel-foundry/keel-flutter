import '../ci_installer.dart';
import 'base.dart';

/// `keel ci`: installs the GitHub Actions workflows and the PR policy.
class CiCommand extends ProjectCommand {
  CiCommand({super.out}) {
    argParser.addFlag(
      'force',
      help: 'Overwrites files that already exist.',
      negatable: false,
    );
  }

  @override
  String get name => 'ci';

  @override
  String get description =>
      'Installs the GitHub Actions workflows and the PR policy checks.';

  @override
  Future<int> run() => guard(() async {
        installCi(
          config: config,
          overwrite: argResults!['force'] as bool,
          log: out,
        );
      });
}
