# Visual regression tests

This document covers the image-capture-based visual regression testing system. It does **not** cover unit tests (see [Unit Tests](.github/unit-tests.md) for those).

**Future changes must not cause visual regressions.** Use the visual test system to verify that UI modifications produce the expected output.

## Overview

The visual regression test system works by:
1. Running gui-v2 in automated test mode with mock data
2. Navigating through the UI programmatically (clicking buttons, opening pages)
3. Capturing screenshots at each step
4. Comparing captured images against a known-good baseline using a separate comparison tool

## Running visual tests

### Capturing images

```bash
# Run the full smoke test suite (captures all pages)
./bin/venus-gui-v2 --mock --ui-test smoke/mock-maximal

# Override the capture output directory
VENUS_GUI_TEST_CAPTURE_DIR=~/my-captures ./bin/venus-gui-v2 --mock --ui-test smoke/mock-maximal

# Runtime route test for one QML type (no full smoke crawl)
./bin/venus-gui-v2 --mock --ui-test /pages/settings/PageSettingsConnectivity.qml
./bin/venus-gui-v2 --mock --ui-test /pages/BriefSidePanel.qml

# Capture one page, saved as tst_target_page-<TypeName>.png.
./bin/venus-gui-v2 --mock --ui-test-capture --ui-test /pages/BriefPage.qml

# Portrait (desktop): apply WxH before target-page routes resolve and
# before pages load. Width < height selects Theme.Portrait. The window
# size is fixed for that process.
./bin/venus-gui-v2 --mock --resolution 480x800 --ui-test /pages/BriefSidePanel.qml
./bin/venus-gui-v2 --mock --resolution 480x800 --ui-test smoke/mock-maximal
```

The `--mock` flag starts the application with the mock backend (no real hardware needed). The `--ui-test <path>` flag specifies the test configuration to run, relative to `tests/ui/`.
If `<path>` is not a known UI test configuration, it is treated as a destination QML type and
gui-v2 clicks the statically-identified UI needed to construct and show that type (nav bar,
list items, or StatusBar icons). Swipe-view roots (including Boat from the Victron.Boat
module, via `--ui-test /pages/boat/BoatPage.qml`) and overlay types such as the Brief side
panel are supported; they are not required to be PageStack `pushPage()` destinations.
Conditional children that are constructed but hidden are unresolvable rather than a
zero-click route that times out, except LevelsPage tabs: `--ui-test /pages/EnvironmentTab.qml`
(and TanksTab) clicks the TabBar label after opening Levels.
This target-page mode only supports routes where each click step has at least one statically
resolvable identifier (label/icon); purely data-driven labels without static fallback
are not currently resolvable.
`findItem()` also searches `QQuickItem` visual children so in-view `ListItemComponentModel`
rows can be clicked. Off-screen rows are created by scrolling the current page's `BaseListView`
when clicking, not while waiting.
For target-page mode, runtime QML errors (for example `ReferenceError` in bindings) are treated
as failures. Completion requires the target type to be constructed and shown, not only a
matching PageStack URL. When the route is a PageStack push, the last `pushPage()` must also
finish its stack transition (`PageStack.animating` false, `opened` true, and the stack at
x=0) and present that settled frame once before the test exits, so the destination page is
not torn down mid-slide. A second swap is not required: WaitUntil only polls with a timer,
and with UI animations disabled a static window may never swap again.
With `--ui-test-capture`, target-page mode also saves one image of the shown page. It does not
clear the image capture directory, so several runs (for example one per page) can save into one
directory. Mock timers are off and `UIAnimations` is 0, so repeated runs give the same image.

By default, captured images are stored in `<working-directory>/image-captures/` (configurable in the test JSON).

### Comparing images

The comparison tool lives in `tools/uicompare/`. It expects, relative to its working directory:
- `image-captures-baseline/` — known-good reference images
- `image-captures-candidate/` — newly captured candidate images

```bash
# Build and run the comparison tool
cmake -B build-uicompare -S tools/uicompare && cmake --build build-uicompare
cd build-uicompare && ./bin/uicompare
```

The tool provides a side-by-side visual interface showing differences, with pass/fail status for each image based on a similarity threshold.

Run it with `--headless` to compare the image sets without showing the UI. In that mode it prints a summary, optionally writes the per-image results to a JSON file with `--output`, and exits with a non-zero code if the two image sets are not equivalent:

```bash
./bin/uicompare --headless --error-tolerance 0.5 --output ui-comparison-results.json
```

`tools/ui_capture_and_compare.py` automates the whole sequence: it builds a baseline and a candidate revision, captures an image set with each, and then runs the comparison tool.

### Capturing with a custom branding plugin

To check how a custom branding plugin (see [Custom branding plugins](branding-plugins.md)) changes the UI,
capture the same pages with and without the plugin, and compare them.

Desktop builds load plugins from the `plugins/` directory next to the executable; there is no
option to load them from somewhere else. So:

1. Compile the plugin, and copy its `<Name>.json` into `<executable directory>/plugins/`.
2. Run the captures.
3. Remove the `.json` again, so that later captures show the Victron colors.

