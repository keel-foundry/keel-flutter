<h1 align="center">
  <img src="docs/images/banner.png" width="100%" alt="Keel: the backbone of a Flutter app, modular, tested and steady">
</h1>

<p align="center"><img src="docs/images/badges.png" height="30" alt="Flutter 3.44 or newer, Dart 3.12 or newer, for Windows, macOS and Linux, MIT license"></p>

<p align="center"><strong>Start a Flutter app on a structure that holds, and keep it that way as it grows.</strong></p>

<p align="center">
  <a href="#one-structure">One structure</a> &nbsp;·&nbsp;
  <a href="#one-command">One command</a> &nbsp;·&nbsp;
  <a href="#playbooks">Playbooks for AI</a> &nbsp;·&nbsp;
  <a href="#getting-started">Getting started</a> &nbsp;·&nbsp;
  <a href="docs/guide.md">Full guide</a> &nbsp;·&nbsp;
  <a href="README.pt-BR.md">Português</a>
</p>

<img src="docs/images/features.png" width="100%" alt="What Keel gives you: a modular workspace, features in one command, a design system, playbooks for AI, no vendor inside, keel doctor, CI and pull request checks, and code that is yours">

<a id="one-structure"></a>

## <img src="docs/images/icon-layers.png" width="32" align="top" alt=""> One structure

A ship's keel holds it steady while wind, waves and cargo change. Here that is the core: small packages that every feature shares. Features never import each other, so each one can grow, or go, on its own.

<img src="docs/images/structure.png" width="100%" alt="The workspace: the app on top, one package per feature in the middle, and the eight core modules at the bottom">

<a id="one-command"></a>

## <img src="docs/images/icon-terminal.png" width="32" align="top" alt=""> One command

`keel feature` writes every layer of a screen, with its route and tests, and connects it to the app.

<img src="docs/images/terminal.png" width="100%" alt="The output of keel feature orders: 16 files created and the feature registered in the app">

<table>
  <tr>
    <td width="33%" valign="top"><b><code>keel component</code></b><br>A design system component, with its test and its page in the storybook.</td>
    <td width="33%" valign="top"><b><code>keel core</code></b><br>A module without screens, for what several features share.</td>
    <td width="33%" valign="top"><b><code>keel doctor</code></b><br>Checks that the project still follows the conventions.</td>
  </tr>
</table>

<a id="playbooks"></a>

## <img src="docs/images/icon-spark.png" width="32" align="top" alt=""> Playbooks for AI

Your AI assistant gets the same rules as your team. They are written once, and `keel ai install` puts them where each tool reads. What you write in those files stays when you update.

**Starting from an idea?** Ask your assistant to use the [`project-kickoff`](ai/skills/project-kickoff/SKILL.md) playbook. It goes in order, and waits for your ok at each step: product, map of the screens, layout, technology, tasks, and only then code. Each step becomes a page in your `docs/`.

**Is the screen good enough?** The [`design-review`](ai/skills/design-review/SKILL.md) playbook grades a drawing or a finished screen from 0 to 10, against published usability and accessibility criteria, and says what to fix. The target is 9 or more in every area.

<img src="docs/images/playbooks.png" width="100%" alt="Where the skills and rules go for Claude Code, Kiro, GitHub Copilot, Cursor, Codex and others">

## <img src="docs/images/icon-plug.png" width="32" align="top" alt=""> Yours from the first day

Keel is a tool, not a library: nothing in your app imports it, and updating Keel never changes your code. Analytics, logs and feature flags are contracts, so you [plug in the service you want](docs/plugging-providers.md) without touching a feature.

<a id="getting-started"></a>

## <img src="docs/images/icon-download.png" width="32" align="top" alt=""> Getting started

With Flutter 3.44 or newer. Last tested with 3.50.0, on Windows.

```bash
dart pub global activate --source git https://github.com/keel-foundry/keel-flutter
keel init my_app --org com.acme --ai claude,copilot --ci
cd my_app
keel feature orders --context sales --with-tests
flutter pub get
dart run melos generate
cd my_app && flutter run
```

If `keel` is not found, add `~/.pub-cache/bin` to your `PATH` (on Windows, `%LOCALAPPDATA%\Pub\Cache\bin`). The [full guide](docs/guide.md) has every command and option.

---

<sub>Built on flutter_bloc, get_it, go_router, dio, retrofit, freezed and Melos. Ideas and fixes are welcome: see [CONTRIBUTING](CONTRIBUTING.md) and the [ROADMAP](ROADMAP.md). [MIT](LICENSE) license.</sub>
