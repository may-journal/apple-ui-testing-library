# Repo tasks. Run: make fitness, make requirements, make requirements-simulator,
# make requirements-coverage, make requirements-timing, and opt in to make requirements-e2e
#
# Each hosted bundle is built for testing and then run without building, so a build failure reads
# apart from a test failure, and no diagnostics are collected. All output goes to .build/DerivedData
# inside the checkout, so parallel checkouts never share build state. The iOS bundle runs natively on
# this Mac as Designed for iPad and never boots a Simulator; requirements-simulator creates one for
# the touch tests. The logic of the other targets lives in scripts/, so this file holds only
# variables and calls.

FITNESS_INSTALL = $(HOME)/.local/share/may-journal/fitness/fitness-install
PROJECT = UITestingLibrary.xcodeproj
DERIVED_DATA = .build/DerivedData
IOS_DESTINATION = platform=macOS,variant=Designed for iPad
MAC_DESTINATION = platform=macOS
# The device requirements-simulator creates, on the newest iOS runtime installed.
SIMULATOR_TYPE ?= iPhone 17
# The tests that need a finger, which only a Simulator makes in process: a drag, a double tap
# and a menu control's tap. The pictures and bars run there too, as a capture run does.
SIMULATOR_SUITE = UITestingLibraryTests/UITestingLibraryTests
SIMULATOR_TESTS = $(SIMULATOR_SUITE)/Touching $(SIMULATOR_SUITE)/Gesturing/test0011_1() \
	$(SIMULATOR_SUITE)/Acting/test0003_7() $(SIMULATOR_SUITE)/Picturing \
	$(SIMULATOR_SUITE)/BusyPicturing $(SIMULATOR_SUITE)/PhonePicturing \
	$(SIMULATOR_SUITE)/BarTapping $(SIMULATOR_SUITE)/FullBar
XCODEBUILD = xcodebuild -project $(PROJECT) -derivedDataPath $(DERIVED_DATA)
# YES only under requirements-coverage, whose script reads PROFILE_DATA after each run.
CODE_COVERAGE ?= NO
PROFILE_DATA = $(DERIVED_DATA)/Build/ProfileData
COVERAGE_DIR = .build/coverage
# The targets the hosted bundles run; the other two need a system test.
LIBRARY_SOURCES = Sources/UITestingLibrary Sources/UITestingLibraryPictures
IOS_TEST_BINARY = $(DERIVED_DATA)/Build/Products/Debug-iphoneos/TestHost.app/PlugIns/UITestingLibraryTests.xctest/UITestingLibraryTests
MAC_TEST_BINARY = $(DERIVED_DATA)/Build/Products/Debug/TestHostMac.app/Contents/PlugIns/UITestingLibraryTestsMac.xctest/Contents/MacOS/UITestingLibraryTestsMac

# $(call run-hosted-tests,scheme,destination): build the scheme for testing, then run it.
run-hosted-tests = $(XCODEBUILD) build-for-testing -scheme $(1) -destination '$(2)' \
	-enableCodeCoverage $(CODE_COVERAGE) \
	&& $(XCODEBUILD) test-without-building -scheme $(1) -destination '$(2)' \
	-enableCodeCoverage $(CODE_COVERAGE) -collect-test-diagnostics never

export PROJECT DERIVED_DATA SIMULATOR_TYPE SIMULATOR_ID COVERAGE_DIR PROFILE_DATA LIBRARY_SOURCES IOS_TEST_BINARY MAC_TEST_BINARY

.PHONY: hooks fitness format generate requirements requirements-ios requirements-mac \
	requirements-simulator requirements-coverage requirements-timing requirements-e2e

# Use the org-synced hooks in .fitness-hooks (see .github/fitness-setup.md once synced).
hooks:
	git config --local core.hooksPath .fitness-hooks

# Run the full fitness suite, as CI does.
fitness:
	"$(FITNESS_INSTALL)" --version latest

# Wrap and indent every Swift file with the toolchain's swift-format, per .swift-format.
format:
	xcrun swift-format format --in-place --recursive --configuration .swift-format Sources TestHost Tests

# Generate the Xcode project from project.yml. The .xcodeproj is ignored by git.
generate:
	xcodegen generate --quiet

# Build and run the hosted test bundles on both platforms, then the touch tests on a Simulator.
requirements: requirements-ios requirements-mac requirements-simulator

# Only the iOS targets sign with a team, so only this run may update provisioning.
requirements-ios: XCODEBUILD += -allowProvisioningUpdates
requirements-ios: generate
	$(call run-hosted-tests,TestHost,$(IOS_DESTINATION))

requirements-mac: generate
	$(call run-hosted-tests,TestHostMac,$(MAC_DESTINATION))

# Run the touch tests on an iOS Simulator the script creates, then deletes, even on failure.
requirements-simulator: generate
	scripts/requirements-simulator.sh $(foreach test,$(SIMULATOR_TESTS),'-only-testing:$(test)')

# Opt-in system tests on a shut-down simulator you own: make requirements-e2e SIMULATOR_ID=<UDID>.
# ONLY picks tests, and PICTURES and LOOK make it a capture run, as the script says.
requirements-e2e: generate
	scripts/requirements-e2e.sh

# Run both platforms with coverage on, then print the library's line coverage.
requirements-coverage:
	scripts/requirements-coverage.sh

# Run both platforms, then print time per host and phase, even after a failing test.
requirements-timing:
	scripts/requirements-timing.sh
