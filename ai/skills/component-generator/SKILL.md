---
name: component-generator
description: >-
  Creates a design system component in a Keel workspace and exports it from the
  barrel, in one flow. Use when asked to "create a component", "add an
  atom/molecule/organism", or "add a button/input/card to the design system".
  The widget, barrel export and widget test come from `keel component`; this
  skill covers the judgment: choosing the layer, the component's real API and
  the tokens. To create the design_system module itself use
  core-module-generator.
---

# Skill: component-generator

| Work | Who |
| --- | --- |
| Widget in the layer folder, alphabetical barrel export, widget test, story in the storybook (`sample/<app>_design_system_sample_app`) registered in `allStories` | `keel component` |
| One story variant per relevant state | you |
| Choosing the layer | you (ask when unsure) |
| Real API (props, state, variants) | you |
| Using tokens instead of raw values, adding a missing token | you |

## Choosing the layer (Atomic Design)

| Layer | What it is | Examples |
| --- | --- | --- |
| `atoms` | basic, indivisible | primary button, input field |
| `molecules` | atoms composed with one responsibility | search field (input + icon), card with button |
| `organisms` | a screen section built from molecules and atoms | full form, account header |

When in doubt, ask the developer: the layer defines the folder.

## Flow

```bash
keel component Card --layer atoms
keel component SearchField --layer molecules --description "A search input with a leading icon."
keel component Banner --layer organisms --no-test
```

The class is `<Prefix><Name>` (the prefix comes from `ds_prefix` in `keel.yaml`, default `Ds`; a prefix you already typed is not duplicated). Then:

1. Replace the generated skeleton (`title` / `onTap`) with the real props. Use a `StatefulWidget` only for internal state.
2. Use tokens (`DsColors`, `DsSpacing`, `DsRadius`, `DsTypography`). When a token is missing, add it to `lib/tokens/` instead of hardcoding a value.
3. Adapt the widget test to the real behavior.
4. Enrich the story: one `StoryVariant` per state a user can reach (enabled, disabled, loading, error, empty, long text), with a short description when it is not obvious. `StoryLayer` must match the folder. Use `--no-story` only when the project has no storybook.
5. Validate: `flutter analyze` in `module/core/design_system` and in the storybook, and the tests of both. Run the storybook (`flutter run` in the sample app) and check the component with the right layer badge.

Guidelines for tokens, theming, accessibility and evolution are in
`core-module-generator/references/design-system.md`.

## Conventions

- Class prefix on every public class; file `<prefix>_<name>.dart` in `snake_case`.
- The design system depends only on `flutter`. The direction is always `feature -> design_system`.
- Only what the barrel exports is public. Flat layout, no `lib/src/`.
- Named parameters when there are two or more.

## Checklist

- [ ] Layer matches the folder.
- [ ] Real API, no raw colors, spacing or text styles.
- [ ] Barrel export present and alphabetical.
- [ ] Story registered in `allStories` (alphabetical), with variants for the real states.
- [ ] Widget test covers the real behavior.
- [ ] `flutter analyze` is clean; no `build/` staged.
