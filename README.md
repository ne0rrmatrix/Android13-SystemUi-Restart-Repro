# Android 13 System UI restart repro

A small .NET MAUI app and a script that show why Android 13 (API 33) device tests of [CommunityToolkit/Maui](https://github.com/CommunityToolkit/Maui) sometimes fail, on pull requests that don't touch their code.

The bug is in how the test script prepares the emulator, not in the toolkit's packages, so the app doesn't use them.

## Run it

Requirements: PowerShell 7, the .NET 11 SDK with the MAUI workload, and the Android SDK with the emulator, the command-line tools and the system image `system-images;android-33;google_apis;x86_64`. The script looks for the SDK in `ANDROID_HOME`.

```
pwsh repro.ps1
```

It takes about 4 minutes. The script creates its own emulator, starts the app, restarts Android's System UI twice, and counts how often Android creates the activity of the app. It deletes the emulator at the end.

## Result

```
Before a restart of System UI:           activity created 1 time(s)
After the first  restart of System UI: activity created 2 time(s), Android recreated it
After the second restart of System UI: activity created 2 time(s)
```

**Expected by the device tests:** a restart of System UI leaves the activity of the running test alone.

**Actual:** the first restart on a fresh emulator recreates the activity. Later restarts don't.

### Why it matters

System UI of Android 13 sometimes hangs during picture-in-picture. The toolkit's test script, `eng/devices/android.ps1`, then restarts it while the tests run. On a CI emulator that is the first restart, so the running test loses its activity and fails.

### Why only the first restart does it

When System UI starts, it compares the color overlays of the theme with the ones it wants. On the first restart after a fresh boot it applies them again, which changes the asset paths of every app, and an app can't handle that change itself. After that, System UI logs `Skipping overlay creation. Theme was already: ...` and changes nothing.

So the tests are safe when System UI was restarted before they start.

## Environment used

- Android 13 (API 33) emulator, `google_apis` x86_64
- .NET MAUI 11.0.10, .NET SDK 11.0.101
- Windows 11 Pro 10.0.26300
