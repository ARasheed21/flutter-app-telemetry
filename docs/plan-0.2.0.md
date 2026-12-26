# Version 0.2.0: Implementation Plan

**Goal:** push messages for any project behind one small contract, independent of the telemetry packages.

**Architecture:** `FirebasePushService` passes on what `firebase_messaging` offers. `KitPushMessages` adds the rules, and is tested with a fake service.

**Spec:** https://claude.ai/artifact/HqbUjgcCJeo5DMhaUsGyV2, approved on 26 December 2026.

## Changes to the approved contract

- `register()` and `unregister()` return whether they worked. After a logout without a connection the app has to try again, and could not know it otherwise.
- `PushPermission.unavailable` is new, so that an app without Firebase does not offer messages that never come.

## Review focus

1. The tap that started the app comes before anybody listens, or comes twice.
2. A logout and a login right after it, while Google is slow.
3. An address that arrives after the logout must not reach the backend.
4. Firebase does not start, or never answers.
5. Adding push installs no telemetry package, and the other way round.

## Tasks

- [x] 1. Contract and rules (`app_push_firebase`)
- [x] 2. `FakePushMessages` for the tests of a project
- [x] 3. Example app, README, changelogs, CI
- [ ] 4. Android build on GitHub, review, then tag `v0.2.0`
