#!/usr/bin/env bash
# Runs the touch tests on an iOS Simulator it creates and deletes on exit, using `make requirements-simulator`.
# It fails if `xcrun simctl list devices` still lists that Simulator, and passes extra arguments to xcodebuild.
set -euo pipefail

: "${PROJECT:?}" "${DERIVED_DATA:?}" "${SIMULATOR_TYPE:?}"

simulator_id=$(xcrun simctl create "UITestingLibrary requirements $$" "$SIMULATOR_TYPE")

remove_simulator() {
  xcrun simctl shutdown "$simulator_id" 2>/dev/null || true
  xcrun simctl delete "$simulator_id"
  if xcrun simctl list devices | grep -q "$simulator_id"; then
    echo "Simulator $simulator_id is still listed after its run" >&2
    exit 1
  fi
}
# Cleanup runs once, on exit; a signal exits with its own status, which runs it.
trap remove_simulator EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

destination="platform=iOS Simulator,id=$simulator_id"
xcodebuild -project "$PROJECT" -derivedDataPath "$DERIVED_DATA" build-for-testing \
  -scheme TestHost -destination "$destination" CODE_SIGNING_ALLOWED=NO "$@"
xcodebuild -project "$PROJECT" -derivedDataPath "$DERIVED_DATA" test-without-building \
  -scheme TestHost -destination "$destination" -collect-test-diagnostics never \
  CODE_SIGNING_ALLOWED=NO "$@"
