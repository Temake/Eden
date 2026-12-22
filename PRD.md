# Eden — Product requirements document

**Draft v0.1 · 20 December 2026 · Android MVP**

Eden helps people who intend to read the Bible but lose track of time on social media. Once a day, when the user spends their allowance across selected apps, Eden invites them back to their saved passage. They can end the commitment halfway through or continue to their full goal.

## 1. Scope and decisions

| Area | Direction |
| --- | --- |
| First release | Android, distributed as a signed APK from Eden's website |
| Model A | One commitment per day. Release lasts for the remainder of the day |
| Minimum | 50% of the daily reading goal |
| Reader | Integrated offline Bible with translation switching |
| Requested translations | KJV and NLT, subject to distribution rights |
| Architecture | Flutter and Dart for shared screens, Kotlin for Android monitoring and intervention |
| Future | iPhone with Swift integration and a separate Apple distribution path |

**Proposed defaults** include a distraction allowance equal to the reading goal, credit for voluntary reading, local midnight reset, Android 10 or newer, and no mandatory account. Confirm these defaults during the pilot.

**Primary outcome** is an increase in days when the user meets their own reading goal. Count halfway releases separately from full completion. Time in the reader measures opportunity to read and cannot verify comprehension.

## 2. A day with Eden

Ada chooses 30 minutes and selects Instagram, TikTok and YouTube. She reads for five minutes before breakfast. Later she spends 12 minutes on Instagram, eight on TikTok and ten on YouTube. A phone call between apps contributes zero minutes.

At 30 minutes of combined use, Eden offers **Open Bible**. Her reader shows **5 of 30 minutes** and **10 minutes until you can end today's session**. Switching to a selected app pauses reading and brings back the same intervention where supported. At 15 cumulative reading minutes, Ada can end the session or continue. At 30 minutes Eden releases the apps automatically. She can keep reading either way.

## 3. User experience

| Surface | Required behaviour |
| --- | --- |
| Onboarding | Ask for a positive duration in hours or minutes, selected apps and an available translation. Show the allowance, goal, minimum and daily reset before consent |
| App picker | Search installed launchable apps by name. Show icons and selections. Require one eligible selection to enable monitoring. Allow reader-only use |
| Permissions | Explain each request, recheck on return from Android settings and show how to restore missing capabilities |
| Home | Show reading progress, selected-app usage up to release, monitoring health and Continue reading. Label paused or stale totals |
| Intervention | Explain the trigger and remaining minimum. Offer Open Bible, a route home and Emergency exit once halfway is reached |
| Reader | Browse books and chapters, jump to verses, search offline scripture, adjust text size, switch themes and translations, and resume the last passage |
| Session | Show cumulative time and remaining minimum. Enable End session and Continue reading at halfway |
| Insights | Show daily minutes, full-goal streaks, partial days and emergency exits |
| Settings | Edit future commitments, manage monitoring and permissions, choose reader preferences, view app version and delete local data |

Use calm language, accessible labels, scalable text, sufficient contrast and controls reachable at large text sizes. Convey status in words as well as colour.

## 4. Model A rules

Store durations in milliseconds. Let G be the reading goal, L the distraction allowance, R today's eligible reading and U today's combined selected-app usage. Default L to G. Independent adjustment of L is optional. Compare exact durations. A 15-minute goal has a 7-minute 30-second minimum.

| Event | Required outcome |
| --- | --- |
| First activation | Start accounting at consent. Exclude earlier usage and deliberately disabled periods |
| U below L | Allow free use. Voluntary reading accumulates toward R and may be paused at any time |
| U first reaches L with R below half | Persist one active commitment and intervene on selected apps where supported |
| U first reaches L with half already read voluntarily | Release immediately and offer an optional invitation to finish |
| R reaches half during a restriction | Enable ending. Continuing keeps the end option available, including on return to a selected app |
| End session after halfway | Release for today. Later reading can still earn full completion |
| R reaches G at any time | Record full completion, release automatically and leave the reader open |
| Emergency exit | Available from 50% of the reading goal. Release immediately, preserve reading progress and record the exit separately |
| Policy edited after activation | Apply duration and selection changes tomorrow. Permission withdrawal and stopping monitoring take effect immediately |
| Local midnight | Split active intervals, close yesterday's commitment and load the next policy. Reconcile on wake if asleep |

A released day cannot trigger again. Prevent duplicate time or renewed intervention after a clock change. Repeated attempts to access selected apps during a restriction resume the same commitment.

## 5. Time accounting and recovery

Count the union of selected foreground intervals while interactive and unlocked. Exclude system screens, overlays, passive picture-in-picture and ambiguous activity. Never count a second twice in split screen. Persist usage totals and event checkpoints atomically. Recover verifiable intervals after interruptions and flag incomplete data.

Count reading only while scripture is loaded and visible in a focused, unlocked reader. Pause on backgrounding, screen lock, unrelated screens or obscuring calls. Allow quiet reflection without constant scrolling. Changing translations preserves the session.

Use monotonic time for elapsed intervals and calendar time for daily boundaries. Save progress at least every 30 seconds and on pause, release and completion. Resume from committed progress after process death. Exclude downtime.

## 6. Android intervention and failure handling

The target is immediate access to scripture at the threshold. Prototype a user-approved overlay with Open Bible. Test automatic opening separately. Android may suppress overlays or background launches. Ordinary personal phones cannot guarantee total lockdown.

