// Draws the images of the README, in docs/images.
//
// Run it from the root of the repository with the path of a browser based on
// Chromium (Chrome, Edge):
//
//   dart run tool/readme_images.dart "<path of the browser>"
import 'dart:io';

const _accent = '#ff6b4a';

const _style = '''
* { box-sizing: border-box; margin: 0; }
html, body { background: transparent; overflow: hidden; }
body { font-family: 'Segoe UI', 'Inter', 'Helvetica Neue', sans-serif; color: #fafafa; }
.card { background: #0f1319; border: 2px solid #29303b; border-radius: 28px; }
.soft { color: #a1a8b3; }
.accent { color: $_accent; }
.mono { font-family: 'Cascadia Mono', 'Consolas', 'Menlo', monospace; }
.tile { display: flex; align-items: center; justify-content: center;
  background: #2b1712; border: 2px solid #6b3325; border-radius: 16px; }
svg.icon { fill: none; stroke: $_accent; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round; }
''';

const _icons = {
  'layers':
      '<path d="M12 3l9 5-9 5-9-5z"/><path d="M3 12.5l9 5 9-5"/><path d="M3 17l9 5 9-5"/>',
  'terminal': '<path d="M5 7l5 5-5 5"/><path d="M13 17h6"/>',
  'spark':
      '<path d="M11 3l2 6 6 2-6 2-2 6-2-6-6-2 6-2z"/><path d="M19 16v5M16.5 18.5h5"/>',
  'plug':
      '<path d="M9 3v5M15 3v5M6 8h12v3a6 6 0 0 1-12 0z"/><path d="M12 17v4"/>',
  'download': '<path d="M12 4v11M7 10.5l5 5 5-5M5 20h14"/>',
  'route':
      '<circle cx="6" cy="19" r="2.5"/><circle cx="18" cy="5" r="2.5"/><path d="M8.500 19H15a3.500 3.500 0 0 0 0-7H9a3.500 3.500 0 0 1 0-7h6.500"/>',
  'palette':
      '<rect x="4" y="4" width="7" height="7" rx="1.500"/><circle cx="16.500" cy="7.500" r="3.500"/><path d="M7.500 13.500l4 7h-8z"/><rect x="13.500" y="14" width="6.500" height="6.500" rx="1.500"/>',
  'check':
      '<circle cx="12" cy="12" r="9"/><path d="M8 12.500l2.800 2.800L16 9.500"/>',
  'key':
      '<circle cx="8" cy="15" r="4.500"/><path d="M11.500 11.500L20 3M16 7l3 3"/>',
};

String _icon(String name, int size) =>
    '<svg class="icon" width="$size" height="$size" viewBox="0 0 24 24">${_icons[name]}</svg>';

