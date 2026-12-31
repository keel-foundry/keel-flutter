import 'dart:io';

/// The Dart version the templates declare in `environment:`. It decides the
/// style, and `dart format` cannot read it before `flutter pub get`.
const _languageVersion = '3.12';

/// The `lib` and `test` directories that hold the Dart files of [paths].
///
/// Formatting a whole app would also walk `ios/`, where Flutter creates paths
/// that can be too long for Windows.
List<String> dartSourceDirectories(Iterable<String> paths) {
  final directory = RegExp(r'^(?:.+?/)?(?:lib|test)(?=/)');
  return {
    for (final path in paths)
      if (path.endsWith('.dart')) directory.stringMatch(path) ?? path,
  }.toList();
}

/// Runs `dart format` on [paths] (relative to [root]), so what Keel generates
/// is already in the style the project checks.
///
/// Generated code works without it: when Dart cannot be started or fails, it
/// only says so.
void formatDart({
  required String root,
  required List<String> paths,
  required void Function(String line) log,
}) {
  try {
    final result = Process.runSync(
      'dart',
      ['format', '--language-version=$_languageVersion', ...paths],
      workingDirectory: root,
      runInShell: Platform.isWindows,
    );
    if (result.exitCode == 0) return;
  } on ProcessException {
    // Reported below.
  }
  log('  note: `dart format` did not run. Run it on: ${paths.join(' ')}');
}
