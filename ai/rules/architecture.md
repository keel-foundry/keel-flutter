---
title: Flutter architecture
description: Layering, dependency and DI rules for Keel workspaces (Clean Architecture adapted, feature modules, core modules).
---

This is a Keel workspace: a Dart pub workspace (managed with Melos) of small packages.
Stack: `flutter_bloc` (Cubit), `get_it` (DI by scope), `go_router`, `dio` + `retrofit`, `freezed`.

Hierarchy: workspace > module > context > feature > layer.

```
<app>/                      host app: builds the router, installs app-wide modules
<module_path>/core/         shared packages (common, navigation, network, design_system, ...)
<module_path>/feature/      one package per feature, optionally grouped by <context>/
  <feature>/lib/
    core/navigation/<feature>_navigation.dart      FeatureNavigation: the routes
    screen/<screen>/
      data/{datasource,mapper,repository,request,response,service}
      di/<screen>_module.dart                      FeatureModule: one per screen
      domain/{model,repository,usecase}
      presentation/{page,viewmodel,state}
```

Flow, one direction only:
`Page -> ViewModel -> UseCase (optional) -> Repository -> DataSource (optional) -> Service`.

## Layers

- **Page** (`StatelessWidget`): mounts `FeatureProvider<ViewModel>` with its module and triggers the load in `onReady`. It never calls `getIt<T>()`, never creates a view model, never loads in `initState`. The state is the single source of truth. Side effects (navigate, snackbar, dialog) go in a `BlocConsumer` listener, never in `builder`. Use `StatefulWidget` only for widget lifecycle objects (controllers, focus nodes).
- **ViewModel** (`Cubit<State>`): one per screen and owned by that screen. No `BuildContext`, widgets or data-layer types (`Response`, `Dio`). Every `emit` after an `await` is preceded by `if (isClosed) return;`. Never share a view model between screens: pass data through route arguments, a repository with cache, or a flow object in the domain layer.
- **State** (`@freezed`): immutable data describing what the screen shows. Holds domain models only. Transitions are methods (`setLoading`, `setSuccess`, `setError`). One name for the data field, the `setSuccess` parameter and `copyWith`: `model` for one object, the plural domain name for a collection.
- **UseCase** (optional): only when there is real orchestration (several repository calls). `call(...)` returns `Future<Result<T>>`.
- **Repository**: interface in `domain/repository`, implementation in `data/repository`, in separate files. Returns `Result<T>`. It translates data to domain.
- **DataSource** (optional): create one whenever the feature has any local source (session cache, shared preferences, secure storage, database), alone or next to the API. With only a remote source, the repository calls the service directly.
- **Service**: abstract `@RestApi()` class that only declares the HTTP contract. Endpoint paths start with `/`. Connection settings (base URL, timeouts, headers, interceptors) belong to the injected `Dio`, not to the service.
- **Mapper**: extension in `data/mapper` (`toDomain()`).
- **Models**: `Response` and `Request` (data layer, `@freezed` with `fromJson`) and `Model` (domain, `@freezed` without `fromJson`). One file per parent object; nested objects live in the parent's file. A separate file only for objects shared by more than one parent.

## Repository and data source rules

- With a local and a remote source, each sits behind its own DataSource (interface and implementation in separate files) and the repository is the only one that orchestrates them: read local, on a miss call remote, write the success back.
- The local data source only stores and serves values (`read`, `write`). It never receives a callback, and it never calls another data source.
- A repository never depends on another repository. Cache is a local data source, never a repository decorator.
- Any access to `SessionCache`, shared preferences, storage or a database belongs to a local data source, never directly to the repository.
- Read the `session` token before the remote call and pass it to `write`, so a sign-out during the call discards the write. Keep that value in a variable: inlined, it would be read after the `await`.

## Dependency rules

- Contexts talk through public contracts, never through internals of another feature.
- Core modules never depend on feature modules. A specialized core may depend on a more generic one.
- Navigation between features uses the centralized `AppRoute` of the `navigation` package, never an import of another feature.
- **Public surface of a feature**, the only imports allowed from outside its package: `package:<feature>/core/navigation/<feature>_navigation.dart` and, optionally, the barrel `package:<feature>/<feature>.dart` for anything beyond navigation (such as an embeddable section widget). Imports inside the package are free.
- Do not register a route that exists only for development or testing: a registered route reaches production and becomes a contract.
- Do not re-export an internal workspace package from a barrel that consumers already import directly (it creates `ambiguous_import`). Re-export only external dependencies that are part of the public contract.

## Sample apps

`sample/` holds development apps: the design system storybook and the screens sample.
They depend on `design_system` (and, for screens, on features); nothing depends on
them. They do not follow the feature architecture: plain, idiomatic Flutter is
enough. Every new design system component gets a story.

## Dependency injection

- One `FeatureModule` per screen, in `screen/<screen>/di/`, with a `scopeName` and `register(GetIt)`. The scope is pushed when the screen appears and dropped when it goes away.
- Register the view model with `registerLazySingleton` and create services and data sources nested inside that closure, so they only exist once the view model is resolved.
- App-wide objects (the `Dio` client, `SessionCache`) are registered by an `AppModule` in the host.
- The `scopeName` is a contract if analytics or logs use it as the screen name: renaming it breaks historical series.

## Vendors are plugged in, never imported by features

Analytics, logging and feature flags are core modules that define a **provider contract** and nothing vendor-specific: `analytics` (`AnalyticsProvider`), `observability` (`ObservabilityProvider`), `feature_flags` (`FlagsProvider`), composed for screens by `tracking`. A vendor SDK (Firebase, Datadog, Sentry, LaunchDarkly, ...) is wrapped by a provider implementation that lives in the app and is registered in its `CoreAppModule`. Swapping a vendor changes that one registration; features, view models and tests do not change.

- Every screen receives a `ScreenScopedTracking` built in its DI module (`screenName: scopeName`, a `BusinessContext`). The view model sends `screen_view` after the screen's request succeeds and logs the failure. The widget never calls tracking.
- `screen_name`, `component_name` and `business_context` come from the DI only. Events never carry them and never carry personal data.
- Flags are declared once in `AppFlags`, read through `FeatureFlags`, and fall back to their default.
- Skills: `tracking-assistant` and `feature-flags-assistant`.

## What each barrel re-exports

- `common`: `flutter_bloc`, `freezed_annotation` (which re-exports `json_annotation`), `get_it`, `Result`, `runCatching`, DI classes, session cache.
- `network`: `dio` (without `Headers`), `json_annotation`, `retrofit`, `NetworkClient`.
- `navigation`: `go_router`, `AppRoute`, `FeatureNavigation`, `GoRouteWithArgs`, `NavigationGraph`, and the `*Routes` classes.
- `analytics`: `AnalyticsEvent`, `BusinessContext`, `ContentType`, the scoped analytics and the providers. `tracking`: `ScreenScopedTracking`, `ComponentScopedTracking`.

Import consequences: a Response imports `common` (not `network`); Model, State, ViewModel, Repository, DI and Page import `common`; a Service imports `network`.

## Code generation

Never run a bare `build_runner build` at the workspace root or in a package without a filter. Use `dart run melos generate`, which runs it only in packages that depend on `build_runner`.

## Creating things

Do not create modules, features or components by hand. Use `keel feature`, `keel core` and `keel component`, then adapt the generated code. The generators keep the files, the workspace list and the wiring in order. Run `keel doctor` to check the result.
