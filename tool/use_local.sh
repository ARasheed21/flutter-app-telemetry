#!/usr/bin/env bash
# Lets the packages use each other from this folder instead of a release.
set -euo pipefail
cd "$(dirname "$0")/.."
printf 'dependency_overrides:\n  app_telemetry:\n    path: ../app_telemetry\n' \
  >app_telemetry_firebase/pubspec_overrides.yaml
printf 'dependency_overrides:\n  app_telemetry:\n    path: ../../app_telemetry\n' \
  >app_telemetry_firebase/example/pubspec_overrides.yaml
