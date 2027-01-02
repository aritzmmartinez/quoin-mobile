# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Sales made in 2027 use that year's updating coefficients in Bizkaia, Gipuzkoa and Álava: what you bought before 2027 costs more for tax, so its gain falls and a loss grows. They used to be computed with the cost not updated, with a notice.

### Changed

- The articles and norms cited in the tax view are written in the app's language: in English they used to appear in Spanish. Dates are written with the month in letters, and the territory is named only where the screen does not already say it.
- «How it is calculated» cites every article behind the value of a crypto swap, with its norm.

### Fixed

- The decree with Álava's updating coefficients for 2023 sales is cited with the number and date of its bulletin.

## [0.3.1] - 2027-01-01

### Changed

- «Copy details» on the start-up error page also says what kind of processor the app runs as, whether it came from Google Play and why a system library did not load. It still never includes the error's text or any path.

### Fixed

- Try again on the start-up error page really tries again. It used to ask straight away to close and reopen the app.
- When your data cannot be opened, the app says so at start-up instead of opening as if nothing were wrong. Your data file is never changed.
- If the app is closed while it sets up or updates its data, it starts that again the next time. It used to be left halfway for good.
- In Settings, a PC that answers again shows that it is syncing, instead of still saying that it isn't on this network.
- A switch that is off is easy to see in both themes, and looks different from one that cannot be used.

## [0.3.0] - 2026-12-28

### Added

- Tap a category in Home's allocation, on its row or on the bar, to open the portfolio filtered by it.

### Changed

- The bottom bar has a simpler blur, and its labels are easier to read in the light theme.
- The portfolio's category filter is cleared when you leave the tab.

### Fixed

- Scrolling and changing tabs are much smoother on mid-range phones, and the app opens about two seconds sooner on them.
- Changing between the light and dark themes no longer stutters.
- The sample portfolio's names follow the app's language, also if you had already loaded it.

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

[Unreleased]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.3.1...HEAD
[0.3.1]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.3.0...v0.3.1
[0.3.0]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/aritzmmartinez/quoin-mobile/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/aritzmmartinez/quoin-mobile/releases/tag/v0.1.0
