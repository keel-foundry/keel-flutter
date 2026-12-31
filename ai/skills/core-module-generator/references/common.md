# Module `common`

Shared building blocks every package may use. Depends only on `flutter`,
`flutter_bloc`, `freezed_annotation` and `get_it`.

## Must provide

**`Result<T>`** (sealed): `Success<T>(value)` and `Error<T>(error: Exception)`.
- Constructors `Result.success(v)` and `Result.error(e)`.
- Getters `isSuccess`, `isError`, `valueOrNull`, `errorOrNull`.
- Pattern matching works: `case Success(:final value)` / `case Error(:final error)`.

**`runCatching<T>(Future<T> Function() action) -> Future<Result<T>>`**: wraps the
result, catches `Exception` and also the Dart `Error` type (a `TypeError` from
deserialization), turning both into `Result.error`. Because `Result` has a class
named `Error`, import `dart:core` with a prefix to name the Dart one.

**Dependency injection**
- `getIt`: the app-wide `GetIt.instance`.
- `AppModule`: `register(GetIt)` and an idempotent `install()`. The app uses it for
  app-wide registrations.
- `FeatureModule`: `scopeName`, `register(GetIt)`, `pushScope()`, `dropScope()`. One
  per screen. `pushScope` is idempotent and calls `getIt.pushNewScope`.
- `FeatureProvider<VM>`: a stateful widget that pushes the module scope in
  `initState`, drops it in `dispose`, and provides the view model with
  `BlocProvider(lazy: false, create: ...)`, resolving it with `getIt<VM>()` and
  calling `onReady(viewModel)` once.

**Session cache**
- `SessionCache`: `session` (a `SessionToken`), `read(key)`, `write(key:, value:,
  session:)`, `remove(key)`, `clear()`.
- `SessionCacheKey<T>(name, {duration})`: typed key, optional time to live.
- `InMemorySessionCache`: `write` is dropped when the given `session` is not the
  current one (a value fetched before a sign-out must not reach the next user);
  `clear()` drops every value and creates a new session; expired values read as
  missing; a key read with another type reads as missing instead of throwing.

**Re-exports** from the barrel: `flutter_bloc`, `freezed_annotation`, `get_it`.

## Rules

- No dependency on any other workspace package.
- Add optional helpers (validators, polling, text parsing) only when two features
  need them.
