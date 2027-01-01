# Criteria

Measured items have a number: check them with a tool or a widget test, not by eye.
The others are questions for the reviewer.

## Measured

| What | Minimum | Source |
| --- | --- | --- |
| Touch area | 48 x 48 dp on Android, 44 x 44 pt on iOS | Android accessibility, Apple Human Interface Guidelines |
| Contrast of text | 4.5:1; 3:1 for large text (24 px, or 18.66 px bold) | WCAG 2.2, 1.4.3 |
| Contrast of icons, borders of controls and states | 3:1 | WCAG 2.2, 1.4.11 |
| Contrast of text over a picture | The same, measured on the lightest and on the darkest picture | WCAG 2.2, 1.4.3 |
| Text at 200% | Nothing cut or overlapped, everything reachable | WCAG 2.2, 1.4.4 |
| Name for the screen reader | Every control and every picture that informs | WCAG 2.2, 4.1.2 and 1.1.1 |
| Dragging | The same result with taps only | WCAG 2.2, 2.5.7 |
| Color | Never the only sign of a state | WCAG 2.2, 1.4.1 |
| Smallest text | 12 sp | Recommendation of this playbook |

In Flutter, the test package has `androidTapTargetGuideline`,
`iOSTapTargetGuideline`, `labeledTapTargetGuideline` and `textContrastGuideline`:

```dart
testWidgets('WHEN the page opens THEN it meets the guidelines', (tester) async {
  final handle = tester.ensureSemantics();
  await tester.pumpWidget(const MaterialApp(home: OrdersPage()));

  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
  handle.dispose();
});
```

## Judged: the ten usability heuristics

From Jakob Nielsen (Nielsen Norman Group), with what to look for on a phone.

1. **Visibility of status.** Is it clear what is playing, loading, selected or saved? Does a button that is already on look on?
2. **Match with the real world.** Would a person outside the team understand every word? Do icons mean what they mean in other apps?
3. **Control and freedom.** Is there a way back and an undo? Can a tap by mistake lose something?
4. **Consistency.** Do two things that look the same do the same? Is each thing called by one name?
5. **Prevention of errors.** Is what deletes or replaces apart from the rest, and confirmed or undone?
6. **Recognition, not memory.** Is every action visible, or is it behind a gesture, a long press or an icon without a name?
7. **Speed for who uses it daily.** Are the most frequent actions one tap away? Does it still work with thousands of items (sort, filter, fast scroll)?
8. **Only what matters.** Does each element deserve its place? Is there one main action?
9. **Help with errors.** Does the message say what happened and what to do now?
10. **Help.** Is the first use clear without a tour?

## Judged: the phone itself

- Do the screens respect the status bar, the gesture bar, the cutout and the keyboard?
- Are the frequent actions within reach of the thumb?
- Does the back gesture always do what the person expects?
- Do the empty, loading and error states exist, and do they say the next step?
- With reduced motion on, does the screen say the same without the animation?
- With long names, missing pictures and another language, does the layout hold?

## The same thing, the same way

One screen alone can look right and still not match the others. With more than one
screen ready, put them side by side and compare:

- **Gestures.** A tap does the main thing of the item, and a long press opens the
  same menu as its "more" icon. Both hold on every screen.
- **Undo.** What changes something the person keeps is said in a message that can
  take it back. Taking it back keeps what was changed after it.
- **Top of the screen.** Title, way back and actions in the same place.
- **Order.** The same tabs, filters and menu options in the same order.
- **Empty, loading and error.** The same look, with the next step.
- **Words.** One name for each thing, and one explanation for each task.
- **Sizes.** The same role in the same size of text, from the design system.

## A gesture that nobody sees

A swipe or a long press is a shortcut, never the only way. Before adding a button
that spoils the screen, try in this order:

1. A menu that already exists on other screens, opened by a small "more" icon.
2. The element itself, when a tap on it is still free.
3. A visible button.

## Sources

- [Ten usability heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/)
- [Severity of usability problems](https://www.nngroup.com/articles/how-to-rate-the-severity-of-usability-problems/)
- [How to conduct a heuristic evaluation](https://www.nngroup.com/articles/how-to-conduct-a-heuristic-evaluation/)
- [WCAG 2.2](https://www.w3.org/TR/WCAG22/)
- [Android core app quality](https://developer.android.com/docs/quality-guidelines/core-app-quality)
- [Accessibility testing in Flutter](https://docs.flutter.dev/ui/accessibility/accessibility-testing)
- [Apple Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/accessibility)
