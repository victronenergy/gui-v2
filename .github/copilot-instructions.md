# Copilot instructions for gui-v2

Venus OS GUI v2 — Qt6/QML touch UI for Victron Energy GX devices and WebAssembly remote console.

## HIGHEST PRIORITY: the latest message is the only task

The latest user message replaces any unfinished earlier request. Do not resume, finish, or plan the earlier request unless that message explicitly says to continue it.

If the latest message is a question, a complaint, or asks for an explanation, analysis, or comparison, that message is the whole task. Answer it in the `task_complete` summary, then call `task_complete`. Do this before any other step.

A complaint is not feedback to act on by finishing the earlier request. Do not apologize and then continue the earlier request. Writing that you should answer, and then continuing the earlier request, is a violation. The next action is the answer.

Do not make tool calls for that answer, except a read of a file in this repository when the answer cannot be given without that read. A question about your own previous actions never needs a file read. Do not read a file to support a claim about an earlier request. Never fetch web pages, read other repositories, run commands, or create or vote on memories.

These rules override autopilot completion, the file-and-line citation rule, code-review completeness, and any instruction to finish unfinished work before `task_complete`. Unfinished earlier work is not a remaining step of this request.

When the user asks you to do something else, do only that thing, then call `task_complete`. Do not add other work or verification they did not ask for. Automatic keep-working prompts never override the latest message. If the user asks you to stop, or to only answer, stop or answer, and call `task_complete` straight away.

In autopilot, if you must ask the user something, ask in plain text and call `task_complete`. Do not use `ask_user`.

## HIGH PRIORITY: check that each step is sensible before doing it

Before performing **any** step, including a step in a plan, ask yourself: "Is this sensible? Is there a better way to do this?" Do not simply reuse the method from an earlier step: check that it fits the goal of this one.

If the step seems stupid, ask the user for confirmation before proceeding. Signs of a stupid step:
- it takes far too long;
- it does far more work than necessary;
- its result does not actually help, or does not make progress toward a logically sound endpoint.

Autopilot (keep working) mode does not change this: ask, call `task_complete`, and wait for the user's answer.

## Git

An AI agent pushes only a branch to the developer's own fork, and only when asked; never anywhere else. It never opens, merges or comments on pull requests; a human does.

## Code review

When asked to review code, you **must** immediately re-read the **entire** [Code Review](.github/code-review.md) document without skipping any sections, and **then** follow the process step-by-step to perform the review. Do not substitute your own ad-hoc review heuristics or skip sections you judge to be irrelevant — apply every section of the checklist systematically.

## Comments, documentation and commit messages

Before you write or change a code comment, documentation or a commit message, you **must** re-read the "Code Comments and Documentation" section of [CONTRIBUTIONS.md](CONTRIBUTIONS.md), and follow it.

## Topic guides

> **Keep documentation current.** When making changes that affect any of the topics below, update the relevant documentation file(s) as part of the same change.

- [Architecture](.github/architecture.md) — backend data layer, singletons, navigation hierarchy, component organization
- [Code Review](.github/code-review.md) — structured correctness, performance, and maintainability checklist for reviews
- [Key Navigation](.github/key-navigation.md) — keyboard/button navigation system (must be supported by all features)
- [Layout Modes](.github/layout-modes.md) — landscape and portrait mode implementation (must be supported by all features)
- [Design system](.github/design-system.md) — how custom branding changes the Theme colors, which colors to use, when a palette color is allowed, how to add a color key, how to color images (must work with custom branding)
- [Internationalisation](.github/i18n-l10n.md) — translations, dynamic language changes, POEditor workflow
- [Device Settings](.github/device-settings.md) — settings data binding, access levels, ListSetting component hierarchy
- [GUI Plugins](.github/gui-plugins.md) — plugin pages: Victron.GuiPlugins types, page and list item rules, data items, how plugin pages are hosted
- [Custom branding plugins](.github/branding-plugins.md) — custom branding plugins: Branding.qml rules, colors, logos, fonts, versioning, generated property reference
- [Unit Tests](.github/unit-tests.md) — test framework, creating tests, running tests, best practices
- [Visual Regression Tests](.github/visual-regression-tests.md) — image-capture testing, comparison tool, verifying UI changes
- [Benchmarking](.github/benchmarking.md) — animation performance measurement, QSG_RENDER_TIMING workflow

## Build & test

```bash
# Configure and build (out-of-source required)
cmake -B build -DCMAKE_BUILD_TYPE=Debug <source-path>
cmake --build build

# Run all unit tests
cd build && ctest -V

# Run a single unit test
cd build && ctest -R tst_units -V

# UI smoke tests (mock mode, in-process)
./bin/venus-gui-v2 --mock --ui-test smoke/mock-maximal
```

Desktop builds automatically enable unit tests. Use `-DRUN_UNIT_TESTS=ON` to run them as a post-build step.

### Running tests on Windows (important for Copilot / headless environments)

Qt routes `qDebug`/test output via `OutputDebugString` when it detects no interactive console on stderr. In headless or redirected environments (e.g. Copilot CLI subprocesses), test output will be silently lost. Set this environment variable before running tests:

```powershell
$env:QT_ASSUME_STDERR_HAS_CONSOLE = "1"
```

This tells Qt to write to stderr even without a detected console, making output capturable via normal redirection.

## Key conventions

- **QML imports**: Every QML file imports `Victron.VenusOS` (provides `Theme`, `Global`, `VenusOS` enums, `CommonWords`).
- **Theme values**: Use `Theme.color_*`, `Theme.geometry_*`, `Theme.font_*` — never hardcode colors or sizes. Use role colors (`color_brand`, `color_info`, `color_success`, `color_warning`, `color_critical`, ...) rather than palette colors (`color_blue`, `color_red`, ...), except in the cases listed in [Design system](.github/design-system.md).
- **Pages**: Extend `components/Page.qml`. Navigate with `Global.pageManager.pushPage()`/`popPage()`.
- **List items**: Build settings UIs with types from `components/listitems/core/` (e.g. `ListSwitch`, `ListNavigation`, `ListSpinBox`).
- **Data binding**: Use `VeQuickItem { uid: ... }` to bind to Venus OS data paths. Access aggregated data via `Global.system`, `Global.tanks`, etc.
- **Translations**: Use `qsTrId("id")` with `//% "Source text"` in binding expressions (not imperative code). Reuse strings from `CommonWords.qml`. Dynamic language changes must work — see [i18n/l10n](.github/i18n-l10n.md).
- **C++ style**: C++20, formatted per `victron.astyle` (1TBS, tabs, 120 char lines). Expose types to QML with `QML_ELEMENT`/`QML_SINGLETON`.
- **Enums**: All enums defined in C++ (`src/enums.h`) and accessed in QML as `VenusOS.EnumName_Value`.
- **Key navigation**: All interactive elements must be keyboard-navigable. Set `focusPolicy: Qt.TabFocus` and `KeyNavigationHighlight.active: activeFocus`. See [Key Navigation](.github/key-navigation.md).
- **Portrait + Landscape**: All features must work in both orientations. Use `Theme.screenSize === Theme.Portrait` for layout branching and `Theme.geometry_*` for dimensions. See [Layout Modes](.github/layout-modes.md).
