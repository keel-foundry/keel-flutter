# Module `observability`

Vendor-independent engineering logs. Depends on `flutter` and `get_it`. It never
imports a vendor SDK.

## Must provide

**`LogLevel`**: `debug`, `info`, `warn`, `error`.

**Contract**: `ObservabilityProvider.log({required LogLevel level, required String
message, required Map<String, Object> attributes, Object? error, StackTrace?
stackTrace})`. Implementations must not throw.

**Shipped implementations**: `NoOpObservabilityProvider` and
`DebugPrintObservabilityProvider`.

**`ScreenScopedObservability({provider, screenName, contextAttributes})`** and
`fromScope({getIt, screenName})`: methods `debug`, `info`, `warn`, `error`, all
with named parameters (`message`, `attributes`, and for `warn` / `error` also
`error` and `stackTrace`). It adds `screen_name` (and `contextAttributes`) to
every log and swallows provider errors.

**`ComponentScopedObservability({provider, componentName})`** with `fromScope` and
`bindToScreen(screenName)`, which adds `component_name`.

## Rules

- Messages are fixed, in English, without emoji and without dynamic values. The
  error goes in `error:`, technical identifiers in `attributes` (`snake_case`),
  so a vendor can group equal logs. No personal data.
- `error`: the screen could not do what it should. `warn`: something failed but
  the screen carried on.
- Tests cover: screen name added, error forwarded, throwing provider, component
  binding.
