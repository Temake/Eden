# Eden build phases

[Design preview](DESIGN_SYSTEM.html) · [Design system](DESIGN_SYSTEM.md) · [Screen copy](SCREEN_COPY.md) · [Product requirements and tests](PRD.md)

**Private preview · 0.9.1+10** — [Android download page](staging/index.html) · [Phase 1–2 browser simulation](app/preview/index.html)

The local HTML simulation uses sample data. The Flutter project includes [Android setup](app/lib/android_plan.dart), a [foreground service](app/android/app/src/main/kotlin/dev/edenpreview/eden/MonitoringService.kt) and the [offline reader](app/lib/scripture.dart). Personal app monitoring requires an Android device. This preview uses local Android preferences for daily totals and Flutter preferences for reading position.

**On Android**, choose **Just open the Bible** to read offline without tracking. To test the daily plan, choose **Set up my day**, enter 1 minute, select two apps and review the permissions. Tap **Start tracking**. Spend a combined minute in those apps and check for the reading prompt. With scripture visible and focused, check that ending the session becomes available at 30 seconds. Read on to 60 seconds to test full completion.

**In the browser simulation**, leave Instagram and TikTok selected, add 25s to Instagram and 35s to TikTok, then open the Bible. Add 29s and 1s to see End session become available. Choose New day to try again. Time advances manually and reloading the preview clears the session.

## Preview map

| Phase | What you can try at the end | Where |
| --- | --- | --- |
| 0 | Themes, app choices, reader size and halfway rule | Chrome |
| 1 | Open Eden and move between the four main screens | Chrome and Android |
| 2 | Try the whole daily commitment in under two minutes | Chrome and Android, simulated |
| 3 | Select two installed apps and test a real interruption | Android phone |
| 4 | Set up a personal plan and grant or decline permissions | Android phone |
| 5 | Read, search and resume scripture in airplane mode | Android phone |
| 6 | Complete one day with real app usage and reading time | Android phone |
| 7 | Review history, edit tomorrow's plan and recover after interruptions | Android phone |
| 8 | Test accessibility, permissions, battery impact and device differences | Multiple Android phones |
| 9 | Download, install and upgrade a signed APK from a staging page | Chrome and Android phone |

Each phase should leave the previous flow usable. At each checkpoint record the revision or build number, preview command or APK location, device, results and known issues. Save a reproducible revision for each working build so earlier previews can be revisited. Keep simulation controls in debug builds only.

## Phase 0 · Review the visual direction

Open [DESIGN_SYSTEM.html](DESIGN_SYSTEM.html) in Chrome, or paste this address on the current Windows computer.

```text
file:///C:/Users/USER/Downloads/projects/eden/DESIGN_SYSTEM.html
```

1. Switch between light and dark mode. Check the green button and its dark label.
2. Select 15 minutes, choose two apps and press **Preview my plan**.
3. Move the reading slider to 7 minutes, then 7 minutes 30 seconds. Check when **End session** becomes available.
4. End the session. Reset the preview and move the slider to 15 minutes to see automatic release.
5. Try both text-size controls and narrow the window to phone width.

**Pass when** the colours, type scale, spacing and reading choices are clear in both themes. The slider simulates elapsed time. It has no access to installed phone apps.

## Phase 1 · Launch the Flutter shell

Install Flutter, Chrome and the Android SDK with a compatible JDK. Enable USB debugging on a test phone and authorize the computer. Verify the toolchain before scaffolding the app.

```powershell
flutter doctor -v
flutter devices
```

The Flutter project lives in `app/`. The first setup generates the Android host using the installed Flutter template, downloads the two Google Fonts and their licences for offline bundling, resolves packages, runs analysis and runs tests. It needs network access. The provisional Android application ID is `dev.edenpreview.eden`. Confirm a permanent ID before distribution.

**Preview** from the project root after the shell exists. Run each target in its own terminal. Replace the example device ID with the value from `flutter devices`.

```powershell
Set-Location .\app
.\setup.ps1
flutter run -d chrome
```

```powershell
Set-Location .\app
flutter run -d YOUR_ANDROID_DEVICE_ID
```

Use the same Android command from the app directory for later phases. Press `r` for Flutter hot reload. Stop and rerun after Kotlin or manifest changes.

