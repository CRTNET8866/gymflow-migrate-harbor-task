#!/usr/bin/env bash
# Reference solution for the GymFlow storage-migration task.
# Applies reference.patch to the initial workspace and verifies the suite.
set -euo pipefail

APP_DIR="${GYMFLOW_ROOT:-/app}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cd "$APP_DIR"
git apply --whitespace=nowarn "$SCRIPT_DIR/reference.patch"
flutter pub get --offline
flutter analyze --fatal-infos
flutter test
echo "reference storage migration applied and verified"
