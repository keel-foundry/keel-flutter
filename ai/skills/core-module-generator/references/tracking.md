# Module `tracking`

Composes the analytics and the observability of a screen or component. Depends on
`analytics`, `observability` and `get_it`.

## Must provide

- **`ScreenScopedTracking({analytics, observability})`**: immutable holder of a
  `ScreenScopedAnalytics` and a `ScreenScopedObservability`.
  `ScreenScopedTracking.fromScope({getIt, screenName, businessContext})` builds both
  with the same screen name.
- **`ComponentScopedTracking({analytics, observability})`** with
  `fromScope({getIt, businessContext, componentName})` and
  `bindToScreen(screenName)`, which returns a `ScreenScopedTracking` bound to the
  host screen.

## Rules

- It only composes: methods and rules belong to the two underlying modules. A class
  that needs one of them may take it directly.
- Every screen's DI module builds a `ScreenScopedTracking` with `screenName:
  scopeName`; the view model sends `screen_view` after the request succeeds and
  logs the failure.
- Tests cover that both trackers get the screen name and that a component binds to
  the host screen.
