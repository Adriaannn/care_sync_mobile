# CareSync local development walkthrough

CareSync is a Flutter patient appointment client. It provides registration, login, a doctor list, available time slots, appointment booking, and appointment cancellation. Its backend source of truth is [SIA_CareSync](https://github.com/EmlanoCC-Dev/SIA_CareSync), which serves the web app and connects to MongoDB.

For the dated record of mobile/web integration changes and the local startup order, see [.docs/260929_mobile_web_backend_alignment.md](.docs/260929_mobile_web_backend_alignment.md).

This repository contains the Flutter frontend and platform runners. Run the separate SIA_CareSync backend and MongoDB for authentication and appointment data. Launching the login screen does not establish that the complete system works.

## 1. How the code fits together

| File | Responsibility |
| --- | --- |
| `lib/main.dart` | Starts `MyApp`, applies the theme, and opens `LoginScreen`. |
| `lib/app_theme.dart` | Shared application appearance. |
| `lib/login_screen.dart` | Submits credentials and navigates to the home screen. |
| `lib/register_screen.dart` | Creates an account and returns to login. |
| `lib/home_screen.dart` | Hosts booking and appointment tabs; clears the token on logout. |
| `lib/doctor_list_screen.dart` | Fetches doctors and opens the booking screen. |
| `lib/booking_screen.dart` | Selects a date, fetches slots, and submits a booking. |
| `lib/appointments_screen.dart` | Lists and cancels appointments. |
| `lib/api_services.dart` | HTTP requests, JSON decoding, bearer headers, and secure token storage. |
| `pubspec.yaml` / `pubspec.lock` | Allowed dependencies / resolved package versions. |
| `android/`, `ios/`, `windows/`, `macos/`, `linux/`, `web/` | Platform launchers and build configuration. |
| `test/widget_test.dart` | Checks navigation from patient login to registration. |

The normal flow is login or register -> home -> choose doctor -> choose date and slot -> book -> review appointments. Registration signs in the new patient. On later launches, the app validates its stored token with the backend before restoring the patient session.

## 2. Required SDK and direct packages

Install Flutter first and use its bundled Dart SDK. The project declares Dart `^3.13.0`, meaning `>=3.13.0 <4.0.0`. The lockfile also requires Flutter `>=3.38.4`; both constraints must hold. That Flutter lower bound alone does not guarantee a new enough bundled Dart version.

Check the SDK actually used by your terminal:

```powershell
flutter --version
dart --version
flutter doctor -v
```

| Package | Declared constraint | Resolved version | Why it is present |
| --- | --- | --- | --- |
| `flutter` | Flutter SDK | SDK-managed | Widgets, Material UI, navigation, rendering. |
| `http` | `^1.2.0` | `1.6.0` | API GET, POST, and PATCH requests. |
| `flutter_secure_storage` | `^9.0.0` | `9.2.4` | Saves, reads, and deletes the `caresync_token` login token. |
| `intl` | `^0.19.0` | `0.19.0` | Formats booking dates for display and API queries. |
| `cupertino_icons` | `^1.0.8` | `1.0.9` | Included icon package; current application imports use Material widgets. |
| `flutter_test` | Flutter SDK | SDK-managed | Development dependency for widget tests. |
| `flutter_lints` | `^6.0.0` | `6.0.0` | Development dependency for static analysis rules. |

`dart:convert` is built into Dart; it is not a separate installation. The app has no declared Firebase, dotenv, database, or third-party state-management package.

Run this once from the directory containing `pubspec.yaml`:

```powershell
flutter pub get
```

This installs direct and transitive dependencies, including platform implementations. Keep `pubspec.lock` to preserve the resolved versions where compatible. Do not use `flutter pub upgrade` as a first-time setup step.

## 3. Run as a Windows desktop program

1. Install Flutter and add its `bin` directory to your user PATH. Reopen your terminal and IDE.
2. Install Visual Studio with the **Desktop development with C++** workload and its Windows SDK/build tools. VS Code can be your editor, but does not supply this compiler toolchain.
3. Optionally install the Flutter and Dart extensions in VS Code.
4. Enable Windows Developer Mode if Flutter reports that plugin builds require symlink support.
5. Open this repository and run:

```powershell
Set-Location 'C:\Users\jhone\Projects\flutter_care_sync'
flutter doctor -v
flutter pub get
flutter devices
flutter run -d windows
```

Adjust the project path if you cloned it elsewhere. Resolve the Windows and Visual Studio errors reported by `flutter doctor`. Android tooling is only needed if you also select Android as a target.

Once debug execution works, create a release build with:

```powershell
flutter build windows --release
```

Use the output directory printed by Flutter. Keep the executable with its accompanying DLLs and data directory when copying the program.

Source: [Flutter Windows setup](https://docs.flutter.dev/platform-integration/windows/setup).

## 4. Run on an Android emulator or phone

Install Android Studio and use SDK Manager to install Android SDK Platform, Build-Tools, Command-line Tools, Platform-Tools, Emulator, CMake, and NDK components. The app derives compile SDK, target SDK, minimum SDK, and NDK versions from Flutter; use the versions required by your installed Flutter SDK/build output.

The repository specifies these build components:

| Component | Repository setting |
| --- | --- |
| Android Gradle Plugin | `9.1.0` in `android/settings.gradle.kts` |
| Kotlin plugin declaration | `2.4.0`, declared with `apply false` |
| Gradle wrapper | `9.3.1` |
| Java/Kotlin compilation target | Java 17 / JVM 17 |

Use a JDK compatible with this Gradle/AGP combination; inspect the Java selected by Flutter using `flutter doctor -v`. Gradle is downloaded through the repository wrapper, so a global Gradle installation is unnecessary. Source: [AGP compatibility documentation](https://developer.android.com/build/releases/agp-9-1-0-release-notes).

The inspected `android/local.properties` contains paths from a specific machine, including an Android SDK under the Administrator account. Ensure `sdk.dir` and `flutter.sdk` point to your actual installations. Do not copy another developer's SDK paths.

```powershell
flutter doctor --android-licenses
flutter doctor -v
flutter pub get
flutter emulators
flutter devices
```

Start a virtual device in Android Studio Device Manager, or connect a phone with USB debugging enabled and authorize the computer. Then replace DEVICE_ID with an ID from `flutter devices`:

```powershell
flutter run -d DEVICE_ID
```

Source: [Flutter Android setup](https://docs.flutter.dev/platform-integration/android/setup).

**Networking configuration:** the main Android manifest includes INTERNET permission. Debug builds permit cleartext HTTP for a local backend. Use HTTPS for release builds and real account data.

## 5. Configure the API

The API URL can be supplied at build/run time. If omitted, the app uses the previous remote address in `lib/api_services.dart`:

```dart
static const String baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://158.62.33.112:5000/api',
);
```

The default is a remote server, not a server launched by Flutter. Its availability was not tested. For local development, start the SIA_CareSync backend and pass `--dart-define=API_BASE_URL=...` to `flutter run`. This is a compile-time setting; restart with the new value when switching servers.

The web repository's root scripts install and run its Express backend and Vite frontend. From that repository, create `backend/.env` from `backend/.env.example`, set `MONGO_URI` to the **same MongoDB database used by the web backend** and set a strong `JWT_SECRET`, then run `npm run install:all` and `npm run dev`. The backend listens on port 5000 by default; Vite serves the web app on port 3000 and proxies `/api` to port 5000. Keep `backend/.env` out of Git. The mobile app connects to the backend HTTP API, never directly to MongoDB.

Examples from this Flutter repository:

```powershell
flutter run -d windows --dart-define=API_BASE_URL=http://localhost:5000/api
flutter run -d DEVICE_ID --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
```

The second command is for the Android Studio emulator. Replace `DEVICE_ID` with the emulator ID from `flutter devices`.

For a backend running on your development computer, use the address appropriate to the client:

| Client | Example base URL |
| --- | --- |
| Windows desktop on the same computer | `http://localhost:5000/api` |
| Android Studio emulator | `http://10.0.2.2:5000/api` |
| Physical phone | `http://YOUR_COMPUTER_LAN_IP:5000/api` |
| Browser on the same computer | `http://localhost:5000/api` |

For a phone, the server must listen on a reachable interface, both devices must have network connectivity, and the firewall must allow the backend port. Phone/emulator `localhost` refers to that device.

The SIA_CareSync backend uses Node.js, Express, Mongoose, and MongoDB. It creates doctor slots on demand when they are requested, but doctors must first exist as users with the `Doctor` role.

### API contract used by the client

Paths below are appended to the base URL, which already includes `/api`.

| Method | Path | Request |
| --- | --- | --- |
| POST | `/users/register` | `firstName`, `lastName`, `email`, `password`, optional `contactNumber` |
| POST | `/users/login` | `email`, `password` |
| GET | `/users/me` | Bearer token; helper exists in API service. |
| GET | `/users/doctors` | Bearer token |
| GET | `/slots` | Bearer token; query `doctorId`, `date` as yyyy-MM-dd, `status=Available` |
| POST | `/appointments` | Bearer token; `doctorId`, `date`, `timeSlot`, `slotId`, `reason` |
| GET | `/appointments` | Bearer token |
| PATCH | `/appointments/{id}/cancel` | Bearer token; `reason` |

The service expects JSON objects with a top-level `data` field. List requests expect a list in `data`; other methods expect an object. Login reads `data.token` and saves it. Failed responses should contain a `message` field. HTML error pages can cause JSON decoding errors because the service decodes the body before checking the status.

Use a development account for verification. The currently configured HTTP endpoint transmits credentials and bearer tokens without transport encryption; use HTTPS for real account data.

## 6. Browser and other desktop targets

The platform folders exist, but this review did not verify successful builds on each platform.

- **Web:** install Chrome, run `flutter pub get`, then `flutter run -d chrome`. The API must allow the browser origin through CORS, including authorization/content-type headers and the methods above. HTTPS pages cannot normally call the current HTTP API because of mixed-content restrictions. Secure storage also requires a suitable browser security context; localhost is the usual development choice.
- **macOS:** use a Mac with the Flutter/Xcode toolchain. The current DebugProfile and Release entitlements lack outgoing-network client access and Keychain Sharing. Configure those capabilities before relying on API requests and secure token storage.
- **iOS:** use a Mac with Xcode, an iOS simulator or provisioned device, and plugin tooling required by `flutter doctor`. Review App Transport Security when using the HTTP endpoint.
- **Linux:** install the Flutter Linux compiler/GTK toolchain and the secure-storage native dependencies. Version 9.2.4 documents `libsecret-1-dev` and `libjsoncpp-dev` for building; runtime library package names vary by distribution. A functioning desktop secret service is needed for token storage.

Follow the [version-specific secure-storage instructions](https://pub.dev/packages/flutter_secure_storage/versions/9.2.4), particularly the Linux dependencies and macOS Keychain capability. Complete the target's setup checklist from `flutter doctor -v` before running `flutter run -d macos`, `flutter run -d linux`, or an iOS device ID.

## 7. Verify the installation

```powershell
flutter analyze
flutter test
```

The widget test checks navigation from patient login to registration.

For a functional check against a development backend:

1. Launch the app and confirm the login screen renders.
2. Register a test account or use a provided development account.
3. Log in and confirm doctors load.
4. Choose a doctor and a date with available seeded slots.
5. Book an appointment and confirm it appears under Appointments.
6. Cancel it and confirm the list refreshes.
7. Log out and confirm the login screen returns.

An empty doctor or slot list may mean the backend has no seed data.

## 8. Common setup problems

| Symptom | What to check |
| --- | --- |
| `flutter` not recognized | Flutter installation and PATH; restart the terminal. |
| Dart version solving failure | Bundled Dart must satisfy `>=3.13.0 <4.0.0`. |
| Windows compiler unavailable | Visual Studio C++ workload and Windows SDK. |
| Plugin symlink error | Enable Windows Developer Mode. |
| Android SDK not found | Correct machine-specific paths in `android/local.properties`. |
| Gradle/JDK failure | Compare `flutter doctor -v` Java selection with the pinned build tools. |
| Login/network request fails | API URL, backend process, reachable host/port, platform networking policy. |
| Browser request blocked | CORS, mixed content, and browser console errors. |
| Login response succeeds but token storage fails | Platform secure-storage setup and permissions. |
| JSON `FormatException` | Backend may have returned HTML, an empty body, or incompatible JSON. |
| Login or booking API request fails | Check the selected `API_BASE_URL`, backend process, and device-to-server network access. |

## 9. Review scope

This walkthrough was prepared from application code, dependency manifests, Android configuration, macOS entitlements, and the existing widget test. Flutter and Dart were not found on the inspection shell's PATH. No dependency installation, build, test execution, or live backend validation was performed. Existing build/cache directories do not establish that a fresh checkout will run.

## 10. Complete resolved package inventory

The following inventory is extracted from `pubspec.lock`. Transitive packages are installed automatically by `flutter pub get`; do not add each one manually to `pubspec.yaml`. SDK package versions recorded as `0.0.0` are placeholders managed by Flutter.

| Package | Version | Dependency type |
| --- | --- | --- |
| `args` | 2.7.0 | transitive |
| `async` | 2.13.1 | transitive |
| `boolean_selector` | 2.1.2 | transitive |
| `characters` | 1.4.1 | transitive |
| `clock` | 1.1.3 | transitive |
| `code_assets` | 1.2.1 | transitive |
| `collection` | 1.19.1 | transitive |
| `crypto` | 3.0.7 | transitive |
| `cupertino_icons` | 1.0.9 | direct main |
| `fake_async` | 1.3.3 | transitive |
| `ffi` | 2.2.0 | transitive |
| `flutter` | 0.0.0 | direct main |
| `flutter_lints` | 6.0.0 | direct dev |
| `flutter_secure_storage` | 9.2.4 | direct main |
| `flutter_secure_storage_linux` | 1.2.3 | transitive |
| `flutter_secure_storage_macos` | 3.1.3 | transitive |
| `flutter_secure_storage_platform_interface` | 1.1.2 | transitive |
| `flutter_secure_storage_web` | 1.2.1 | transitive |
| `flutter_secure_storage_windows` | 3.1.2 | transitive |
| `flutter_test` | 0.0.0 | direct dev |
| `flutter_web_plugins` | 0.0.0 | transitive |
| `hooks` | 2.0.2 | transitive |
| `http` | 1.6.0 | direct main |
| `http_parser` | 4.1.2 | transitive |
| `intl` | 0.19.0 | direct main |
| `jni` | 1.0.3 | transitive |
| `jni_flutter` | 1.0.3 | transitive |
| `jni_util` | 1.0.0 | transitive |
| `js` | 0.6.7 | transitive |
| `leak_tracker` | 11.0.2 | transitive |
| `leak_tracker_flutter_testing` | 3.0.10 | transitive |
| `leak_tracker_testing` | 3.0.2 | transitive |
| `lints` | 6.1.0 | transitive |
| `logging` | 1.3.0 | transitive |
| `matcher` | 0.12.20 | transitive |
| `material_color_utilities` | 0.13.0 | transitive |
| `meta` | 1.18.3 | transitive |
| `objective_c` | 9.5.0 | transitive |
| `package_config` | 3.0.0 | transitive |
| `path` | 1.9.1 | transitive |
| `path_provider` | 2.1.6 | transitive |
| `path_provider_android` | 2.3.1 | transitive |
| `path_provider_foundation` | 2.6.0 | transitive |
| `path_provider_linux` | 2.2.2 | transitive |
| `path_provider_platform_interface` | 2.1.3 | transitive |
| `path_provider_windows` | 2.3.0 | transitive |
| `platform` | 3.2.0 | transitive |
| `plugin_platform_interface` | 2.1.8 | transitive |
| `pub_semver` | 2.2.1 | transitive |
| `record_use` | 0.6.0 | transitive |
| `sky_engine` | 0.0.0 | transitive |
| `source_span` | 1.10.2 | transitive |
| `stack_trace` | 1.12.2 | transitive |
| `stream_channel` | 2.1.4 | transitive |
| `string_scanner` | 1.4.1 | transitive |
| `term_glyph` | 1.2.2 | transitive |
| `test_api` | 0.7.12 | transitive |
| `typed_data` | 1.4.0 | transitive |
| `vector_math` | 2.4.0 | transitive |
| `vm_service` | 15.3.0 | transitive |
| `web` | 1.1.1 | transitive |
| `win32` | 5.15.0 | transitive |
| `xdg_directories` | 1.1.0 | transitive |
| `yaml` | 3.1.4 | transitive |

