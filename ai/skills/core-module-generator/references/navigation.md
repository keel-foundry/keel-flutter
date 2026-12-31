# Module `navigation`

Centralized routing on top of `go_router`. Depends only on `flutter` and
`go_router`.

## Must provide

- **`FeatureNavigation`**: `List<RouteBase> get routes`. Each feature implements it
  (`<Feature>Navigation`) and the app passes all of them to the graph.
- **`AppRoute(path)`**: a path with optional `:param` segments. `resolve(params)`
  returns the path with parameters replaced, or `null` when a parameter is
  missing or empty.
- **`AppRouteWithArgs<T>`**: a route that requires arguments of type `T`.
- **Navigation extension methods** on both: `navigateTo` (push), 
  `replaceAndNavigateTo` (replace) and `cleanStackAndNavigateTo` (go). They take
  `context`, `params` and `args` (required and typed for `AppRouteWithArgs<T>`),
  and do nothing when the path cannot be resolved. `args` travels as `extra`.
- **`GoRouteWithArgs<T>`**: a `GoRoute` whose builder receives `extra` typed as `T`
  (a constructor taking `AppRouteWithArgs<T>`), and an `optional` constructor that
  passes `null` when `extra` is absent or has another type.
- **`NavigationGraph.build({navigations, initialPath, initialArgs, observers})`**:
  returns the app's `GoRouter` with every feature's routes, static paths sorted
  before parametrized ones.
- **Route classes per feature**: `lib/routes/<feature>/<feature>_routes.dart` with
  `abstract final class <Feature>Routes { static const <feature> = AppRoute('/<feature>'); }`
  and, when needed, `args/<feature>_args.dart`. The barrel exports each
  `*_routes.dart` in alphabetical order.

**Re-exports** from the barrel: `go_router`.

## Rules

- A feature navigates to another one only through its `AppRoute`; it never imports
  the other feature.
- Do not register a route that only exists for development or testing.
- Test the graph ordering and `AppRoute.resolve`; features do not repeat those tests.
