import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'config.dart';
import 'fs_utils.dart';
import 'template.dart';

/// Tools the playbooks can be installed for.
const aiToolNames = ['agents', 'kiro', 'claude', 'copilot', 'cursor', 'codex'];

const _beginMarker = '<!-- keel:begin -->';
const _endMarker = '<!-- keel:end -->';
const _manifestPath = '.keel/manifest.json';

/// Parses a comma separated tool list (`kiro,claude` or `all`).
List<String> parseAiTools(String raw) {
  final names = raw
      .split(',')
      .map((e) => e.trim().toLowerCase())
      .where((e) => e.isNotEmpty)
      .toList();
  if (names.contains('all')) return [...aiToolNames];
  for (final name in names) {
    if (!aiToolNames.contains(name)) {
      throw KeelException(
        'Unknown AI tool "$name". Choose from: ${aiToolNames.join(', ')}, all.',
      );
    }
  }
  return names.toSet().toList();
}

/// A skill: a folder with a `SKILL.md` (Agent Skills format) and any
/// supporting files.
class AiSkill {
  const AiSkill({
    required this.name,
    required this.description,
    required this.files,
  });

  final String name;
  final String description;

  /// Path inside the skill folder -> content.
  final Map<String, String> files;
}

/// An always-on rule, installed in whichever format the tool understands.
class AiRule {
  const AiRule({
    required this.name,
    required this.title,
    required this.description,
    required this.body,
  });

  final String name;
  final String title;
  final String description;
  final String body;
}

class AiBundle {
  const AiBundle({required this.skills, required this.rules});

  final List<AiSkill> skills;
  final List<AiRule> rules;
}

({Map<String, Object?> meta, String body}) _splitFrontmatter(String text) {
  final match =
      RegExp(r'^---\r?\n([\s\S]*?)\r?\n---\r?\n?([\s\S]*)$').firstMatch(text);
  if (match == null) return (meta: const {}, body: text);
  final yaml = loadYaml(match.group(1)!);
  final meta = <String, Object?>{
    if (yaml is YamlMap)
      for (final e in yaml.entries) '${e.key}': e.value,
  };
  return (meta: meta, body: match.group(2)!);
}

String _oneLine(Object? value) =>
    '${value ?? ''}'.replaceAll(RegExp(r'\s+'), ' ').trim();

/// Reads the bundled skills and rules from `ai/`.
AiBundle loadAiBundle({Directory? root}) {
  final base = Directory(p.join((root ?? packageRoot()).path, 'ai'));
  final skills = <AiSkill>[];
  final skillsDir = Directory(p.join(base.path, 'skills'));
  if (skillsDir.existsSync()) {
    final dirs = skillsDir.listSync().whereType<Directory>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final dir in dirs) {
      final skillFile = File(p.join(dir.path, 'SKILL.md'));
      if (!skillFile.existsSync()) continue;
      final meta = _splitFrontmatter(skillFile.readAsStringSync()).meta;
      final files = <String, String>{};
      for (final file in dir.listSync(recursive: true).whereType<File>()) {
        files[p.posix.joinAll(p.split(p.relative(file.path, from: dir.path)))] =
            withUnixLineEndings(file.readAsStringSync());
      }
      skills.add(
        AiSkill(
          name: p.basename(dir.path),
          description: _oneLine(meta['description']),
          files: files,
        ),
      );
    }
  }
  final rules = <AiRule>[];
  final rulesDir = Directory(p.join(base.path, 'rules'));
  if (rulesDir.existsSync()) {
    final files = rulesDir
        .listSync()
        .whereType<File>()
        .where(
          (f) => f.path.endsWith('.md'),
        )
        .toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final file in files) {
      final parts = _splitFrontmatter(
        withUnixLineEndings(file.readAsStringSync()),
      );
      final name = p.basenameWithoutExtension(file.path);
      rules.add(
        AiRule(
          name: name,
          title: _oneLine(parts.meta['title'] ?? name),
          description: _oneLine(parts.meta['description']),
          body: parts.body.trim(),
        ),
      );
    }
  }
  return AiBundle(skills: skills, rules: rules);
}