Capture both color schemes (`--colorScheme dark` and `--colorScheme light`), at 800x480 and at
480x800 (`--resolution`). These pages between them show most of the colors that custom branding
changes: `BriefPage`, `BriefSidePanel`, `OverviewPage`, `TanksTab`, `EnvironmentTab`,
`boat/BoatPage`, `SettingsPage`, `settings/PageSettingsDisplayAndAppearance`, `ControlCardsPage`
and `AuxCardsPage`, plus `NotificationsPage` with `--mock-conf multi-rs`, which has active
notifications.

The key navigation highlight is only drawn while key navigation is on, so the page captures
do not show it. To capture it, run the `smoke/key-navigation` test, which captures the highlight on a
navigation bar button and on the first settings list item:

```bash
./bin/venus-gui-v2 --mock --no-mock-timers --animation false --colorScheme light --ui-test smoke/key-navigation
```

UI tests cannot press keys yet, so the test turns on key navigation and gives each item the
focus directly. Like other test configurations, it needs an empty capture directory.

### Headless smoke test

Add `--ui-test-headless` to run a UI test without saving or comparing any images. Every screen is still navigated to and rendered, but the capture is discarded, and the result is printed to stdout (or stderr on failure):

```bash
QT_QPA_PLATFORM=offscreen ./bin/venus-gui-v2 --ui-test smoke/mock-maximal --ui-test-headless
```

When the test configuration sets `ExitWhenFinished`, gui-v2 exits with a non-zero code if any test step failed — with or without `--ui-test-headless`.

## Workflow for verifying changes

1. **Before your change**: run the visual tests to capture a baseline set of images
2. **Make your change**
3. **After your change**: run the visual tests again to capture candidate images
4. **Compare**: use the `uicompare` tool to review differences between baseline and candidate
5. **Review**: confirm that only expected differences appear (e.g. your intentional UI change) and no unintended regressions

For changes that intentionally modify the UI appearance, update the baseline images after confirming the new captures are correct.

`.github/workflows/run-ui-tests.yml` runs both halves of this on every pull request: a headless smoke test that fails if any test step failed, and an image comparison of the pull request against the commit it is based on. The image comparison is skipped while the pull request is a draft, and runs when it is marked ready for review. A UI test run that does not finish, or has a failed step, fails it, because its image set would be incomplete. Image differences do not fail the workflow; they are reported in the job summary, and the images that differ are uploaded as a workflow artifact.

Captures are not perfectly reproducible, so the workflow also runs the UI test on the baseline build twice and compares those two UI test runs with each other. That same-build result is the measurement error of the real comparison, and the job summary reports it as a noise floor. Do the same locally before concluding that a difference is real: capture a control set from the unchanged code and compare it, rather than comparing a single pair of runs.

## Test configuration

Each test is defined by a JSON file (e.g. `tests/ui/smoke/mock-maximal/mock-maximal.json`):

```json
{
    "ExitWhenFinished": true,
    "Logging": "info",
    "Tests": [
        "tst_brief.qml",
        "tst_overview.qml",
        "tst_settings.qml"
    ],
    "MockConfiguration": ":/data/mock/conf/maximal.json",
    "UIAnimations": 0,
    "Steps": {
        "CaptureAndCompare": {
            "ImageDir": "image-captures",
            "StabilizationInterval": 16,
            "MaximumStabilizationCaptures": 20,
            "FailIfComparisonFails": false
        },
        "WaitUntil": {
            "DefaultTimeout": 5000
        }
    }
}
```

Key configuration fields:

| Field | Purpose |
|-------|---------|
| `ExitWhenFinished` | Exit the application when all tests complete |
| `Tests` | List of QML test case files to execute in order |
| `MockConfiguration` | JSON file defining mock device/service data |
| `MockTimersActive` | Optional, default false. Mock timers are off during a UI test unless this is true |
| `UIAnimations` | UI animation duration override (0 disables animations for deterministic captures) |
| `Steps.CaptureAndCompare.ImageDir` | Output directory for captured images |
| `Steps.CaptureAndCompare.StabilizationInterval` | Milliseconds between capture attempts while waiting for page stabilization |
| `Steps.CaptureAndCompare.MaximumStabilizationCaptures` | Max retries waiting for a stable frame |
| `Steps.WaitUntil.DefaultTimeout` | Max milliseconds to wait for a condition |

## Writing visual test cases

### Test file structure

Test files use the `UiTestCase` type from `Victron.UiTest`:

```qml
import QtQuick
import Victron.VenusOS
import Victron.UiTest

UiTestCase {
    id: root

    window: Global.main

    function test_myPage() {
        // Navigate to the page
        addStep(UiTestStep.Invoke, { callable: ()=> {
            return mouseClick(findClickableChild(findItem(Global.mainView, { text: "Overview" })))
        } })
        // Wait for animation to complete
        addStep(UiTestStep.WaitUntil, { callable: ()=> { return !Global.mainView.animating } })
        // Capture and compare
        addStep(UiTestStep.CaptureAndCompare, { imageName: "my_page_overview" })
        runSteps()
    }
}
```

