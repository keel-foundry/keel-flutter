---
name: project-kickoff
description: >-
  Takes a new app from an idea to its first task in the right order: product,
  map of screens, layout, technology, tasks, and only then code. Writes each
  step as a Markdown document in `docs/` and waits for the owner's approval.
  Use when asked to start or plan a new app, to define a first version (MVP),
  to map the screens and navigation (blueprint), or to add a screen or journey
  to an app that has a blueprint.
---

# Skill: project-kickoff

Changing a drawing costs minutes; changing a finished screen costs days. So the
decisions come before the code, one at a time, and each is written down.

## Rules

- One step at a time. Do not start the next one before the owner approves the current one.
- Bring a recommendation with its reason, not only questions. The owner decides.
- An idea that appears on the way goes to the backlog. It does not start work.
- Never invent a rule of the product. Mark it as an open question.
- No paid tool is needed. Use whatever the team already has to draw.
- Small project, small documents: a step may be half a page, but it is not skipped.

## The order

| Step | Answers | Document |
| --- | --- | --- |
| 1. Product | What is it, for whom, what is in the first version? | `docs/product.md` |
| 2. Map | Which screens exist and how do they connect? | `docs/blueprint.md` |
| 3. Layout | What does each screen look like? | pictures in `docs/blueprint/` |
| 4. Technology | What is it built with, and why? | `docs/decisions/` |
| 5. Tasks | What is done first? | the team's board |

### 1. Product

1. One sentence that says what the app is.
2. Who it is for, what they use today, and why they would switch.
3. What is in the first version, and what is out, with the reason. Every request of the owner appears in one of the two lists.
4. The biggest doubt: what would make the project fail if it did not work. It gets a prototype before the rest is built.
5. What the stores and the services used demand, with links to the official pages.

### 2. Map

Copy `references/blueprint-template.md` to `docs/blueprint.md` and fill it in:

1. A diagram with every screen and the paths between them.
2. For each screen: what it is for, what it has, where it leads, and how it is when empty, loading and with an error.
3. The main journeys, step by step, from opening the app to the result.

An app without screens (a command, a service) gets the journeys only.

### 3. Layout

1. Start with the most important screen. Draw two or three different versions and let the owner choose.
2. Draw the others in the look of the chosen one.
3. Check each drawing on a small and a large screen, in portrait and landscape, with large text, and in the empty, loading and error states.
4. Review the drawings with the skill `design-review` before the owner sees them: 9 or more in every area, aiming for 10.
5. Save the approved picture next to the blueprint. A drawing that was not approved does not stay in the documents.

### 4. Technology

1. Compare at least two options for each important choice: platforms, storage, backend, main libraries. Criteria: fits the product, maintenance, cost, what the team knows.
2. Write the choice, the reason and what was given up in `docs/decisions/`, one page per decision.
3. Decide the basics of security and data before any person uses the app: what is collected, where it is kept, how the app is signed, how errors are known.

### 5. Tasks

1. Cut the first version into tasks that say when they are done and what they depend on.
2. Order: the biggest doubt, the base, the screens, then what is needed to publish.
3. After the owner approves the list, create the workspace with the skill `project-setup`.

## Keeping the blueprint alive

A change that adds, removes or connects a screen updates `docs/blueprint.md` in
the same pull request. If the app and the blueprint disagree, say so and ask
which one is right.

## Keeping the history

`docs/history.md` tells how the product got to what it is. Without it, what was
tried and refused is lost, and someone proposes it again. Copy
`references/history-template.md` when the first version exists or when its first
layout is approved, whichever comes first.

- **When to add:** a round of changes is approved, a version comes out, or something that existed is taken out. In the same pull request.
- **What to write:** what it was, what it became and why, in a few lines. Include what was refused, with the reason the owner gave.
- **Pictures:** before and after, for what people see. Say what is built and what is only drawn.
- **Never invent a reason.** Take it from the tasks, the pull requests and the owner's words. If nobody wrote it down, ask, or write that it is not known.
- A step is not rewritten later. A choice that changes is a new step.

It does not repeat its neighbors, it links to them:

| Document | Answers |
| --- | --- |
| `docs/blueprint.md` | How must the app be today? |
| `docs/decisions/` | Why was this technology or rule chosen, and what were the options? |
| `docs/history.md` | How did we get here, and what did not work? |
| Changelog | What came out in this version? |
