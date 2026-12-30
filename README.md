# flutter-app-telemetry

Crash reports, analytics, push messages and remote settings for Flutter apps: set up once, used by every project through small contracts.

| Package | What it is |
| --- | --- |
| `app_telemetry` | The contract and its rules, in pure Dart without dependencies |
| `app_telemetry_firebase` | Firebase Crashlytics and Google Analytics behind it, started with one call |
| `app_push_firebase` | Push messages through Firebase Cloud Messaging, started with one call |
| `app_remote_settings_firebase` | Settings and feature switches through Firebase Remote Config, started with one call |

Telemetry, push and remote settings do not depend on each other. Take what the project needs.

With telemetry, a project calls `Reporter` and `Analytics`. A service implements `CrashSink` or `AnalyticsSink`. `Telemetry` connects the two, so another service never changes the code of a project.

## Add telemetry to a project

1. Add the package. A pure Dart package of the project can use `app_telemetry` in the same way, with the **same `ref`**.

   ```yaml
   dependencies:
     app_telemetry_firebase:
       git:
         url: https://github.com/ARasheed21/flutter-app-telemetry
         path: app_telemetry_firebase
         ref: v0.3.1
   ```

2. Create a Firebase project with Google Analytics, add the Android app and put its `google-services.json` into `android/app/`. In a public repository, keep it out of git.

3. Add the Gradle plugins, in `android/settings.gradle.kts`:

   ```kotlin
   id("com.google.gms.google-services") version "4.6.0" apply false
   id("com.google.firebase.crashlytics") version "3.0.8" apply false
   ```

   and in `android/app/build.gradle.kts`, so that the app also builds without the file:

   ```kotlin
   plugins {
       // ...
       id("com.google.gms.google-services") apply false
       id("com.google.firebase.crashlytics") apply false
   }

   if (file("google-services.json").exists()) {
       apply(plugin = "com.google.gms.google-services")
       apply(plugin = "com.google.firebase.crashlytics")
   }
   ```

   Google Analytics needs `org.jetbrains.kotlin.android` 2.3 or newer in `android/settings.gradle.kts`. With 2.2 the build stops with "Module was compiled with an incompatible version of Kotlin".

