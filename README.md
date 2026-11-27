# My Focus Now

A macOS menu bar app for one task at a time. Once a minute, a five-second
banner expands from the camera notch. If no notched display is connected,
the banner opens just below the menu bar on the display with your pointer.

## Run

Requires macOS 14 or later and Xcode command-line tools.

```sh
./scripts/build-app.sh
open "dist/My Focus Now.app"
```

Click the scope icon in the menu bar, enter your active task, and choose
**Save focus**. Save a different task to replace it, or click **Mark done**
to add it to the **Completed** list and open the slot for your next task.
The active task persists across app restarts and midnight.

Use **Show now** to preview the banner or turn off the reminder switch to
pause it. Reminders that elapsed while asleep aren't replayed.

Tasks and settings are stored in macOS UserDefaults on this Mac.
There is no account, network request, telemetry, or external database.

Run `swift test` to check reminder cadence and local task state.
