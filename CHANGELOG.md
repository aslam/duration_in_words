## [Unreleased]

### Added

- Optional `zero` key per format in locale files, shown for zero durations
  (e.g. `"instantly"` instead of `"0 seconds"`). Without it, output is unchanged.
- French (`fr`), Spanish (`es`) and Portuguese (`pt`) locales. They also appear
  in `I18n.available_locales` if your app doesn't set that list itself.

## [0.7.0] - 2026-12-28

### Added

- Custom named formats: any key under `duration.in_words.format` in a
  locale file can be passed as `format:` (e.g. `format: :narrow`).
  `:compact` and `:full` stay valid in every locale.

### Removed

- `DurationInWords::Methods::VALID_FORMATS`, `DurationInWords::I18N_SCOPE_FULL`
  and `DurationInWords::DEFAULT_I18N_SCOPE`. Formats now come from the locale
  files; the scope is `DurationInWords::FORMATS_SCOPE`.

## [0.6.0] - 2026-12-18

### Added

- `units:` option to show only the N largest units
  (`duration_in_words(1.day + 2.hours + 30.minutes, units: 2) # => "1d and 2h"`).
  Smaller units are dropped, not rounded.
- `min_unit:` option to hide small units past a threshold
  (`min_unit: { 1.hour => :minutes, 1.day => :hours }`), or at every length
  (`min_unit: :minutes`).
- `duration_parts` returns the parts as an array of hashes
  (`[{ unit: :hours, value: 2, label: "2h" }]`) for custom rendering. Takes
  the same options as `duration_in_words`.

## [0.5.0] - 2026-10-30

### Added

- `duration_in_words` accepts an ISO 8601 duration string (e.g. `"PT1H30M"`),
  parsed via `ActiveSupport::Duration.parse`.
- Opt-in core extension: `require "duration_in_words/core_ext"` adds
  `ActiveSupport::Duration#in_words`.

## [0.4.0] - 2026-07-14

### Fixed

- Stop calling `I18n.reload!` when setting up locale files. It was discarding
  any translations the host app had already stored in memory (e.g. via
  `I18n.backend.store_translations`), not just ones loaded from files.
- Removed trailing whitespace from the `de` locale file.

### Changed

- `duration_in_words` now raises `ArgumentError` for an unrecognized `:format`
  value instead of silently falling back to `:compact`.
- CI now runs the test suite against a matrix of supported Ruby versions
  (2.6, 3.1, 3.4) instead of a single pinned version, and runs RuboCop and
  `bundler-audit` as separate jobs.
- Expanded the RBS signatures beyond `VERSION` to cover
  `DurationInWords::Methods` and the `ActionView` helper.

## [0.3.1] - 2026-03-28

### Fixed

- Respect the current `I18n.locale` by default when formatting durations.
- Delegate pluralization to I18n so locales with plural forms beyond `one` and `other` are handled correctly.

### Changed

- Modernized the RuboCop configuration for the current toolchain and added RubyGems MFA metadata.

## [0.3.0] - 2025-08-20

### Added

- Support for `weeks` as a duration unit by adding the necessary translations to the `en` and `de` locale files.

## [0.2.0] - 2023-02-04

### Added

- Support for `:full` format for more descriptive output (e.g., "1 day, 2 hours, and 30 minutes").
- Internationalization (i18n) support using the `:locale` option.
- Handling of fractional duration values (e.g., `2.5.minutes`).

## [0.1.0] - 2023-02-04

- Initial release