**Pass when** both targets open, every tab responds, the selected tab is announced, and large text fits at phone width. Show honest empty states before data exists.

## Phase 2 · Walk through a simulated day

Use the sample data to walk through the first complete journey. Include a visible **Simulation** label and debug controls for adding usage, advancing reading time and starting a new day. Use one daily commitment, a 60-second allowance and a 60-second reading goal for this demonstration.

| Try this | Expected result |
| --- | --- |
| Choose two sample apps. Add 25 seconds to one and 35 to the other | One reading prompt appears |
| Open the sample passage and advance to 29 seconds | End session is unavailable. Emergency exit stays hidden until 30 seconds |
| Advance one second | Continue reading and End session are both available |
| End the session and add another minute of app use | No second prompt that day |
| Reset the day and read the full minute | The apps become available and the passage stays open |
| Read 10 seconds before triggering another day's prompt | 20 seconds remain until ending is allowed |

**Pass when** the same actions produce the same outcomes on Chrome and Android. Use these scenarios as repeatable tests of the daily rules.

## Phase 3 · Prove Android interruption on a phone

Android uses real app monitoring by default. To launch the earlier simulation instead, run `flutter run --dart-define=EDEN_SIMULATION=true -d YOUR_ANDROID_DEVICE_ID` in a debug build. The Flutter web target uses simulated app usage.

Implement a small Kotlin prototype before extending the reader. Use Usage Access, user-started foreground monitoring, an approved overlay and notification fallback. Keep the timer and policy available while the Flutter interface is closed. Exclude calls, system controls, the launcher and Eden itself.

**Preview** with two real apps and the same one-minute test plan. Grant permissions, leave Eden, use the first app for 25 seconds and the second for 35. Repeat while staying in one app. Check that locking the phone stops counting. Deny overlay access and test reminder-only mode.

**Pass when** device tests show the prompt, open the reader, allow safe exit and restore access. Measure delay against the proposed three-second target. Record misses and unsupported devices. If a phone only supports reminders, label that behaviour before proceeding with a blocking claim. Covers A01, A02, A07 and A10.

## Phase 4 · Set up a personal plan

Open **Just open the Bible** to start without permissions. For a one-minute test go to **Settings → Set up reminders**, select two installed apps, pick KJV or WEB and review the 30-second minimum. In Usage access choose Eden, then enable either notifications or display over other apps. Return to Eden and tap **Start tracking**. Enable notifications for the fallback when Android hides an overlay.

Replace sample choices with installed apps. Build welcome, duration, app picker, translation, review and permission screens. Save choices locally. Default the allowance to the reading goal and show the halfway time before consent.

**Preview** a clean install twice. First choose **Just open the Bible**. Then enable monitoring from Settings, select 15 minutes and two apps, and grant permissions individually. Restart Eden. Repeat with permissions declined.

**Pass when** reader-only use works, selections survive restart, no earlier app use counts, and the review shows 7 minutes 30 seconds. Clearly distinguish active tracking, reminders only and tracking off.

## Phase 5 · Read offline

The private build includes the KJV and WEB Protestant editions. See [text sources and distribution notes](app/assets/bible/SOURCES.md). Tap **Choose passage** to browse or search. Tap a verse to save that exact position. Switch edition with the KJV or WEB control. The public distribution review must address KJV territories. NLT remains pending licensing.

Bundle an authorized offline Bible edition. Add book, chapter and verse navigation, search, text scaling, themes and saved reading position. Use KJV once distribution rights are verified. Show NLT only when the licence and source allow it.

**Preview** in airplane mode. Search for Psalm 23, open verse 2, enlarge the text, close Eden and reopen it. Switch editions if another is installed. Simulate an unavailable online edition and a failed local load.

**Pass when** the saved passage returns, switching editions preserves progress, and a reader failure always leaves a safe exit. Covers A11 and A12.

## Phase 6 · Connect reading to real app usage

Connect the reader to the persisted Android commitment. Count eligible reading time while scripture is visible and focused. Pause on lock, backgrounding and calls. Save progress on transitions and at least every 30 seconds. Credit voluntary reading.

**Preview** the Phase 2 scenarios using real elapsed time and selected apps. Leave the reader at 29 seconds, return for one more second and end the session. Repeat on a fresh test day and continue to 60 seconds. Try Emergency exit separately at 30 seconds.

