# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Tapping a category in Home's allocation, on its row or on its stretch of the bar, opens the portfolio filtered by it.

### Changed

- Leaving the portfolio tab clears its category filter, so it always opens on every position.
- The bottom bar blurs what scrolls under it instead of bending it like glass.
- In the light theme the bar covers more of what is under it and its labels are darker, so they read well over any row. The active tab's label is also heavier, in both themes.

### Fixed

- Scrolling and changing tabs are much smoother on mid-range phones, and the app opens about two seconds sooner on them.
- Changing between the light and dark themes no longer stutters: the app and the status bar change in a single step.
- The sample portfolio's names follow the app's language, also when it was already loaded and when the language changes.

## [0.2.1] - 2026-12-25

### Changed

- On Android 12L and earlier the bottom bar is drawn without the glass effect, to rule it out of a black screen reported after the splash on an Android 12 phone. The glass also gives way to the plain bar on any phone where it fails to load.

### Fixed

- A failure while starting shows an error page, in Spanish or English, with Try again and Copy details, instead of staying on the splash. Try again never opens the database twice; when it cannot be closed, the page asks to close and reopen the app.
- When the data takes a while to open, for example after an update, a notice says it is still loading.
- In notices with an action, such as the sample portfolio or positions with no price, the text takes the free width and the action sits at the right edge, as far from the border as the icon on the left. When it does not fit beside the text, it moves under it, still on the right.
- With TalkBack, the theme options in Settings (System, Light, Dark) are focused and chosen one by one, and the chosen one is announced as selected. They used to be read as a single element.

## [0.2.0] - 2026-12-21

### Added

- A sample portfolio to try the app without importing anything: load it from the empty Home or Portfolio, and delete it whenever you like. While it is there, Home says so, importing is paused and nothing syncs.

### Fixed

- The savings scale shows its exact rates: 25,5 % and 26,5 % instead of rounding them to whole numbers.
- The handle at the top of a detail sheet closes it when tapped.
- The English text is British throughout: Realised, licence.
- Icons that did not show now appear.

## [0.1.0] - 2026-12-10

### Added

- Import the CSV exports of Trade Republic and Kraken.
- Home, Portfolio, Movements and a page for each instrument.
- Realised gains, and the tax view for régimen común, Canarias, Bizkaia, Gipuzkoa, Álava and Navarra.
- Sync with Quoin on your PC over the local network, paired by scanning a QR code.
- Crypto prices from Kraken, once turned on.
- Hide amounts, and lock the app.

[Unreleased]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.2.1...HEAD
[0.2.1]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/aritzmmartinez/quoin-mobile/releases/tag/v0.1.0
