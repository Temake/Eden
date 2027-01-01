# Eden

Eden is a Flutter Bible reader for Android 10 and above. It includes offline KJV and WEB text. Users can read without tracking, or choose apps to pause after a daily time allowance.

[Android releases](https://github.com/Temake/Eden/releases) · [Design system](DESIGN_SYSTEM.md) · [Build phases](BUILD_PHASES.md) · [Scripture sources](app/assets/bible/SOURCES.md)

## Run locally

With Flutter, JDK 17 and Android SDK 36 installed, run the following in PowerShell from the repository root.

```powershell
.\app\setup.ps1
Set-Location app
flutter run
```

The Android build uses a foreground service for app tracking. Usage access counts selected app time. Display over other apps enables the prompt. Android may restrict background operation. Reopen Eden to recover a paused, enabled plan.

## Check the daily reminder

The daily reminder uses an inexact Android alarm around 8 PM in the device’s current time zone. It works without app usage access. Enable notifications for Eden and check the Daily reading category. Android may delay delivery while idle.

On a test device, verify these cases on separate local days.

- Finish setup without opening the reader. Expect one evening reminder. Tap it to open the saved passage.
- Read a passage before 8 PM. Expect no reminder, even with an incomplete goal.
- Disable Daily reading reminder in Settings. Expect no evening reminder. Other app-limit prompts remain independent.
- Reboot or change time zones. Confirm the alarm follows the new local evening and does not repeat on the same date.
- Delete Eden data. Confirm the alarm and any visible daily reminder are removed.

## Publish a signed update

Keep the existing signing key and password safe. The Windows staging script uses the current account’s protected credentials in `%LOCALAPPDATA%\EdenPreviewSigning`. Never commit them. Increase the version in `app/pubspec.yaml` and use a higher Android build number each time.

```powershell
.\app\stage.ps1 -BuildNumber 11
.\prepare-site.ps1
```

The second command verifies the staged APK and fills in the size, checksum and versioned GitHub Releases links in `website/index.html`. Review and push the changes. Attach the staged APK to the GitHub release tagged with the matching version, such as `v0.9.2`. Verify the hosted file checksum before deploying the static `website` directory to Vercel.

```powershell
vercel --cwd website --prod
```

The landing page uses local [Hanken Grotesk](website/fonts/HankenGrotesk-OFL.txt) and [Playfair Display](website/fonts/PlayfairDisplay-OFL.txt) fonts. No build step or environment secrets are needed for the website.
