---
title: Code style and done checklist
description: Language, comments, parameters, formatting, testing and definition of done for Keel workspaces.
---

## Language and comments

- Identifiers, file names and comments are in English. Logs are code, not UI: log messages are English, without emoji.
- Comment the minimum. Explain the "why" (a decision, a non-obvious rule), never narrate what the code says. Improve names and reduce complexity before commenting. Do not comment architecture usage (DI, navigation, wiring).
- A comment never cites a task key, a PR number, or a dependency on a merge in another repository ("requires PR X", "depends on task Y"). The task closes and the PR is archived, but the code and its comment live for years, and the reference turns into noise that sends the reader to the tracker to understand one line. Write the technical reason instead ("the hosted macOS images were renamed", not "TASK-123: images were renamed"). That link belongs in the PR description, the commit message or the task. A real technical dependency between two files of the same repository ("keep this key equal to the one in the other file") may stay.
- Structural code (core modules) may document its contract and design decisions.
- User-facing strings may be in the product language, but they should come from the backend or localization files rather than being hardcoded.

## Parameters and constructors

- A function, method or constructor with two or more parameters declares all of them as named (`{...}`), `required` when mandatory. With a single parameter it may be positional, unless it is a `bool`. Exceptions: overrides and callbacks whose signature a third party defines (`build`, `itemBuilder`), generated code, `fromJson`, and `@RestApi` service methods.
- Use private initializing formals: `Foo({required this._repository})`, without repeating the type.
- A value used once goes straight into the call. Keep a variable only when the value must be read at a specific moment (for example before an `await`) and say why in a short comment.

## Formatting and hygiene

- Run `dart format` on every Dart file you edit. Format only the files you changed, never a whole package.
- `build/` and generated output never go to git. Check `git status` before committing.
- Declare only the dependencies a package imports (`dependencies` for `lib/`, `dev_dependencies` for `test/`).
- File names are `snake_case` and match the class they hold.
- Naming of contracts and implementations: tool contract `<Capability>Provider`, tool implementation `<Tool><Contract>`, single implementation `<Contract>Impl` (never combined with a tool name), value source `<Value>Source`, utility implementations `NoOp<Contract>`.

## Tests

- Test files mirror the code: `test/<dir>/<name>_test.dart` for `lib/<dir>/<name>.dart`.
- Descriptions in English, nested `group('GIVEN ...')` and `group('WHEN ...')`, `test('THEN ...')`. The outermost group names the class under test.
- Mark phases with `// Arrange`, `// Act`, `// Assert`, or `// Act & Assert` for a one-line assertion. One Act per test. Every test has an `expect`.
- Use `mocktail`. Use `blocTest` for cubits: stubbing in `setUp`, `build` only constructs.
- New view models, cubits, use cases and repository implementations arrive with a test in the same change.

## Definition of done

A change is done when:

1. It was generated with `keel` where a generator exists, then adapted.
2. `dart run melos generate` ran if it touched annotated code.
3. `flutter analyze` is clean in every package it touched.
4. Tests for new or changed behavior pass (`dart run melos test`).
5. `dart format` was applied to the edited files.
6. `keel doctor` reports no problems.
7. Anything found outside the scope of the change (a bug, dead code) is reported as a separate task, not fixed silently in the same change.