### Step types

| Step Type | Purpose | Parameters |
|-----------|---------|------------|
| `UiTestStep.Invoke` | Execute a function (e.g. click a button) | `{ callable: () => { ... } }` |
| `UiTestStep.WaitUntil` | Wait for a condition to become true | `{ callable: () => bool }` |
| `UiTestStep.Wait` | Wait a fixed duration | `{ duration: milliseconds }` |
| `UiTestStep.CaptureAndCompare` | Capture a screenshot and compare to baseline | `{ imageName: "name" }` |
| `UiTestStep.Abort` | Abort the current test | — |

### Key API methods

Provided by `UiTestCase`:

| Method | Purpose |
|--------|---------|
| `addStep(type, params)` | Queue a test step |
| `runSteps(callback?)` | Execute all queued steps asynchronously |
| `goToNextTestFunction()` | Proceed to next test function (use when no steps are queued) |
| `findItem(root, properties, typeName?)` | Find a visual item by property values |
| `findObject(root, properties, typeName?)` | Find any QObject by property values |
| `objectForName(root, id)` | Find any QObject by its QML `id` |
| `findClickableChild(item)` | Find the clickable area within an item |
| `mouseClick(item)` | Simulate a mouse click |

### Recursive page capture

`RecursivePageCapture` automatically navigates through all list items on a page, clicking each `ListNavigation` item, capturing the resulting page, and recursing into sub-pages:

```qml
UiTestCase {
    id: root
    window: Global.main

    function test_allSettings() {
        // Navigate to Settings
        addStep(UiTestStep.Invoke, { callable: ()=> {
            return mouseClick(findClickableChild(findItem(Global.mainView, { text: "Settings" })))
        } })
        addStep(UiTestStep.WaitUntil, { callable: ()=> { return !Global.mainView.animating } })
        // Recursively capture all sub-pages
        runSteps(recursivePageCapture.start)
    }

    RecursivePageCapture {
        id: recursivePageCapture
        testCase: root
        // Exclude pages that would make the test too slow or produce unstable output
        excludedPageUrls: ["/pages/settings/debug/PageDebugVeQItems.qml"]
    }
}
```

This is the most efficient way to get full test coverage of settings pages and drill-down hierarchies.

### Test lifecycle

```
initTestCase()          — runs once before all tests
    init()              — runs before each test_* function
        test_foo()      — test function (adds steps, calls runSteps())
    cleanup()           — runs after each test_* function
    init()
        test_bar()
    cleanup()
cleanupTestCase()       — runs once after all tests
```

**Important**: `runSteps()` is asynchronous. Code after `runSteps()` executes immediately, before any steps run. Use callbacks if you need to execute code after steps complete.

## Test directory structure

```
tests/ui/
├── README.md                       — detailed API documentation
├── RecursivePageCapture.qml        — reusable recursive navigation component
└── smoke/
    ├── key-navigation/             — key navigation highlight
    │   ├── key-navigation.json     — test configuration
    │   └── tst_focus_highlight.qml — key navigation highlight on a nav bar button and a list item
    └── mock-maximal/               — smoke test using "maximal" mock config
        ├── mock-maximal.json       — test configuration
        ├── tst_brief.qml           — Brief page tests
        ├── tst_overview.qml        — Overview page and drilldowns
        ├── tst_settings.qml        — All settings pages (recursive)
        ├── tst_cards.qml           — Control cards and switch pane
        ├── tst_levels.qml          — Levels/tanks page
        ├── tst_notifications.qml   — Notifications page
        └── tst_boat.qml            — Boat page
```

## Important notes

- **Animations must be disabled** (`UIAnimations: 0`) for deterministic captures
- **Mock timers must be off** (the default; do not set `MockTimersActive`) to prevent animated data values from changing between captures
- **Stabilization**: pages with asynchronous content (Repeaters, Loaders) may take multiple frames to stabilize. The system retries captures until the image is stable (consecutive captures are identical)
- **RecursivePageCapture limitations**: it does not click buttons or radio buttons (only `ListNavigation` items), because buttons may have write side-effects that alter the UI state
- **Debug logging**: set `"Logging": "debug"` in the test JSON to see detailed output when `findItem()` calls fail
- **Plugins**: a test that sets `GuiPluginLoader.pluginsJson`, such as `tests/ui/plugins` and `tests/ui/start-page`, names its plugins with the app ID `guiv2tests`. gui-v2 loads a plugin with that app ID in any build when it runs a UI test

## C++ infrastructure

The test system is implemented in `src/`:

| File | Purpose |
|------|---------|
| `uitest.h` | `UiTest` singleton — loads config, manages test execution lifecycle |
| `uitestcase.h` | `UiTestCase` — the QML type for writing test cases |
| `uiteststep.h` | `UiTestStep` — defines step types and their execution |

The test system is integrated into the normal application binary — no separate test executable is needed. When `--ui-test` is specified, the application loads normally, waits for `Global.allPagesLoaded`, then begins executing test cases sequentially.
