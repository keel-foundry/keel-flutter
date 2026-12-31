import 'dart:io';

import 'package:path/path.dart' as p;

import 'config.dart';
import 'fs_utils.dart';
import 'template.dart';

/// Copies the GitHub Actions workflows and the PR policy into the project.
///
/// Existing files are kept unless [overwrite] is set.
void installCi({
  required KeelConfig config,
  bool overwrite = false,
  Directory? bundleRoot,
  void Function(String)? log,
}) {
  final root = bundleRoot ?? packageRoot();

  final workflows = Directory(p.join(root.path, 'workflows'));
  for (final file in workflows.listSync().whereType<File>()) {
    if (!file.path.endsWith('.yml')) continue;
    writeFile(
      root: config.root,
      path: '.github/workflows/${p.basename(file.path)}',
      content: withUnixLineEndings(file.readAsStringSync()),
      overwrite: overwrite,
      log: log,
    );
  }

  final policy = Directory(p.join(root.path, 'pr-policy'));
  for (final file in policy.listSync(recursive: true).whereType<File>()) {
    final relative =
        p.posix.joinAll(p.split(p.relative(file.path, from: policy.path)));
    if (relative.startsWith('node_modules/')) continue;
    writeFile(
      root: config.root,
      path: '.github/pr-policy/$relative',
      content: withUnixLineEndings(file.readAsStringSync()),
      overwrite: overwrite,
      log: log,
    );
  }
  if (!File(p.join(config.root, '.github', 'CODEOWNERS')).existsSync()) {
    log?.call(
      '  note: add .github/CODEOWNERS so changes to workflows and the PR '
      'policy need a trusted reviewer.',
    );
  }
}
