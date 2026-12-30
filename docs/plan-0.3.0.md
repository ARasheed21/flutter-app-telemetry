# Version 0.3.0: Implementation Plan

**Goal:** settings and feature switches that change without a release, for any project, independent of the telemetry and push packages.

**Architecture:** `FirebaseSettingsService` passes on what `firebase_remote_config` offers. `KitRemoteSettings` adds the rules, and is tested with a fake service.

**Spec:** https://claude.ai/artifact/5xRexMPbGuKh8LJVaSzm8v, approved on 30 December 2026.

## Changes to the approved contract

- The settings are `FlagSetting`, `NumberSetting` and `TextSetting` instead of `Setting.flag` and so on, because Dart cannot give the latter their own value types.

## Review focus

1. A wrong value in the console, above all for a switch.
2. The start without a connection, and Firebase that never answers.
3. A change that is published while the app is open, and one while it is closed.
4. Adding remote settings installs neither telemetry nor push, and the other way round.

## Tasks

- [x] 1. Settings, contract and rules (`app_remote_settings_firebase`)
- [x] 2. `FixedRemoteSettings` for tests and development
- [x] 3. Example app, README, changelogs, CI
- [ ] 4. Android build on GitHub, review, then tag `v0.3.0`
- [ ] 5. In a real project: a change while the app is closed arrives at the next start, in spite of the 12 hours between two loads
