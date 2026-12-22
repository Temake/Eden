# Eden design system

[Interactive preview](DESIGN_SYSTEM.html) · [Screen copy](SCREEN_COPY.md) · [Product requirements](PRD.md) · [Build phases](BUILD_PHASES.md)

Eden gives the Bible passage the most space on screen. Show the next action clearly, keep time visible and let the reader continue without dismissing a completion dialog.

## Colour

Use the same role names in both themes. The first column matches the CSS variables in the preview.

| Role | Light | Dark | Use |
| --- | --- | --- | --- |
| `--primary` | `#39FF14` | `#39FF14` | Filled actions and reading progress |
| `--on-primary` | `#0D2109` | `#0D2109` | Text and icons on primary |
| `--action` | `#20651A` | `#87F974` | Links, focus, selected labels and icons |
| `--paper` | `#F6F9F4` | `#0C120D` | Page background |
| `--surface` | `#FFFFFF` | `#172019` | Cards, sheets and reader |
| `--ink` | `#142013` | `#F2F9EF` | Headings, body and scripture |
| `--muted` | `#4D604C` | `#B6C9B6` | Secondary labels and captions |
| `--line` | `#D9E4D6` | `#354536` | Decorative dividers |
| `--edge` | `#70816D` | `#849D84` | Input and control borders |
| `--soft` | `#DFF9D8` | `#1D4021` | Selected surfaces and progress track |
| `--accent` | `#FFDB8A` | `#FFDB8A` | Reminder-only status |
| `--on-accent` | `#432D00` | `#432D00` | Text on amber |
| `--danger` | `#AC2A37` | `#FFABB2` | Errors and destructive actions |

Neon green is a fill colour. Pair it with dark lettering for a contrast ratio of 12.5:1 in either theme. Use the action colour for green text on paper, surface or tint. Give primary buttons and progress fills a 1 dp action-coloured outline so their edges remain visible on light backgrounds.

The website hero uses forest `#102314`, heading `#F5FFF2`, supporting text `#CEE1CB` and the primary green for its small label.

## Typography

Use **Playfair Display** for headings and **Hanken Grotesk** for scripture and interface text. The table gives size and line height in logical pixels at default text scale.

| Style | Family | Weight | Size / line height |
| --- | --- | --- | --- |
| Page title | Playfair Display | 400 | 36 / 44 |
| Scripture | Hanken Grotesk | 400 | 22 / 36 |
| Section title | Playfair Display | 400 | 20 / 26 |
| Body | Hanken Grotesk | 400 | 16 / 24 |
| Action | Hanken Grotesk | 600 | 15 / 22 |
| Supporting text | Hanken Grotesk | 400 | 14 / 20 |
| Navigation | Hanken Grotesk | 600 | 12 / 16 |

- Use 13 px semibold for verse numbers and status labels. Keep verse numbers visually distinct from scripture.
- Start the reader at 22 px. The preview offers 16–36 px in 2 px steps. Respect the phone's text scaling and allow labels to wrap.
- Bundle the fonts with the Flutter app for offline reading. The HTML preview uses Google Fonts with Georgia and Arial fallbacks.
- On the website, the hero title scales from 46 to 86 px and section headings from 32 to 46 px.

## Icons

Use [Hugeicons Stroke Rounded](https://pub.dev/packages/hugeicons). Start at 24 dp with a 1.7 stroke. Use 20 dp inline and a minimum 48 × 48 dp touch area. Give icon-only controls an accessible name such as “Increase scripture size”.

| Purpose | Preview icon name |
| --- | --- |
| Home | `home-01` |
| Bible | `book-open-01` |
| Insights | `chart-bar-line` |
| Settings | `settings-01` |
| Search | `search-01` |
| Time | `clock-01` |
| Apps | `grid-view` |
| Reminders | `notification-01` |
| Privacy | `lock-password` |
| Text | `text-font` |
| Back | `arrow-left-01` |
| Done | `tick-02` |

These names identify the HTML previews. Select the corresponding Stroke Rounded symbols from the Flutter package. The browser uses local outline placeholders when the online icons are unavailable.

## Layout and motion

| Measurement | Application |
| --- | --- |
| 4 dp | Base spacing unit and gap between related text |
| 8 dp | Icon to label |
| 12 dp | Gap between controls and corner radius for buttons and fields |
| 16 dp | Mobile page gutter and compact card padding |
| 20 dp | Reader margins and card corner radius |
| 24 dp | Standard card padding |
| 28 dp | Top corners of sheets |
| 32 dp | Section spacing |
| 48 dp | Minimum touch target |

Centre scripture in a single column up to 640 dp wide. Use flat reading surfaces and 1 dp dividers. Reserve shadows for floating prompts and sheets. The reference website uses a 1,140 px maximum content width and stacks its main columns at 850 px.

Use 150 ms for control feedback and 200 ms for progress changes. Respect reduced motion. Timer accuracy must be independent of animation.

## Components

| Component | Appearance and behaviour |
| --- | --- |
| Primary button | One per decision. Use a verb and object such as “Open Bible”. Keep the text dark on green. |
| Secondary action | Transparent fill, control border and ink label. Use a text action for low-priority choices. |
| Disabled action | 45% opacity. Explain the remaining time next to a disabled End session button. |
| Input or choice | Visible label, 1 dp border and 3 dp focus ring with 3 dp offset. Mark selected choices with tint, action text and a programmatic selected state. |
| Status | Rounded label with 6 dp vertical and 12 dp horizontal padding. Use words such as “Tracking on” or “Reminders only”. |
| Progress | 8 dp high with rounded ends. Add a marker at 50% and a numeric label. Keep reading time and app usage separate. |
| Bottom navigation | Home, Bible, Insights and Settings. Retain all four labels. Indicate selection visually and to screen readers. |
| Errors | Identify the problem and offer one recovery action. Use persistent text for permission failures. |
| Confirmations | Use brief feedback for saved preferences. For irreversible deletion, keep Cancel as easy to reach as Delete. |

## Screen patterns

- **Setup** asks one question per step. Show the daily goal, app allowance and halfway time before permissions. Keep reader-only access visible.
- **Home and Insights** show daily reading and app usage separately. Label incomplete tracking and partial reading days. Only full goals contribute to streaks.
- **Bible** preserves the current passage when the reader changes text size or translation. Keep search, translation and appearance controls accessible.
- **Reading prompt** explains which apps paused and how long remains. Hide Emergency exit until the reader reaches 50% of the daily reading goal. At halfway offer Continue reading and End session. At the full goal restore access and keep the passage open.
- **Settings** show current values and when edits take effect. Offer recovery when monitoring stops.
- **Download site** groups the APK action, minimum Android version and file size together.

## Review before release

Check both themes, enlarged text, TalkBack, keyboard focus, reduced motion and offline fonts. Aim for at least 4.5:1 contrast for normal text and 3:1 for meaningful control boundaries. Check the halfway screen with a 15-minute goal so the 7-minute 30-second minimum stays exact.
