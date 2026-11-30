# My Focus Now

A macOS menu bar app for one task at a time. Once a minute, a five-second
banner expands from the camera notch. If no notched display is connected,
the banner opens just below the menu bar on the display with your pointer.

## Screenshots

**Menu bar popover**

<img src="assets/screenshots/focus-popover.png" width="356" alt="My Focus Now popover showing the task Draft the project brief, task controls, and the reminder toggle">

**Expanded notch reminder**

<img src="assets/screenshots/notch-reminder.png" width="240" alt="Expanded notch banner displaying Draft the project brief">

## Install

Requires macOS 14 or later. The download supports Apple silicon and Intel Macs.

1. Download [My Focus Now.dmg](https://github.com/oitan/my-focus-now/releases/latest/download/MyFocusNow.dmg).
2. Open the disk image and drag **My Focus Now** onto the **Applications** shortcut.
3. Open **My Focus Now** from Applications. Look for the notch icon in the menu bar.
4. Eject the disk image.

The app uses an ad hoc signature and has no Apple notarization. If macOS blocks
the first launch, open **System Settings → Privacy & Security**, then choose
**Open Anyway** for My Focus Now. See [Apple’s first-launch instructions](https://support.apple.com/en-us/102445).

## Build from source

Requires Xcode command-line tools.

```sh
./scripts/build-app.sh
open "dist/My Focus Now.app"
```

## Use

Click the notch icon in the menu bar, enter your active task, and choose
**Save focus**. Save a different task to replace it, or click **Mark done**
to add it to the **Completed** list and open the slot for your next task.
The active task persists across app restarts and midnight.

Use **Put Away** to clear the focus slot and save the task for later. Open
the **Put Away** list and choose **Resume** to bring a task back. Resuming
puts away any current task.

Use the preview button to show the banner or turn off the reminder switch to
pause it. Reminders that elapsed while asleep aren't replayed.

Use **More → Check for Updates…** to check manually. The app also checks
GitHub once every 24 hours while running. When a newer version is available,
read its release notes and choose **Update Now**, **Later**, or
**Skip This Version**. You can check manually for a skipped version.

Tasks and settings are stored in macOS UserDefaults on this Mac.
There is no account, telemetry, or external database.

Run `swift test` to check reminder cadence and local task state.