/// What an install did, for reporting.
class InstallReport {
  final written = <String>[];
  final unchanged = <String>[];
  final skipped = <String>[];
}

/// Installs [tools] playbooks in the project at [config].
///
/// Files Keel owns (skills, per-rule files) are tracked in
/// `.keel/manifest.json`. A tracked file you edited, or an untracked file that
/// already exists, is never overwritten unless [force] is set. Instruction
/// files that mix your text with Keel's (`AGENTS.md`, `CLAUDE.md`,
/// `.github/copilot-instructions.md`) only have the block between the
/// `keel:begin`/`keel:end` markers replaced.
InstallReport installAi({
  required KeelConfig config,
  required List<String> tools,
  List<String>? onlySkills,
  bool force = false,
  bool dryRun = false,
  Directory? bundleRoot,
  void Function(String)? log,
}) {
  final bundle = loadAiBundle(root: bundleRoot);
  final skills = onlySkills == null
      ? bundle.skills
      : bundle.skills.where((s) => onlySkills.contains(s.name)).toList();
  if (onlySkills != null) {
    final unknown = onlySkills.where(
      (n) => !bundle.skills.any((s) => s.name == n),
    );
    if (unknown.isNotEmpty) {
      throw KeelException('Unknown skill(s): ${unknown.join(', ')}.');
    }
  }
  final selected = tools.toSet();
  final manifest = _Manifest.load(config.root);
  final report = InstallReport();

  // Skills: one folder per tool family (several tools share .agents/skills).
  final skillDirs = <String>{
    if (selected.any(
      {'agents', 'codex', 'copilot', 'cursor'}.contains,
    ))
      '.agents/skills',
    if (selected.contains('kiro')) '.kiro/skills',
    if (selected.contains('claude')) '.claude/skills',
  };
  for (final dir in skillDirs) {
    for (final skill in skills) {
      for (final entry in skill.files.entries) {
        _writeOwned(
          config: config,
          manifest: manifest,
          path: '$dir/${skill.name}/${entry.key}',
          content: entry.value,
          force: force,
          dryRun: dryRun,
          report: report,
        );
      }
    }
  }

  // Rules.
  if (selected.contains('kiro')) {
    for (final rule in bundle.rules) {
      _writeOwned(
        config: config,
        manifest: manifest,
        path: '.kiro/steering/keel-${rule.name}.md',
        content:
            '---\ninclusion: always\n---\n\n# ${rule.title}\n\n${rule.body}\n',
        force: force,
        dryRun: dryRun,
        report: report,
      );
    }
  }
  if (selected.contains('cursor')) {
    for (final rule in bundle.rules) {
      _writeOwned(
        config: config,
        manifest: manifest,
        path: '.cursor/rules/keel-${rule.name}.mdc',
        content:
            '---\ndescription: ${rule.description}\nalwaysApply: true\n---\n\n'
            '# ${rule.title}\n\n${rule.body}\n',
        force: force,
        dryRun: dryRun,
        report: report,
      );
    }
  }
  final rulesBlock = _rulesBlock(bundle.rules);
  if (selected.any({'agents', 'codex'}.contains)) {
    _writeBlock(
      config: config,
      path: 'AGENTS.md',
      block: '$rulesBlock\n${_skillIndex(skills)}',
      dryRun: dryRun,
      report: report,
    );
  }
  if (selected.contains('claude')) {
    _writeBlock(
      config: config,
      path: 'CLAUDE.md',
      block: rulesBlock,
      dryRun: dryRun,
      report: report,
    );
  }
  if (selected.contains('copilot')) {
    _writeBlock(
      config: config,
      path: '.github/copilot-instructions.md',
      block: rulesBlock,
      dryRun: dryRun,
      report: report,
    );
  }

  if (!dryRun) manifest.save(config.root);

  for (final path in report.written) {
    log?.call('  ${dryRun ? 'would write' : 'write'}: $path');
  }
  for (final path in report.skipped) {
    log?.call('  skip (edited locally, use --force): $path');
  }
  log?.call(
    '${report.written.length} written, ${report.unchanged.length} up to date, '
    '${report.skipped.length} skipped.',
  );
  return report;
}