/// A boat whose sails are the features, whose hull is the app and whose keel is
/// the core.
String _boat() {
  final gaps = [
    for (final y in [180, 265]) '<path d="M150 ${y}H720"/>',
    '<path d="M330 80V360M255 80V360M530 80V360M610 80V360"/>',
  ].join();
  return '''
<svg width="900" height="756" viewBox="0 0 900 756">
  <defs>
    <linearGradient id="sail" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#f4f6f8"/><stop offset="1" stop-color="#aab6c6"/></linearGradient>
    <linearGradient id="sea" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#1b5a78" stop-opacity=".75"/><stop offset="1" stop-color="#0b2233" stop-opacity=".15"/></linearGradient>
    <linearGradient id="keel" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0" stop-color="#ff8a5c"/><stop offset="1" stop-color="#f0492b"/></linearGradient>
    <linearGradient id="fade"><stop offset="0" stop-color="#000"/><stop offset=".3" stop-color="#fff"/></linearGradient>
    <mask id="shore"><rect width="900" height="756" fill="url(#fade)"/></mask>
    <mask id="blocks"><rect width="900" height="756" fill="#fff"/>
      <g stroke="#000" stroke-width="7" fill="none">$gaps</g></mask>
  </defs>
  <rect y="430" width="900" height="326" fill="url(#sea)" mask="url(#shore)"/>
  <g mask="url(#blocks)" fill="url(#sail)">
    <path d="M414 85V350H178Q330 250 414 85z"/><path d="M438 60V350H700Q560 235 438 60z"/>
  </g>
  <path d="M426 45V392" stroke="#d5dbe3" stroke-width="7" stroke-linecap="round"/>
  <path d="M392 455H500L516 632H410z" fill="url(#keel)"/>
  <rect x="352" y="622" width="216" height="38" rx="19" fill="url(#keel)"/>
  <path d="M628 450H668L660 552H636z" fill="#46566a"/>
  <path d="M140 384H728L700 440Q560 482 420 480Q240 474 140 384z" fill="#e8ecf1"/>
  <path d="M187 428Q272 477 420 480Q560 482 700 440L706 428z" fill="#8f9eb2"/>
  <path d="M0 430q25-10 50 0t50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0 50 0"
    fill="none" stroke="#7cc4de" stroke-width="3" opacity=".8" mask="url(#shore)"/>
  <g fill="none" stroke="#7d8795" stroke-width="2">
    <path d="M622 262H742"/><path d="M700 402H742"/><path d="M580 641H742"/></g>
  <g font-size="27" font-weight="600" fill="#fafafa">
    <text x="754" y="271">features</text><text x="754" y="411">app</text>
    <text x="754" y="650" fill="$_accent">core</text></g>
</svg>''';
}

String _banner() => '''
<div class="card" style="width:1800px;height:760px;position:relative;overflow:hidden;border-radius:40px;
  background:radial-gradient(900px 600px at 10% 105%, #3a1a12 0, transparent 70%), radial-gradient(1000px 700px at 85% 0, #123047 0, transparent 75%), #0b0e13">
  <div style="position:absolute;right:0;top:0">${_boat()}</div>
  <div style="position:absolute;left:96px;top:118px">
    <div class="tile" style="width:132px;height:132px;border-radius:30px">
      <svg width="100" height="100" viewBox="0 0 24 24"><path d="M11.300 2.500V11H4.500Q9.500 8 11.300 2.500zM12.700 2V11H19.500Q14.500 7.500 12.700 2z" fill="#fafafa"/>
      <path d="M2.500 12.500H21.500Q19 17 12 17T2.500 12.500z" fill="#fafafa"/><path d="M10.600 17.800H13.400L13.800 20H10.200z" fill="$_accent"/><rect x="7.500" y="19.700" width="9" height="2.600" rx="1.300" fill="$_accent"/></svg></div>
    <div style="font-size:132px;font-weight:700;line-height:1;margin-top:52px;letter-spacing:-3px">Keel</div>
    <div class="soft" style="font-size:42px;line-height:56px;margin-top:22px">The backbone of a Flutter app:<br>modular, tested and steady.</div>
    <div style="display:flex;gap:16px;margin-top:42px;font-size:26px;font-weight:600">
      ${[
      for (final (i, chip)
          in ['Structure', 'Generate', 'Guide', 'Check'].indexed)
        '<span style="padding:9px 25px;border-radius:30px;border:2px solid ${i == 0 ? _accent : '#39414d'};background:#131820" class="${i == 0 ? 'accent' : ''}">$chip</span>'
    ].join()}
    </div>
  </div>
</div>''';

String _badges() {
  const badges = [
    ('Flutter', '3.44+'),
    ('Dart', '3.12+'),
    ('Runs on', 'Windows · macOS · Linux'),
    ('License', 'MIT'),
  ];
  return '<div style="display:flex;gap:18px;font-size:26px;font-weight:600;padding:2px">'
      '${[
    for (final (name, value) in badges)
      '<span class="card" style="border-radius:16px;padding:11px 18px;white-space:nowrap">$name<span class="accent" style="margin-left:20px">$value</span></span>'
  ].join()}</div>';
}

