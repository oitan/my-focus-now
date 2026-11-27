# Focus Notch

A macOS menu bar app for the one task you want to finish today. Once a
minute, a five-second banner expands from the camera notch. If no notched display is connected,
it opens just below the menu bar on the display with your pointer.

## Run

Requires macOS 14 or later and Xcode command-line tools.

```sh
./scripts/build-app.sh
open "dist/Focus Notch.app"
```

Click the scope icon in the menu bar, enter today's task, and save. The
banner appears immediately on save, then every minute while the app is
running. Use **Show now** to preview, **Pause reminders** to pause, or
**Clear today's task** to remove it. Yesterday's task expires at local
midnight. Reminders that elapsed while asleep aren't replayed.

The task and pause preference are stored in macOS UserDefaults on this
Mac. There is no account, network request, telemetry, or external
database. Git tracks the app's source only.

Run `swift test` to check the cadence and day rollover.