4. Copy the permission and the three `meta-data` entries from the [example's manifest](app_telemetry_firebase/example/android/app/src/main/AndroidManifest.xml). They need `xmlns:tools` in the first line. With them nothing is collected before the start call, and never an advertising id.

5. Start it in `main()`:

   ```dart
   WidgetsFlutterBinding.ensureInitialized();
   final Telemetry telemetry = await startFirebaseTelemetry(
     crashReports: true,
     analytics: true,
   );
   ```

   For development, use `Telemetry.console()` instead. It sends nothing and shows everything on the console.

6. Write the project's events and report its screens:

   ```dart
   final class ProductViewed extends AnalyticsEvent {
     ProductViewed(String id) : super('view_item', {'item_id': id});
   }

   telemetry.track(ProductViewed(product.id));

   ScreenTracker(
     changes: router.routerDelegate, // go_router
     current: () => router.routerDelegate.currentConfiguration.fullPath,
     analytics: telemetry,
   );
   ```

7. For a release with `--obfuscate`, upload the symbols before anyone uses it. Without them the reports cannot be read.

   ```sh
   firebase crashlytics:symbols:upload --app=<Firebase app id> build/symbols
   ```

The [example](app_telemetry_firebase/example) shows all of this, with a button for each kind of report. To check a new Firebase project with it, add an app `com.example.telemetry_example` there.

## Add push messages to a project

1. Add the package. A project that has telemetry too may use another `ref` there.

   ```yaml
   dependencies:
     app_push_firebase:
       git:
         url: https://github.com/ARasheed21/flutter-app-telemetry
         path: app_push_firebase
         ref: v0.3.1
   ```

2. Do steps 2 and 3 of telemetry, if the project has not done them. Push alone needs only the plugin `com.google.gms.google-services`.

3. Copy the four `messaging` entries from the [example's manifest](app_telemetry_firebase/example/android/app/src/main/AndroidManifest.xml), the [icon](app_telemetry_firebase/example/android/app/src/main/res/drawable/ic_notification.xml) and the channel in [`MainActivity`](app_telemetry_firebase/example/android/app/src/main/kotlin/com/example/telemetry_example/MainActivity.kt). Android shows the name of the channel in its settings. With them, Google learns nothing about a phone before `register()`.

4. Start it in `main()`, after telemetry if there is any:

   ```dart
   final PushMessages push = await startFirebasePush();
   ```

5. Listen, and register when the customer agrees:

   ```dart
   push.addresses.listen(backend.sendMessagesTo);
   push.opened.listen((message) => router.go(pageFor(message.data)));
   push.arrived.listen(showInTheApp); // Android shows nothing while the app is open

   // Ask when the customer sees what the messages are good for, not at the first start.
   if (await push.askPermission() == PushPermission.allowed) await push.register();
   ```

   At every later start, call `register()` if `permission()` is `allowed`. After a logout, call `unregister()`, and again at the next start if it returned `false`.

6. The backend sends with the [HTTP v1 API](https://firebase.google.com/docs/cloud-messaging/send/v1-api) to the field `fid`. The address is a Firebase installation id, not a registration token.

It guarantees that:

- **No tap is lost or told twice**, also the one that started the app. Taps wait until the project listens.
- **A message that arrives is told once.** `firebase_messaging` 17.0 can repeat one.
- **It does not disturb the app.** Nothing throws. Without Firebase the permission is `unavailable`, and a start that takes over three seconds is given up.
- **A login right after a logout wins**, because calls reach Google in order.

`package:app_push_firebase/testing.dart` has `FakePushMessages`, with which a test sends messages and taps.

All Firebase packages of an app share one `firebase_core`, and this package needs 5.1 or a later 5. If versions do not fit, `pub get` stops with an explanation.

## Add remote settings to a project

1. Add the package. It may use another `ref` than the others.

   ```yaml
   dependencies:
     app_remote_settings_firebase:
       git:
         url: https://github.com/ARasheed21/flutter-app-telemetry
         path: app_remote_settings_firebase
         ref: v0.3.1
   ```

2. Do steps 2 and 3 of telemetry, if the project has not done them. Remote settings alone need only the plugin `com.google.gms.google-services`, and no Google Analytics.

3. List the settings of the project, each with the value that counts without Firebase:

   ```dart
   abstract final class ShopSettings {
     static const paymentsEnabled = FlagSetting('payments_enabled', builtIn: true);
     static const minimumBuild = NumberSetting('minimum_build', builtIn: 0, min: 0);
     static const notice = TextSetting('shop_notice', builtIn: '', maxLength: 200);
   }
   ```

4. Start them in `main()`, and read them anywhere:

   ```dart
   final RemoteSettings settings = await startFirebaseRemoteSettings();

   if (settings.read(ShopSettings.paymentsEnabled)) showPayButton();
   settings.changes.listen((_) => rebuild());
   ```

5. To change a value, create a parameter with the same name in the Firebase console under Remote Config, and publish it.

It guarantees that:

- **The app never waits for new values.** It starts with those that the phone loaded last, also without a connection. New ones are loaded in the background, and a change that is published while the app is open arrives at once.
- **A wrong value is not used.** The built-in one counts instead, and `onError` hears the name of the setting. Firebase itself would read a flag with the text `ture` as off.
- **It does not disturb the app.** Nothing throws. Without Firebase all settings have their built-in values. When it needs more than three seconds, they have them until it is ready.

Everyone who has the app can read all values. Never put a key, a password or the address of a server there. A setting that changes the layout of a page is best read once, when the page opens.

`FixedRemoteSettings` holds chosen values, for tests and for development builds without Firebase.

## What telemetry guarantees

- **It does not disturb the app.** Nothing throws into the app or makes a tap wait. Without Firebase, the app starts after at most a few seconds and works.
- **Only valid events are sent.** Names have up to 40 small letters, digits and `_`, an event has up to 25 values, and text is cut at 100 characters. A wrong event stops development with an assertion and is dropped in a release.
- **Private data stays on the phone.**
  - Values with names like `email`, `password`, `token`, `phone`, `address` or `username` are left out.
  - Email addresses and login tokens are removed from all text.
  - The console of a release follows the same rules, because a computer connected to the phone can read it.
  - Only errors of the program (`Error`) are sent with their text, and only its first line. Other exceptions are sent as their type and stack trace, because their text often repeats what failed. `describeError` may allow more for types the project knows; return `null` for all others.
- **Each service can be switched.** `telemetry.setEnabled(analytics: false)` works while the app runs. The kit does not remember the choice; pass it to the start call the next time.

It cannot know that a person's name is in a free text. Keep such text out of events and steps.

## Tests of a project with telemetry

`package:app_telemetry/testing.dart`, also as `package:app_telemetry_firebase/testing.dart`, has `RecordingAnalytics` for code that takes `Analytics`, and a recording sink for each service.

## Working on the kit

Run `tool/use_local.sh` once, so that the packages use each other from this folder. For a release:

1. Set the new version in the four `pubspec.yaml` files, in the `ref` of `app_telemetry_firebase` and in this README. All packages share one version. Write in each `CHANGELOG.md` what changed for that package, or that nothing did.
2. Merge, then tag that commit with the same version, such as `v0.3.1`.
