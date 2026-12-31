# Module `network`

HTTP client factory and the Retrofit/JSON building blocks. Depends on `dio`,
`retrofit` and `json_annotation`.

## Must provide

- **`NetworkClient.create({baseUrl, headers, interceptors, connectTimeout,
  receiveTimeout})`** returning a configured `Dio` (default `Accept:
  application/json`). Connection settings live here and in the app's registration,
  never in a service.
- **Re-exports** from the barrel: `dio` (hiding `Headers`, which clashes with
  Retrofit's annotation), `json_annotation` and `retrofit`.

## Rules

- The app registers the single `Dio` in its `CoreAppModule`, with the base URL from
  `--dart-define=API_BASE_URL`. Features build their service from `getIt<Dio>()`.
- Add interceptors (authentication, logging, device headers) in this module or the
  app as small classes; keep the factory free of vendor-specific code.
- A `@RestApi` service declares endpoints with a leading `/` and contains no
  mapping, business rule or error handling.
