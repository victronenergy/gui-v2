# gui-v2 documentation

## Writing plugins

These guides are for OEM and third-party developers. You do not need to know gui-v2's internals to follow them.

- [GUI plugins](gui-plugins.md): add settings pages, device sub-pages, navigation pages and cards to gui-v2, using the `Victron.GuiPlugins` types.
- [Custom branding plugins](branding-plugins.md): change gui-v2's colours, fonts and start-up logos.

The example plugins are listed in [examples/README.md](../examples/README.md).

## Changing gui-v2

These guides are for developers who change gui-v2 itself. Read [CONTRIBUTIONS.md](CONTRIBUTIONS.md) before you open a pull request.

When a change affects one of these topics, update the guide in the same change.

### Structure

- [Architecture](architecture.md): the backend data layer, singletons, the navigation hierarchy, and how the components are organised.
- [Device and system settings](device-settings.md): settings data binding, access levels, and the `ListSetting` component hierarchy.

### Rules for all UI

- [Key navigation](key-navigation.md): the keyboard and button navigation system. All UI features must support it.
- [Landscape and portrait mode](layout-modes.md): all UI features must support both.
- [Design system](design-system.md): where the `Theme` colours come from, how a custom branding plugin changes them, which colours to use, when a palette colour is allowed, how to add a colour key, and how to colour images. All UI must work with both colour schemes and with a custom branding plugin.
- [Internationalisation and localisation](i18n-l10n.md): translations, the POEditor workflow, and changing the language while the UI is running, which all visible text must support.

### Testing and review

- [Unit tests](unit-tests.md): the C++ and QML unit test framework, and how to create, run and write tests.
- [Visual regression tests](visual-regression-tests.md): image-capture testing, the comparison tool, and how to check UI changes.
- [Benchmarking](benchmarking.md): measuring the rendering and animation performance of the Overview page with `QSG_RENDER_TIMING`.
- [Code review](code-review.md): the checklist that reviewers use for correctness, performance and maintainability.
