---
paths:
  - "Packages/Features/**"
  - "App/**/*.swift"
---

# Screens

An iPhone app first, with JustChill's colours (ADR 022). What each screen says and does is in `docs/product/`; if it is not there, it is written there first (ADR 021). How it looks comes from the system.

## Use what the system has

| Need | Use |
|---|---|
| The three places: Inicio, Resumen, Deudas | `TabView`. Anotar is an action, not a place |
| Rows | `List`, with sections and swipe actions |
| Typing or choosing | `Form`, `TextField`, `Picker`, `Toggle`, `DatePicker` |
| Going deeper | `NavigationStack` and its own back button |
| A short task | `.sheet` |
| Confirming a loss | `.alert`, saying what will be lost. A `.confirmationDialog` shows as a popover here, and leaves the cancel button out |
| Nothing to show, or data that could not be read | `ContentUnavailableView` |
| A save that failed | A line beside the action, or `.alert`. What was typed stays |
| Main action | `Button` with a system prominent style, tinted with `accent` |

Bars, sheets and buttons keep the background and the glass that the system gives them. Do not paint over them, and do not add glass to content.

**A control of our own** needs a reason that fits in one sentence. Three have it: the amount keypad, because the fifteen seconds depend on it; the month line, because no system chart says it as simply; and the calendar of Inicio, because the system's has no documented way to say with VoiceOver what was spent on a day, and it clips the text under it. The first two live in `CoreUI`. All of them have a preview of each state and work with VoiceOver. Used by one screen only, a view stays in its feature.

## Colour means something

| Colour | Means |
|---|---|
| `accent` (lime) | What the user does, the Amount being typed, and this Month |
| `onAccent` | Text over the accent, the main button's label included: white on lime cannot be read |
| `income` (mint) with `+` | Money that came in |
| `attention` (amber) | Over the limit, or no Amount yet |
| System red, through `role: .destructive` | It failed, or it will be deleted |
| `.primary`, `.secondary` | Everything else. A Spend is never red |

The four tokens live in `CoreUI/Theme/`, and that file has the values. No other literal colour. A Category wears its system colour on its icon and its bar, never on text. No meaning rests on colour alone. Lime on white cannot be read: in light mode it is a fill under dark text, or a line with a dark edge, as the month line.

## Text and money

- System font with text styles (`.title`, `.body`), so Dynamic Type works. No fixed sizes. Amounts add `.monospacedDigit()`.
- One big number per screen: the one it exists to show.
- Money is always written by `CoreUI`'s formatter: `S/ 1,234.56`, two decimals, sign before the symbol, `−` and not a hyphen.
- A row is titled by what the user wrote, then by its Category.
- No screen shows an Account's balance: the app cannot know it.
- Copy is short, in Spanish, as tú.

## Spacing

System defaults first: `List` and `Form` already have theirs. In a custom layout use multiples of 4. Anything that can be tapped measures at least 44 by 44 points.

## Every screen, before it is done

1. A preview for each state: with data, empty, failed.
2. The largest text size loses nothing.
3. VoiceOver says each control, and reads an Amount with its sign.
4. Reduce Motion replaces a movement with a fade.
5. A disabled control stays where it was. It does not disappear.
