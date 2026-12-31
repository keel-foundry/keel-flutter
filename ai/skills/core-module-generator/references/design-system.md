# Module `design_system` and its storybook

Tokens and reusable components, plus the sample app that catalogs them. The module
depends only on `flutter`.

## The module must provide

- **Tokens** in `lib/tokens/`, prefixed (`Ds` by default, configurable): colors,
  spacing on a 4-based scale (`xxs 4 ... xxl 48`), radius (`sm`, `md`, `lg`,
  `pill`) and typography (`heroTitle`, `title`, `body`, `label`, `button`,
  `caption`).
- **Components** by Atomic Design layer in `lib/atoms/`, `lib/molecules/` and
  `lib/organisms/`, file `<prefix>_<name>.dart`, class `<Prefix><Name>`.
- **One barrel**, `lib/design_system.dart`, exporting tokens and components in
  alphabetical order by path.

## Guidelines

**Tokens**
- Name tokens by role, not by value: `primary`, `textSecondary`, `error`, never
  `blue500` at the call site. A raw value in a component is a missing token.
- Colors come in pairs when they sit on each other (`primary` and `onPrimary`), so
  a component never guesses a readable text color.
- Keep the scales short. Spacing and radius use the steps of the scale, not
  in-between numbers; if a design needs one, change the design or extend the scale
  for everyone.
- A token change is a design system change: update the storybook and check every
  component that uses it.

**Theming**
- Components read tokens, so theming (light and dark, or several brands) is done by
  making the tokens resolve from a theme instead of being constants. Do that when a
  second theme is needed, in the design system, without touching features.
- Do not read the Material `Theme` for brand values inside a component; brand values
  come from the tokens.

**Components**
- A component receives data and callbacks and renders. No repository, no view
  model, no navigation, no business rule, no string it should receive.
- Public API is small and named: required parameters first, optional ones with a
  sensible default. A new parameter is added only when a real screen needs it.
- Cover the states a user can reach: enabled, disabled, loading, error, empty, and
  long text. Each state worth showing is a story variant.
- Compose: a molecule is built from atoms, an organism from molecules and atoms.
  Never the other way around.

**Accessibility**
- Interactive components have a tap target of at least 48 x 48 logical pixels.
- Provide a semantic label for any control that has only an icon.
- Text colors keep a contrast ratio of at least 4.5:1 on their background (3:1 for
  large text). Do not convey state by color alone.
- Respect the user's text scale: layouts must not break at 2x text size (WCAG 1.4.4).

**Evolution**
- Prefer adding an optional parameter over changing behavior. To remove or rename
  something, change every usage in the same change; the workspace builds as one.
- Components are generic; a screen-specific widget stays in its feature.

## The storybook (sample app)

`sample/<app>_design_system_sample_app` is a development tool: a catalog that lists
every component and shows its variants. Every project has its own, built from the
project's design system.

- Structure: `lib/stories/story.dart` (`Story`, `StoryVariant`, `StoryLayer`),
  `lib/stories/stories.dart` (the alphabetical `allStories` list), one
  `<prefix>_<name>_story.dart` per component, and `lib/pages/` (the catalog with
  search, and the detail page with the variants).
- Registering a component means creating its story and adding it to `allStories`,
  in alphabetical order. `StoryLayer` must match the component's folder.
- A story has one `StoryVariant` per relevant state, each with a short description
  when it is not obvious.
- Dependency direction: `sample -> design_system`. Nothing depends on a sample and
  samples do not follow the feature architecture: a plain, idiomatic Flutter app is
  enough.
- The catalog app has a widget test: it lists the registered components, filters on
  search, shows an empty state and opens the variants.

## The screens sample

`sample/<app>_screens_sample_app` is meant to become a catalog of the app's screens,
each opened in isolation, bypassing the sign-in journey and replacing the network
with fixed JSON. It starts as a placeholder. When you build it, give each feature a
screen entry (a name and a builder that registers the screen's dependencies with
fakes), list them in one place like the stories, and keep the same dependency
direction.

## Rules

- The design system never depends on a feature or another workspace package.
- Each component has a widget test of its real behavior.