String _features() {
  const cards = [
    (
      'layers',
      'A modular workspace',
      'An app and eight core modules,<br>ready to run'
    ),
    (
      'terminal',
      'Features in one command',
      'Data, domain, presentation,<br>route and tests'
    ),
    ('palette', 'Design system', 'Tokens, components<br>and their storybook'),
    (
      'spark',
      'Playbooks for AI',
      'Ten skills and the rules,<br>for the tools you use'
    ),
    (
      'plug',
      'No vendor inside',
      'Analytics, logs and flags<br>are contracts, not SDKs'
    ),
    ('check', 'keel doctor', 'Finds what drifted from<br>the conventions'),
    (
      'route',
      'CI and pull requests',
      'Workflows and a policy<br>you can configure'
    ),
    ('key', 'The code is yours', 'Nothing in your app<br>depends on Keel'),
  ];
  return '<div style="width:1800px;display:grid;grid-template-columns:repeat(4,1fr);gap:24px">'
      '${[
    for (final (icon, title, text) in cards)
      '<div class="card" style="height:250px;padding:26px"><div class="tile" style="width:60px;height:60px">${_icon(icon, 34)}</div><div style="font-size:29px;font-weight:600;margin-top:20px">$title</div><div class="soft" style="font-size:25px;line-height:34px;margin-top:7px">$text</div></div>'
  ].join()}</div>';
}

String _structure() {
  String box(String name, String text, {String style = ''}) =>
      '<div style="border:2px solid #29303b;background:#161b23;border-radius:18px;padding:17px 22px;$style"><div class="mono" style="font-size:27px;font-weight:600">$name</div><div class="soft" style="font-size:22px;margin-top:4px">$text</div></div>';
  String row(String title, String text, String boxes, {bool accent = false}) =>
      '<div style="display:flex;gap:30px;align-items:center"><div style="width:270px;flex:none"><div style="font-size:31px;font-weight:600" class="${accent ? 'accent' : ''}">$title</div><div class="soft" style="font-size:22px;line-height:29px">$text</div></div><div style="flex:1;display:grid;grid-template-columns:repeat(4,1fr);gap:16px">$boxes</div></div>';
  const dashed = 'border-style:dashed;border-color:#465061';
  const core = 'border-color:#6b3325;background:#1d1513';
  const line =
      '<div style="height:2px;background:#29303b;margin:28px 0"></div>';
  return '<div class="card" style="width:1800px;padding:42px 46px">'
      '${row('App', 'puts everything together', box('my_app', 'router, dependencies and providers', style: 'grid-column:span 4'))}$line'
      '${row('Features', 'one package each', [
            box('orders', 'sales', style: dashed),
            box('catalog', 'sales', style: dashed),
            box('profile', 'account', style: dashed),
            box('…', 'your next one', style: dashed)
          ].join())}$line'
      '${row('Core', 'shared by all of them', [
            for (final (name, text) in [
              ('common', 'results and injection'),
              ('navigation', 'routes between features'),
              ('network', 'dio and retrofit'),
              ('design_system', 'tokens and components'),
              ('analytics', 'a contract'),
              ('observability', 'a contract'),
              ('feature_flags', 'a contract'),
              ('tracking', 'screens and components')
            ])
              box(name, text, style: core)
          ].join(), accent: true)}'
      '</div>';
}

