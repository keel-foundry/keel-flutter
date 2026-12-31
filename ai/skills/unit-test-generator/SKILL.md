---
name: unit-test-generator
description: >-
  Writes and reviews Dart/Flutter tests following the Keel conventions:
  English descriptions, GIVEN/WHEN/THEN groups, Arrange/Act/Assert phases and
  mocktail. Covers unit tests (use case, repository, data source, cubit/bloc,
  model, validator, helper) and feature navigation tests (route registration
  and real navigation with go_router). Use when asked to write tests, cover a
  class, test a feature's navigation, migrate tests to the standard, or review
  whether a test follows it.
---

# Skill: unit-test-generator

Writing the content of a test is judgment: what to assert, the mocks and the
scenarios depend on the class under test. Only the fixed structure of the
per-screen navigation tests and the view model test is generated
(`keel feature --with-tests`); you fill in the TODOs. A generated skeleton must
never be left without an `expect`.

## Principles

1. The standard is mandatory: English descriptions, GIVEN/WHEN/THEN groups, AAA phases, `mocktail`. A new test using `mockito` or non-English descriptions is out of standard.
2. Creating a test file is free. If production code must change to become testable, show the proposal and wait for approval.
3. After writing a test, run `flutter test <file>` and `flutter analyze <file>` and fix what breaks before saying it is done.
4. Do not inflate coverage: test behavior only.

## What to test

| Layer | Test? |
| --- | --- |
| use cases, repositories, data sources / API services | yes |
| cubits / blocs / view models | yes (most regressions show up here) |
| models with `fromJson` / `toJson` | yes |
| validators, helpers with logic | yes |
| feature navigation (routes and real navigation) | yes |
| full-screen UI flows | no: component widget tests or integration tests |
| DTOs with only fields, trivial getters, generated code | no |

A "simple" class that gains an `if`, a `switch` or exception handling changes category and deserves a test.

**Isolated vs. sociable.** Default is isolated: mock the direct collaborator (use cases, blocs, validators). In the data layer, a sociable test uses the real data source, repository and model and mocks only the HTTP boundary, feeding a fixture faithful to the contract: it catches contract drift. Do not extend sociable tests to use cases or blocs.

## Structure and naming

- Test files mirror the code: `lib/<dir>/<name>.dart` has `test/<dir>/<name>_test.dart`. A scenario suffix after `_` is allowed (`<screen>_page_navigation_test.dart`), the directory never changes. Nested objects are tested in their parent's test file. A sociable or contract test is named after the code under test.
- The outermost `group` names the class; then `group('GIVEN ...')`, `group('WHEN ...')`, `test('THEN ...')`. The GIVEN may be omitted for pure helpers.
- Phases are marked `// Arrange`, `// Act`, `// Assert`, or `// Act & Assert` when calling the code is already the assertion. Never merge them as `// Arrange / Act`. One Act per test.

```dart
void main() {
  late AcceptTermsUseCase useCase;
  late TermsRepositoryMock repositoryMock;

  setUp(() {
    repositoryMock = TermsRepositoryMock();
    useCase = AcceptTermsUseCase(repositoryMock);
  });

  group('AcceptTermsUseCase', () {
    group('GIVEN a valid term id', () {
      group('WHEN the repository accepts it', () {
        test('THEN it returns a success result', () async {
          // Arrange
          when(() => repositoryMock.accept('t1'))
              .thenAnswer((_) async => const Result.success(null));

          // Act
          final result = await useCase('t1');

          // Assert
          expect(result.isSuccess, isTrue);
          verify(() => repositoryMock.accept('t1')).called(1);
        });
      });
    });
  });
}
```

## mocktail

```dart
class TermsRepositoryMock extends Mock implements TermsRepository {}

when(() => mock.load()).thenAnswer((_) async => Result.success(model));
when(() => mock.load()).thenAnswer((_) async => Result.error(Exception('x')));
when(() => mock.sound()).thenThrow(Exception('oops'));
setUpAll(() => registerFallbackValue(FakeModel())); // non-primitive types in any()
verify(() => mock.load()).called(1);
verifyNever(() => mock.save(any()));
```

Assert a `Result` through `isSuccess`, `isError`, `valueOrNull` and `errorOrNull`. Shared mocks go in `test/shared/mocks/`. Close blocs in `tearDown`.

## blocTest

The parameters of `blocTest` are already the AAA phases, so add no phase comments inside it. `setUp` holds all stubbing, `build` only constructs the cubit, `act` triggers, `expect` / `verify` assert. Never put `when(...)` inside `build`.

## Navigation tests (go_router)

Every feature with navigation has two tests.

1. **Unit** (`test/core/navigation/<feature>_navigation_test.dart`): the expected paths are registered, the route count did not change by accident, and `GoRouteWithArgs` routes use the right type.
2. **Widget** (`test/screen/<screen>/presentation/page/<screen>_page_navigation_test.dart`): a real `GoRouter` with the feature route plus **stub destinations** (`Text('Destination')`). Tap the action, `pumpAndSettle()`, assert the destination, path parameters (`state.pathParameters`) and typed `extra` arrive. For pop, navigate, tap `BackButton`, settle and assert the previous screen is back.

Do not test what the `navigation` package already covers (`AppRoute.resolve`, route sorting).

## Tracking in a view model

Every view model receives a `ScreenScopedTracking`. Mock `ScreenScopedAnalytics` and `ScreenScopedObservability`, build a real `ScreenScopedTracking` from them (do not mock the tracking itself) and verify only what the view model forwards: `screen_view` and the component events on success, the error log on failure. Rules about the screen context belong to the `analytics`, `observability` and `tracking` modules' own tests. `observability` is a `dev_dependency` of the feature only for the mock. `keel feature --with-tests` generates this test; see skill `tracking-assistant`.

For code that reads flags, use a real `FeatureFlags` over an `InMemoryFlagsProvider` and cover the flag served, off and absent (skill `feature-flags-assistant`).

## Anti-patterns

- A test without `expect`, or with more than one Act.
- `when(...)` inside `blocTest.build`.
- Commented-out tests or an empty `main()`.
- `mockito` or non-English descriptions in new tests.
- State leaking between tests (missing `setUp` / `tearDown`).
- Mocking `GoRouter`; testing navigation inside the view model test; forgetting `pumpAndSettle()`; using the real page with full DI as a navigation destination.
- Registering a route only to be able to test or preview a widget.
- Declaring `mocktail` or `bloc_test` in the pubspec without using it.

## Checklist

- [ ] File mirrors the code and ends in `_test.dart`.
- [ ] English GIVEN/WHEN/THEN, class in the outer group.
- [ ] AAA markers valid; one Act per test.
- [ ] `mocktail`; fallback values registered for non-primitive `any()`.
- [ ] Every new view model, cubit, use case and repository implementation has a test.
- [ ] `flutter test` and `flutter analyze` pass.
