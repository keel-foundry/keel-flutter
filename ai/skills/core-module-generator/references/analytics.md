# Module `analytics`

Vendor-independent product analytics. Depends on `flutter` and `get_it`. It never
imports a vendor SDK.

## Must provide

**Contract**: `AnalyticsProvider.logEvent({required String name, required
Map<String, Object> parameters})` (a `void` interface). Implementations must not
throw.

**Shipped implementations**: `NoOpAnalyticsProvider` (sends nothing) and
`DebugPrintAnalyticsProvider` (prints `[analytics] name parameters`).

**Constants**
- `AnalyticsEventName`: `screen_view`, `select_content`, `view_content` (prefer the
  recommended names of your vendor; never invent a name per feature).
- `AnalyticsParameter`: `screen_name`, `business_context`, `component_name`,
  `content_type`, `item_id`.
- `BusinessContext`: a **closed** enum of the business areas, each with a `value`
  (`general('general')` to start). A new area is added here before the feature that
  needs it.
- `ContentType`: `button`, `card`, `link`, each with a `value`.

**`AnalyticsEvent({name, parameters})`**: immutable, with `AnalyticsEvent.screenView`
(const) and the factories `selectContent({contentType, itemId})` and
`viewContent({contentType, itemId})`.

**`ScreenScopedAnalytics({provider, screenName, businessContext,
contextParameters})`** and `ScreenScopedAnalytics.fromScope({getIt, screenName,
businessContext})`, which resolves the provider from `getIt`.
- `track({AnalyticsEvent? event, Map parameters})`: a `null` event sends nothing.
  Final parameters are `event.parameters`, then `parameters`, then
  `contextParameters`, then `screen_name` and `business_context` last, so the
  screen context can never be overridden.
- Wraps the provider call in try/catch: tracking never breaks a screen.

**`ComponentScopedAnalytics({provider, businessContext, componentName})`** with
`fromScope(...)` and `bindToScreen(screenName)`, which returns a
`ScreenScopedAnalytics` whose `contextParameters` hold `component_name`.

## Rules

- No personal data in any parameter.
- Tests cover: context added and not overridable, `null` event, throwing provider,
  component binding.
- The vendor implementation lives in the app, registered in its `CoreAppModule`.