**Pass when** ending releases apps once for the whole day, full completion keeps the passage open, and pausing never earns reading credit. Remove simulation from the normal user journey. Covers A03–A07 and A10.

## Phase 7 · History, settings and recovery

**Insights** shows full and partial days, emergency exits and the current streak. Reopen Eden after an interruption to resume an enabled plan with valid permissions. If tracking stays paused, use Review tracking. Stopped plans stay off. Eden flags gaps in app activity where a saved checkpoint indicates an interruption. **Stop tracking** and **Delete my Eden data** are immediate. Plan edits are scheduled for the next day.

Build Home and Insights from stored records. Separate full goals, partial days and emergency exits. Add next-day edits, tracking controls, permission recovery and confirmed local deletion. Reconcile saved checkpoints after restarts and at local midnight.

**Preview** a partial day and a full day using a debug clock. Edit tomorrow's plan, cross midnight, restart during a session and replay the last usage events. Test deletion only on disposable test data.

**Pass when** totals stay accurate, only full goals extend the streak, a released day stays released, and interrupted sessions lose at most 30 seconds of unsaved reading. Covers A08–A10.

## Phase 8 · Device and accessibility review

Run A01–A12 from the PRD on the supported Android versions and multiple manufacturers. Include an older phone, a device with aggressive battery management and a recent Android release. Test TalkBack, enlarged text, reduced motion, airplane mode, split screen, revocation and restart.

From the Flutter app directory, run the checks and profile on a physical device.

```powershell
flutter analyze
flutter test
flutter run --profile -d YOUR_ANDROID_DEVICE_ID
```

**Pass when** each test has an observed result, interruptions and battery impact are measured, and critical failures have a recovery path. Document supported devices and remaining limitations before release.

## Phase 9 · Preview installation and updates

Configure release signing with a protected key outside the repository. Confirm app identity, version code, licence notices and intended distribution territories. Verify that release builds exclude test clocks, sample progress and simulation controls.

From the app directory on Windows, run the staging script after setup. It uses a preview keystore outside the repository under `%LOCALAPPDATA%\EdenPreviewSigning` and protects the password with Windows DPAPI for that user. Use the same Windows account and key for each upgrade.

```powershell
.\stage.ps1 -BuildNumber 10
```

The script verifies the APK signature and package, copies a versioned APK to `staging/` and updates the local manifest with the exact size and checksum. Use a higher build number for changed APKs. The download page is local. No public hosting or production key management is configured.

**Preview** through a private staging download page with version, size, Android requirements, checksum, installation instructions and privacy information. Install the signed APK on a clean phone. Create a plan, read part of a passage and install a higher-version build signed with the same key over the first one.

**Pass when** the download works, the installed app reads offline, and the upgrade preserves the saved passage, plan and release state. Record A13 and repeat the daily flow on the release build. Public hosting follows the release review.

## Checkpoint record

| Phase and revision | Device and OS | Preview link or command | Expected and observed results | Issues and decision |
| --- | --- | --- | --- | --- |
| 0 · Design reference | Chrome | [Open preview](DESIGN_SYSTEM.html) | Reviewed in Chrome at desktop and phone widths | Record design changes |
| 1–2 · 0.2.0+2 | Standalone preview | [Open simulation](app/preview/index.html) | Navigation and daily rules checked with Node and a simulated DOM | Chrome layout verified |
| 3–7 · 0.9.0+9 | Flutter | Run the tests in Phase 1 | Daily timing, setup, saved reading position and offline editions covered by automated tests | Live usage and prompt behavior still need device testing |
| 8 · 0.9.0+9 | 25028RN03A, Android 15 | Launch Eden | Cold start succeeded in 2.542 seconds and the process remained active after five seconds | Check TalkBack, battery use, permission changes and other Android versions |
| 9 · 0.9.0+9 | Android 15 | [Local preview](staging/index.html) | Verified APK signature, checksum and offline assets. USB installation succeeded and Android reported version code 9 | Browser installation and a higher-version upgrade with saved data remain untested |

[Flutter CLI reference](https://docs.flutter.dev/reference/flutter-cli) · [Android release and signing guide](https://docs.flutter.dev/deployment/android)
