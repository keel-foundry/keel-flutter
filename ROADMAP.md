# Roadmap

Ideas, roughly in priority order. Open an issue before starting one.

## Optional core modules

Analytics, observability, tracking and feature flags already ship as
vendor-independent modules (a provider contract plus no-op and debug
implementations). More modules that follow the same pattern:

- Ready-made provider packages for popular vendors (Firebase, Sentry, Datadog,
  LaunchDarkly), published separately so the core stays free of vendor SDKs.
- More analytics events (`view_promotion`, `select_promotion`) and an optional
  backend-driven analytics payload with defaults.
- Error handling: an app error type, a mapper and user-facing messages.
- Polling helpers and a session-aware secure storage module.

A `keel module add <name>` command would install optional modules into an
existing workspace.

## CLI

- `keel doctor` rules: unused dependencies, tests mirroring `lib/`, repositories
  depending on other repositories or touching local sources directly.
- `keel feature --use-case`, `--embeddable-section`, and multiple screens per feature.
- A real screens sample app: open each screen in isolation with fixed JSON and
  fake dependencies (today it is a placeholder).
- Move the templates from `package:flutter/material.dart`, which Flutter now marks
  as deprecated, to the `material_ui` package.

## Playbooks

- A skill to generate a `Response` from an OpenAPI schema.
- A skill for migrating a legacy Flutter codebase feature by feature.
- Support for more AI tools as their conventions settle.

## CI

- A PR policy rule for English-only identifiers and comments.
- A reusable workflow so projects do not copy the YAML.