String _rulesBlock(List<AiRule> rules) {
  final buffer = StringBuffer()
    ..writeln('# Keel rules')
    ..writeln()
    ..writeln(
      'Managed by Keel (`keel ai update`). Put your own instructions outside '
      'this block.',
    );
  for (final rule in rules) {
    buffer
      ..writeln()
      ..writeln('## ${rule.title}')
      ..writeln()
      ..writeln(rule.body);
  }
  return buffer.toString().trimRight();
}

String _skillIndex(List<AiSkill> skills) {
  if (skills.isEmpty) return '';
  final buffer = StringBuffer()
    ..writeln()
    ..writeln('## Skills')
    ..writeln()
    ..writeln(
      'Task playbooks live in `.agents/skills/<name>/SKILL.md`. Read the '
      'matching one before starting the task.',
    )
    ..writeln();
  for (final skill in skills) {
    buffer.writeln('- `${skill.name}`: ${_firstSentence(skill.description)}');
  }
  return buffer.toString().trimRight();
}

String _firstSentence(String text) {
  final match = RegExp(r'^(.+?[.!?])(\s|$)').firstMatch(text);
  return match?.group(1) ?? text;
}

/// The same text with other line endings is not an edit.
String _hash(String content) =>
    sha256.convert(utf8.encode(withUnixLineEndings(content))).toString();

void _writeOwned({
  required KeelConfig config,
  required _Manifest manifest,
  required String path,
  required String content,
  required bool force,
  required bool dryRun,
  required InstallReport report,
}) {
  final file = File(p.join(config.root, path));
  final newHash = _hash(content);
  if (file.existsSync()) {
    final current = _hash(file.readAsStringSync());
    if (current == newHash) {
      manifest.files[path] = newHash;
      report.unchanged.add(path);
      return;
    }
    final tracked = manifest.files[path];
    if (!force && tracked != current) {
      report.skipped.add(path);
      return;
    }
  }
  if (!dryRun) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(content);
    manifest.files[path] = newHash;
  }
  report.written.add(path);
}

void _writeBlock({
  required KeelConfig config,
  required String path,
  required String block,
  required bool dryRun,
  required InstallReport report,
}) {
  final file = File(p.join(config.root, path));
  final wrapped = '$_beginMarker\n$block\n$_endMarker';
  String updated;
  if (!file.existsSync()) {
    updated = '$wrapped\n';
  } else {
    final text = file.readAsStringSync();
    final begin = text.indexOf(_beginMarker);
    final end = text.indexOf(_endMarker);
    if (begin != -1 && end > begin) {
      updated = text.replaceRange(begin, end + _endMarker.length, wrapped);
    } else {
      updated = '${text.trimRight()}\n\n$wrapped\n';
    }
  }
  if (file.existsSync() && file.readAsStringSync() == updated) {
    report.unchanged.add(path);
    return;
  }
  if (!dryRun) {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(updated);
  }
  report.written.add(path);
}

class _Manifest {
  _Manifest(this.files);

  final Map<String, String> files;

  static _Manifest load(String root) {
    final file = File(p.join(root, _manifestPath));
    if (!file.existsSync()) return _Manifest({});
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final files = (json['files'] as Map?)?.cast<String, String>() ?? {};
      return _Manifest({...files});
    } on FormatException {
      return _Manifest({});
    }
  }

  void save(String root) {
    final file = File(p.join(root, _manifestPath));
    file.parent.createSync(recursive: true);
    final sorted = Map.fromEntries(
      files.entries.toList()..sort((a, b) => a.key.compareTo(b.key)),
    );
    file.writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert({
            'keel': keelVersion,
            'files': sorted
          })}\n',
    );
  }
}
