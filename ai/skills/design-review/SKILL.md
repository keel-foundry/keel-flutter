---
name: design-review
description: >-
  Grades the design and usability of a screen or of a whole app from 0 to 10,
  against published criteria (usability heuristics, WCAG, the quality guidelines
  of the platforms), and says what to fix to reach at least 9. Use when asked to
  review, rate or improve the UI, UX, usability or accessibility of a drawing or
  of a finished screen, or before a new screen goes to the owner for approval.
---

# Skill: design-review

Aim for 10. A screen is ready with **9 or more in every area** and with no open
problem of severity 3 or 4. The grade follows from the problems found, never the
other way around: nobody raises a grade to reach the target.

## Rules

- Whoever drew the screen does not give the final grade. Ask someone else, or a new session of the assistant that starts without the history.
- The reviewer receives the pictures, what each screen is for and the decisions already made. It does not receive the target, the grade of an earlier round or the opinion of who drew it.
- Measure first, judge later. A measured number wins over an opinion.
- Every problem says where it is, which criterion it breaks, its severity and a concrete fix. No fix, no problem.
- Do not invent problems to look demanding, and do not flatter.
- A review suggests. The owner decides, and a refusal with its reason is written down.
- An AI review of pictures misses problems and reports some that do not exist. It does not replace people using the app: say so in the report.

## When

| Moment | What is reviewed |
| --- | --- |
| The drawing is ready, before the approval | The pictures of the screen, in every state |
| The screen is built, before the pull request | Pictures of the running app, and the measures |
| Before a version | The main journeys, from the first opening to the result |

Not at each commit.

## Steps

1. **Gather.** One picture per state: normal, empty, loading, error, long text, large text, small screen, landscape. List what is missing.
2. **Measure** what `references/criteria.md` marks as measured, on every picture or on the running app.
3. **Review** with the reviewer, criterion by criterion, and give each problem a severity.
4. **Grade** with the table below.
5. **Check** each problem against the screen before passing it on. Drop the wrong ones and say how many.
6. **Report** to the owner: grades, problems with the worst first, what cannot be judged yet.
7. **Fix** what the owner chose, and review again with a new reviewer. Stop when every area reaches 9, or when what is left was refused by the owner.

After two rounds without reaching 9, stop drawing over the same idea and bring the
owner a different one.

## Severity

| Severity | Means |
| --- | --- |
| 0 | Not a problem |
| 1 | Cosmetic: fix if there is time |
| 2 | Minor: slows the person down |
| 3 | Major: many people get stuck or make a mistake |
| 4 | The task cannot be done |

Think of how often it happens, how hard it is to get past, and whether it bothers
once or every time.

## Grade

One grade per area, in half points. The worst open problem of the area sets the
highest grade it can have:

| Open problems in the area | Highest grade |
| --- | --- |
| One of severity 4 | 4 |
| One of severity 3 | 7 |
| Three or more of severity 2 | 8 |
| One or two of severity 2 | 8.5 |
| Only severity 1 | 9.5 |
| None, and tested on the running app with large text and a screen reader | 10 |

| Area | Looks at |
| --- | --- |
| Visual design | Hierarchy, spacing, type, color, balance |
| Consistency | The same thing looks and works the same everywhere |
| Clarity and navigation | Where am I, what can I do, how do I go back |
| Easy to discover | What the screen offers is visible, without a lesson |
| Feedback and errors | What is happening, undo, prevention |
| Accessibility | Sizes, contrast, screen reader, large text, no gesture as the only way |
| Words | Short, plain, the same name for the same thing |
| Character | Someone would recognize the app without the logo |

The final grade is the **lowest** area, not the average: a beautiful screen that
part of the people cannot use is not a 9. A problem that the owner accepted stays
in the report, marked as accepted, and still counts in the grade.

## Decisions already made

Keep them in the blueprint (see the skill `project-kickoff`). When the review
disagrees with one, say it **once**, with the reason and a way to get the same
result that keeps the idea. If the owner keeps the decision, later reviews list it
as accepted and do not argue again.

## Report

Use `references/report-template.md`. Save it where the team keeps the task, not in
the code.