- Exclude the dialer, emergency functions, settings, launcher, system UI, keyboard, permission controllers and Eden itself. Remove the overlay when leaving a selected app.
- If overlays are unavailable, use an actionable notification when permitted. Show reminder-only status.
- If monitoring stops or Usage Access is revoked, remove the intervention and show recovery instructions on next access.
- After reboot or force-stop, reconcile persisted state when allowed. Explain when manual reopening is required.
- If all scripture sources fail, clear the intervention immediately. Never require a download to exit.
- If reliable interruption cannot be demonstrated on supported devices, review the blocking feature before launch.

## 7. Translation requirements

| Edition | Release condition |
| --- | --- |
| KJV | Proposed offline default. Verify the exact digital edition, 66-book coverage, attribution and territories including UK rights before publishing |
| NLT | Obtain authorization through Tyndale's app licensing route. Confirm search, display, caching, offline redistribution, fees and territories. Enable only licensed features |
| WEB | Proposed offline alternative after checking source and notices |

Ship at least one complete authorized offline edition. A pending NLT licence need not delay launch. Hide unavailable editions. If an online translation fails, offer the installed edition at the same reference. Preserve progress and explain any verse numbering differences.

Store canonical book, chapter, verse and edition identifiers. Keep scripture separate from personal data. Validate coverage, verse order, indexes and required notices before content updates.

## 8. Architecture and privacy

| Component | Responsibility |
| --- | --- |
| Flutter / Dart | Onboarding, reader, preferences, progress views and session interactions |
| Kotlin | UsageStatsManager, user-started foreground monitoring, overlay lifecycle, notifications and recovery while Flutter is closed |
| Platform channel | Send policy revisions and reading checkpoints. Return authoritative daily state and permission health on reconnect |
| Local SQLite | Persist policy snapshots, selected packages, daily totals, event checkpoints, sessions, reading position and intervention outcomes |
| Website | HTTPS download page, release metadata, installation help, permissions explanation, privacy notice and support |

Use one authoritative writer for commitment changes. Deduplicate retries by session and checkpoint. A stale UI update cannot reopen a released day. Validate foreground service eligibility and required declarations on target Android versions.

Process raw events transiently. Keep usage and reading history local. Avoid collecting messages, screen content, contacts and browsing history. Exclude sensitive data from automatic cloud backups by default. Confirmed deletion stops monitoring, clears restrictions and removes personal records. Core operation requires neither a server nor an account.

## 9. Distribution

Publish a signed universal APK with version, size, supported Android versions, checksum and release notes. Explain installation from the browser separately from monitoring permissions. Keep the application ID and signing identity stable. Back up the signing key securely outside the repository. Users approve updates. Verify developer registration requirements for launch countries.

For iPhone later, plan Swift Screen Time extensions and Apple entitlement approval. In Nigeria the website can link to TestFlight for testing and the App Store for release.

## 10. Acceptance tests

Use test-only 60-second allowance and goal with a 30-second minimum. Start with two selected apps on a physical phone. Repeat on multiple manufacturers with the Flutter UI closed. These are proposed tests, pending execution.

| ID | Scenario | Pass condition |
| --- | --- | --- |
| A01 | Use selected apps for 25 and 35 seconds with an unselected app between | One commitment at 60 combined seconds. Target intervention within 3 seconds |
| A02 | Stay in one app beyond the threshold | Intervention appears without switching apps |
| A03 | Read 29 seconds, leave and return for one second | Same commitment resumes. Normal ending becomes available at 30 seconds |
| A04 | End at halfway and use selected apps again | No further intervention today. Partial progress recorded |
| A05 | Continue to 60 seconds | Full completion, automatic release and uninterrupted reading |
| A06 | Read voluntarily for 10, 30 or 60 seconds in separate runs | Respectively 20 seconds remaining, immediate release at trigger, or full completion |
| A07 | Lock screen, take a call or switch apps | No background reading credit. Essential controls remain available |
| A08 | Restart during monitoring and reading. Replay the last event batch | No duplicate usage or sessions. At most 30 seconds of unsaved reading lost |
| A09 | Cross midnight and move clock back | Correctly split intervals. No renewed restriction on a released day |
| A10 | Revoke access at any time or use Emergency exit at halfway | Intervention clears and status reflects the correct reason |
| A11 | Open offline, search and change installed translations | Location and progress survive. Reading works without connectivity |
| A12 | Simulate missing scripture, suppressed overlays and denied notifications | User can exit safely. Eden reports actual monitoring capability |
| A13 | Upgrade a signed APK with existing data | Policy, progress, saved passage and release state survive |

## 11. Release gates and deferred scope

Before launch, record supported devices, intervention delays, battery impact and recovery results. Confirm distribution rights, offline edition availability, emergency access and signed upgrade compatibility. Review full-goal days, partial releases and missed interventions with consenting pilot users using voluntary feedback.

Defer recurring commitments, earned screen time, accounts, cloud sync, notes, highlights, audio, parallel translations, social features, iOS and web clients.

## References

- [Android usage events](https://developer.android.com/reference/android/app/usage/UsageEvents.Event), [overlays](https://developer.android.com/reference/android/view/WindowManager.LayoutParams) and [background launches](https://developer.android.com/guide/components/activities/secure-bal)
- [Android direct distribution](https://developer.android.com/distribute/marketing-tools/alternative-distribution) and [developer verification](https://developer.android.com/developer-verification)
- [Flutter platform channels](https://docs.flutter.dev/platform-integration/platform-channels) and [Apple Family Controls](https://developer.apple.com/documentation/xcode/configuring-family-controls)
- [Tyndale permissions](https://www.tyndale.com/permissions), [API.Bible](https://api.bible/) and [Cambridge KJV rights notice](https://assets.cambridge.org/97805211/63347/copyright/9780521163347_copyright_info.pdf)
