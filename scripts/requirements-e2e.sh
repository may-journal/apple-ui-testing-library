#!/usr/bin/env bash
# Runs the system tests on a shut-down simulator you own, then shuts it down. Usage: make requirements-e2e SIMULATOR_ID=<UDID>
# ONLY=<class or class/test> picks tests, and PICTURES=<folder> shoots each moment there, in LOOK=dark or light.
set -euo pipefail

: "${PROJECT:?}"
if [[ -z "${SIMULATOR_ID:-}" ]]; then
  echo 'Set SIMULATOR_ID to your shut-down simulator UDID' >&2
  exit 1
fi

destination="platform=iOS Simulator,id=$SIMULATOR_ID"
derived_data=.build/SystemDerivedData
watcher=
look=

ends() {
  # Nothing that fails here may keep the simulator from being shut down.
  [[ -z "$watcher" ]] || kill "$watcher" 2>/dev/null || true
  [[ -z "$look" ]] || xcrun simctl ui "$SIMULATOR_ID" appearance "$look" || true
  xcrun simctl shutdown "$SIMULATOR_ID"
}

# shoots_moments: answers each request in PICTURES with a picture of the simulator, as a capture script does.
shoots_moments() {
  while sleep 0.05; do
    for wants in "$PICTURES"/*.wants; do
      [[ -e "$wants" ]] || continue
      if xcrun simctl io "$SIMULATOR_ID" screenshot --display=1 "${wants%.wants}.png" 2>/dev/null; then
        mv "$wants" "${wants%.wants}.taken"
      else
        echo "Could not shoot ${wants%.wants}; trying again" >&2
      fi
    done
  done
}

xcrun simctl boot "$SIMULATOR_ID"
trap ends EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM
xcrun simctl bootstatus "$SIMULATOR_ID" -b
look=$(xcrun simctl ui "$SIMULATOR_ID" appearance)
# A new simulator ignores the look a test asks for until simctl has changed it once.
xcrun simctl ui "$SIMULATOR_ID" appearance dark
xcrun simctl ui "$SIMULATOR_ID" appearance "${LOOK:-light}"
if [[ -n "${PICTURES:-}" ]]; then
  mkdir -p "$PICTURES"
  # The test runner has a working directory of its own.
  PICTURES=$(cd "$PICTURES" && pwd)
  export TEST_RUNNER_SCREENSHOT_SHUTTER="$PICTURES" TEST_RUNNER_SCREENSHOT_LOOK="${LOOK:-light}"
  xcrun simctl status_bar "$SIMULATOR_ID" override --time 9:41 --batteryState charged --batteryLevel 100
  shoots_moments &
  watcher=$!
fi
xcodebuild -project "$PROJECT" -derivedDataPath "$derived_data" build-for-testing \
  -scheme SystemTests -destination "$destination" CODE_SIGNING_ALLOWED=NO
xcodebuild -project "$PROJECT" -derivedDataPath "$derived_data" test-without-building \
  -scheme SystemTests -destination "$destination" -parallel-testing-enabled NO \
  "-only-testing:UITestingLibrarySystemTests${ONLY:+/$ONLY}" -collect-test-diagnostics never \
  CODE_SIGNING_ALLOWED=NO
