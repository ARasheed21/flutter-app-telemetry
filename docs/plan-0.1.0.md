# Version 0.1.0: Implementation Plan

> **For agentic workers:** use superpowers:executing-plans to implement this plan task by task.

**Goal:** one small contract for crash reports and analytics that any project can use, and Firebase behind it.

**Architecture:** `app_telemetry` is pure Dart: the interfaces a project calls (`Reporter`, `Analytics`), the interfaces a service provides (`CrashSink`, `AnalyticsSink`), and `Telemetry`, which connects them and applies every rule once. `app_telemetry_firebase` starts Firebase, catches uncaught errors and passes everything on.

**Spec:** https://claude.ai/artifact/VrrjKxqPiz1fHkqKbwkhwq, approved on 26 December 2026.

## Global constraints

- `app_telemetry` has no dependencies outside the Dart SDK. Only `app_telemetry_firebase` knows Flutter and Firebase.
- Nothing here ever throws into the app, except a wrong event while assertions are on.
- Versions that work with Flutter 3.38: firebase_core 5.1, firebase_crashlytics 6.0, firebase_analytics 13.0.
- Every test is written and seen failing first. Analyzer and formatter are clean.

## Review focus

1. An exception whose text holds an address or an email: neither the report nor the steps before it contain them.
2. A service that throws, fails later or never answers: the app does not notice, and later calls still arrive in order.
3. Firebase does not start: the app starts, and errors are still on the console.
4. A service is switched off while the app runs: nothing more is handed to it.
5. Another handler for uncaught errors was there before: it is still called.

## Tasks

- [x] 1. Contract, `Telemetry` and its rules (`app_telemetry`)
- [x] 2. Recording sinks for tests (`package:app_telemetry/testing.dart`)
- [x] 3. `startFirebaseTelemetry`, uncaught errors, `ScreenTracker` (`app_telemetry_firebase`)
- [x] 4. Example app, README, CI
- [ ] 5. Review, then tag `v0.1.0`