/// The real output of the command, with the list of files shortened.
String _terminal() {
  String create(String file) => '  <span class="soft">create:</span> $file\n';
  String wire(String file, String what) =>
      '  <span class="accent">wire:</span> $file <span class="soft">($what)</span>\n';
  return '<div class="card" style="width:1800px;overflow:hidden">'
      '<div style="height:58px;border-bottom:2px solid #29303b;display:flex;gap:12px;align-items:center;padding-left:28px">${'<i style="width:15px;height:15px;border-radius:8px;background:#39414d"></i>' * 3}</div>'
      '<pre class="mono" style="font-size:25px;line-height:38px;padding:28px 40px 34px">'
      '<span class="accent">\$</span> <b>keel feature orders --context sales --with-tests</b>\n'
      'Scaffolding feature "orders" at module/feature/sales/orders\n'
      '${create('lib/screen/orders/data/service/orders_service.dart')}'
      '${create('lib/screen/orders/domain/repository/orders_repository.dart')}'
      '${create('lib/screen/orders/presentation/page/orders_page.dart')}'
      '${create('test/screen/orders/presentation/viewmodel/orders_view_model_test.dart')}'
      '  <span class="soft">… and 12 more files</span>\n'
      'Wiring (alphabetical insertion):\n'
      '${wire('pubspec.yaml', '+ - module/feature/sales/orders')}'
      '${wire('my_app/pubspec.yaml', '+ orders:')}'
      '${wire('my_app/lib/main.dart', '+ OrdersNavigation()')}'
      '</pre></div>';
}

String _playbooks() {
  const tools = [
    ('Claude Code', '.claude/skills', 'CLAUDE.md'),
    ('Kiro', '.kiro/skills', '.kiro/steering'),
    ('GitHub Copilot', '.agents/skills', '.github/copilot-instructions.md'),
    ('Cursor', '.agents/skills', '.cursor/rules'),
    ('Codex and others', '.agents/skills', 'AGENTS.md'),
  ];
  String row(String a, String b, String c, {bool head = false}) =>
      '<div style="display:grid;grid-template-columns:1fr 1fr 1.2fr;font-size:27px;padding:21px 0;${head ? 'font-weight:600' : 'border-top:2px solid #29303b'}"><span style="font-weight:600">$a</span><span class="${head ? 'accent' : 'mono soft'}">$b</span><span class="${head ? 'accent' : 'mono soft'}">$c</span></div>';
  return '<div class="card" style="width:1800px;padding:20px 48px">'
      '${row('Your tool', 'Skills', 'Rules', head: true)}'
      '${[
    for (final (tool, skills, rules) in tools) row(tool, skills, rules)
  ].join()}</div>';
}

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/readme_images.dart <browser>');
    exit(64);
  }
  final images = <String, (int, int, String)>{
    'banner': (1800, 760, _banner()),
    'badges': (1084, 64, _badges()),
    'features': (1800, 524, _features()),
    'structure': (1800, 632, _structure()),
    'terminal': (1800, 542, _terminal()),
    'playbooks': (1800, 522, _playbooks()),
    for (final name in ['layers', 'terminal', 'spark', 'plug', 'download'])
      'icon-$name': (
        96,
        96,
        '<div class="tile" style="width:96px;height:96px;border-radius:22px">${_icon(name, 56)}</div>',
      ),
  };
  final output = Directory('docs/images')..createSync(recursive: true);
  final temp = Directory.systemTemp.createTempSync('keel_readme_');
  try {
    for (final MapEntry(key: name, value: (width, height, body))
        in images.entries) {
      final page = File('${temp.path}/$name.html')
        ..writeAsStringSync(
          '<!doctype html><meta charset="utf-8"><style>$_style</style>$body',
        );
      final image = File('${output.absolute.path}/$name.png');
      if (image.existsSync()) image.deleteSync();
      await Process.run(args.single, [
        '--headless',
        '--disable-gpu',
        '--hide-scrollbars',
        '--no-first-run',
        '--user-data-dir=${temp.path}/profile',
        '--default-background-color=00000000',
        '--window-size=$width,$height',
        '--screenshot=${image.path}',
        page.uri.toString(),
      ]);
      if (!image.existsSync()) {
        stderr.writeln('The browser did not draw $name.');
        exitCode = 1;
      }
    }
  } finally {
    try {
      temp.deleteSync(recursive: true);
    } on FileSystemException {
      // The browser may still be closing; the system cleans this directory.
    }
  }
}
