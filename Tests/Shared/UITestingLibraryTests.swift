// Each acceptance in `docs/requirements/` has one test named for it,
// which never reads view types, view models or private state.
// Each test uses a real `TestHost` screen,
// and a flipped Given must make the failure name the Then.

import Testing

/// The one serialized parent every requirement suite nests under (ADR 0005). Both bundles
/// compile this folder, so each platform-neutral acceptance has one test run on both.
@Suite(.serialized)
struct UITestingLibraryTests {}
