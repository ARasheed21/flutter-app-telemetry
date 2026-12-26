# flutter-app-telemetry

Crash reports and analytics for Flutter apps: set up once, used by every project through one small contract.

| Package | What it is |
| --- | --- |
| `app_telemetry` | The contract and its rules, in pure Dart without dependencies |
| `app_telemetry_firebase` | Firebase Crashlytics and Google Analytics behind it, started with one call |

A project calls `Reporter` and `Analytics`. A service implements `CrashSink` or `AnalyticsSink`. `Telemetry` connects the two, so another service never changes the code of a project.

## Add it to a project

1. Add the package. A pure Dart package of the project can use `app_telemetry` in the same way, with the **same `ref`**.

   ```yaml
   dependencies:
     app_telemetry_firebase:
       git:
         url: https://github.com/ARasheed21/flutter-app-telemetry
         path: app_telemetry_firebase
         ref: v0.1.0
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

## What it guarantees

- **It does not disturb the app.** Nothing throws into the app or makes a tap wait. Without Firebase, the app starts after at most a few seconds and works.
- **Only valid events are sent.** Names have up to 40 small letters, digits and `_`, an event has up to 25 values, and text is cut at 100 characters. A wrong event stops development with an assertion and is dropped in a release.
- **Private data stays on the phone.**
  - Values with names like `email`, `password`, `token`, `phone`, `address` or `username` are left out.
  - Email addresses and login tokens are removed from all text.
  - The console of a release follows the same rules, because a computer connected to the phone can read it.
  - Only errors of the program (`Error`) are sent with their text, and only its first line. Other exceptions are sent as their type and stack trace, because their text often repeats what failed. `describeError` may allow more for types the project knows; return `null` for all others.
- **Each service can be switched.** `telemetry.setEnabled(analytics: false)` works while the app runs. The kit does not remember the choice; pass it to the start call the next time.

It cannot know that a person's name is in a free text. Keep such text out of events and steps.

## Tests of a project

`package:app_telemetry/testing.dart`, also as `package:app_telemetry_firebase/testing.dart`, has `RecordingAnalytics` for code that takes `Analytics`, and a recording sink for each service.

## Working on the kit

Run `tool/use_local.sh` once, so that the packages use each other from this folder. For a release:

1. Set the new version in both `pubspec.yaml` files, in the `ref` of `app_telemetry_firebase` and in this README.
2. Merge, then tag that commit with the same version, such as `v0.1.0`.
