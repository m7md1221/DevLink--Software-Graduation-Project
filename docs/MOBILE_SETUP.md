# DevLink on Android

The Android app is built from the same Flutter code as the web app (`frontend/`). This guide covers building it, pointing it at the API, and running it on the emulator or a real phone.

## What is different on Android

| Area | Web | Android |
|---|---|---|
| Refresh token | HttpOnly cookie, never visible to the page | Returned in the response body and kept in Android's encrypted storage (`flutter_secure_storage`, Keystore-backed). Rotation and reuse detection are the same. |
| How the server tells them apart | No header | Every request sends `X-DevLink-Client: mobile` |
| Private CV and certificate links | Opened in a new browser tab | Downloaded with the signed-in session, then saved where the user picks with the system "Save" dialog |
| Choosing a file to upload | Browser file dialog | Android's system file picker |
| Google sign-in | Hidden (no web OAuth client is configured) | Hidden (needs an Android OAuth client; see `NEEDS_YOU.md`) |

The reasons and the security trade-off are in `decision-log.md` (Proposal P17).

## Requirements

- Flutter 3.47.9 (`C:\flutter-3.47.9\bin\flutter`). The older Flutter on `PATH` rewrites `pubspec.lock`; do not use it.
- Android SDK with platform tools and an emulator image (tested on API 36, 1080×2400).
- The API and SQL Server running as in the main `README.md`.

## 1. Choose the API address

The app reads the API address at build time:

```
--dart-define=API_BASE_URL=http://<host>:5133
```

Without it, the Android build uses `http://10.0.2.2:5133`, which is the computer's `localhost` as seen from the emulator.

| Where the app runs | `API_BASE_URL` | API must listen on |
|---|---|---|
| Emulator on the same computer | `http://10.0.2.2:5133` (the default) | `http://localhost:5133` (the normal setting) |
| Real phone on the same Wi-Fi | `http://<computer's LAN IP>:5133` | All interfaces: start the API with `--urls http://0.0.0.0:5133`, and allow port 5133 for private networks in Windows Firewall |

Find the computer's LAN IP with `ipconfig` (the IPv4 address of the Wi-Fi adapter).

## 2. Build the APK

```
cd frontend
set DEVLINK_CLEARTEXT=true
C:\flutter-3.47.9\bin\flutter build apk --release --dart-define=API_BASE_URL=http://10.0.2.2:5133
```

The APK is written to `frontend/build/app/outputs/flutter-apk/app-release.apk`.

`DEVLINK_CLEARTEXT=true` allows plain `http://` and is for the local demo only, because the demo API has no TLS certificate. Without it the app only talks to `https://` addresses, which is what a real deployment uses. The setting is read in `android/app/build.gradle.kts` and written into the manifest (`android:usesCleartextTraffic`).

After any `flutter` command, undo the generated plugin files Flutter rewrites for the other platforms:

```
git checkout -- frontend/linux/flutter frontend/macos/Flutter/GeneratedPluginRegistrant.swift frontend/windows/flutter
```

**Memory.** `android/gradle.properties` gives Gradle an 8 GB heap. On a machine with less free memory the build stops with "Could not start thread". Lower `-Xmx` for that build only (for example `-Xmx2G`), put the original line back afterwards, and run `android\gradlew --stop` to free the Gradle daemon. Close the emulator during the build if memory is tight.

**Package name and branding.** The app is `ps.devlink.app`, labelled "DevLink". The launcher icon is the DevLink mark: an adaptive icon on Android 8 and later (`res/mipmap-anydpi-v26`, a vector foreground in `res/drawable/ic_launcher_foreground.xml` on the brand blue `#0E5A83`, with a monochrome layer for themed icons) and PNGs made from `assets/brand/logo-512.png` for older phones. The splash is the same mark on the brand blue (`res/drawable*/launch_background.xml`; `res/values*-v31/styles.xml` for the Android 12 splash). No icon package is used.

**Signing.** The release build is signed with the debug key. That is fine for the demo; a store release needs its own key (`NEEDS_YOU.md` #11).

## 3. Install and run

Emulator:

```
emulator -avd <your AVD name>
adb install -r frontend\build\app\outputs\flutter-apk\app-release.apk
```

`-r` upgrades in place and keeps the app's data, so a signed-in session survives the upgrade. An APK built before 2026-12-08 was `com.example.flutter_application_1`, a different app to Android: uninstall it (`adb uninstall com.example.flutter_application_1`) and sign in again in the new one.

Real phone: enable USB debugging, connect it, and use the same `adb install -r` command, or copy the APK to the phone and open it (allow installing from that source when asked).

## 4. Check it works

1. Open **DevLink**, choose a role and sign in.
2. Close the app fully and open it again: it should go straight to the signed-in home (the session is restored from secure storage).
3. Programmer: **Profile → Documents → Upload**, choose a PDF in the system picker. Then **View**: the "Save" dialog opens with the file's name, and the saved copy matches the upload.
4. **Sign out**: the session is revoked on the server, and the stored token is deleted from the phone.

## Troubleshooting

| What you see | Cause and fix |
|---|---|
| "We couldn't reach DevLink…" on sign-in | Wrong `API_BASE_URL`, the API is not running, or (real phone) it listens only on `localhost` or the firewall blocks 5133. |
| Every request fails on `http://` but the API is up | The APK was built without `DEVLINK_CLEARTEXT=true`. |
| A private link says it has expired | Links are single-use and short-lived. Tap **View** again to get a new one. |
| The build stops with "Could not start thread" | Out of memory; see **Memory** above. |

## Screens

Phone-size captures from the emulator are in `design/after/p17-android/`: home, an engagement, the member's agreed amounts, an uploaded CV, and the system "Save" dialog for a private document.
