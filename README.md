# Duration In Words

[![Gem Version](https://badge.fury.io/rb/duration_in_words.svg)](https://rubygems.org/gems/duration_in_words)
[![Ruby](https://github.com/aslam/duration_in_words/actions/workflows/main.yml/badge.svg)](https://github.com/aslam/duration_in_words/actions/workflows/main.yml)

Turn an [`ActiveSupport::Duration`](https://api.rubyonrails.org/classes/ActiveSupport/Duration.html) into readable text, with locale support.

```ruby
duration_in_words(1.day + 2.hours + 30.minutes)                # => "1d 2h and 30m"
duration_in_words(1.day + 2.hours + 30.minutes, format: :full) # => "1 day, 2 hours, and 30 minutes"
```

## Contents

- [Why?](#why)
- [Installation](#installation)
- [Usage](#usage)
- [Options](#options)
  - [`:format`](#format)
  - [`:units`](#units)
  - [`:min_unit`](#min_unit)
  - [`:locale`](#locale)
- [Locales](#locales)
- [Development](#development)

## Why?

Rails has no built-in way to format a duration for people to read. `Duration#inspect` gives you `"1 day, 2 hours, and 30 minutes"` with no way to change it, and it lost locale support around Rails 5.1. Most apps end up writing a view helper that sorts `duration.parts` and joins them by hand.

This gem is that helper, with formats defined in locale files and a choice of `:compact` or `:full` output.

For how it compares with `#inspect`, `distance_of_time_in_words` and `#iso8601`, see [Format ActiveSupport::Duration as Readable Text in Rails](https://syedaslam.com/posts/formatting-activesupport-duration-objects-in-rails/).

## Installation

Add it to your `Gemfile`:

```ruby
gem "duration_in_words"
```

Then run `bundle install`.

Requires Ruby 2.6+ and ActiveSupport 6.0+.

## Usage

In Rails, include the helper where you need it, for example in `ApplicationHelper` to use it in every view:

```ruby
module ApplicationHelper
  include ActionView::Helpers::DurationHelper
end
```

```ruby
duration_in_words(2.hours)                        # => "2h"
duration_in_words(1.day + 2.hours + 30.minutes)   # => "1d 2h and 30m"
duration_in_words(2.5.minutes)                    # => "2.5m"
duration_in_words(3.weeks)                        # => "3wks."
```

Outside Rails, call the module directly:

```ruby
DurationInWords::Methods.duration_in_words(2.hours) # => "2h"
```

### ISO 8601 strings

Strings are parsed with `ActiveSupport::Duration.parse`:

```ruby
duration_in_words("P1DT2H30M") # => "1d 2h and 30m"
```

### Core extension

To call it on the duration itself, opt in:

```ruby
require "duration_in_words/core_ext"

(1.day + 2.hours).in_words(format: :full) # => "1 day and 2 hours"
```

### Structured output

To render the parts yourself, `duration_parts` takes the same arguments and options and returns them largest first:

```ruby
duration_parts(1.day + 2.hours, format: :full)
# => [{ unit: :days, value: 1, label: "1 day" }, { unit: :hours, value: 2, label: "2 hours" }]
```

## Options

| Option      | Default          | What it does                                   |
| ----------- | ---------------- | ---------------------------------------------- |
| `:format`   | `:compact`       | `:compact` (`"2h"`), `:full` (`"2 hours"`), or one your locale defines |
| `:units`    | all              | Show only the N largest units                  |
| `:min_unit` | none             | Hide units smaller than this one               |
| `:locale`   | `I18n.locale`    | Which locale's translations to use             |

An invalid value for any option raises `ArgumentError`.

### `:format`

```ruby
duration = 1.day + 2.hours + 30.minutes

duration_in_words(duration)                 # => "1d 2h and 30m"
duration_in_words(duration, format: :full)  # => "1 day, 2 hours, and 30 minutes"
duration_in_words(duration, format: "full") # strings work too
```

Any other key under `duration.in_words.format` in your locale files is a format too. See [Locales](#locales).

### `:units`

Show only the N largest units:

```ruby
duration_in_words(1.day + 2.hours + 30.minutes, units: 2) # => "1d and 2h"
duration_in_words(2.hours + 59.minutes, units: 1)         # => "2h"
```

> [!NOTE]
> Dropped units are cut off, not rounded: 2h 59m with `units: 1` is `"2h"`, not `"3h"`.

### `:min_unit`

Pass a unit to hide anything smaller:

```ruby
duration_in_words(45.minutes + 30.seconds, min_unit: :minutes) # => "45m"
```

Or pass thresholds to hide small units only once a duration gets long. Each key is a length, each value the smallest unit to show at or above it. The largest threshold reached wins:

```ruby
thresholds = { 1.hour => :minutes, 1.day => :hours }

duration_in_words(45.minutes + 30.seconds, min_unit: thresholds)            # => "45m and 30s"
duration_in_words(2.hours + 15.minutes + 30.seconds, min_unit: thresholds)  # => "2h and 15m"
duration_in_words(1.day + 2.hours + 30.minutes, min_unit: thresholds)       # => "1d and 2h"
```

If every unit is hidden, the result is zero of the smallest unit allowed (`"0h"`). With `:units` as well, `:min_unit` applies first. Like `:units`, it never rounds.

### `:locale`

Defaults to the current `I18n.locale`:

```ruby
duration = 1.day + 2.hours + 30.minutes

duration_in_words(duration, locale: :de)               # => "1T 2Std. und 30Min"
duration_in_words(duration, locale: :de, format: :full) # => "1 Tag 2 Stunden und 30 Minuten"
```

## Locales

English (`en`), German (`de`), French (`fr`), Spanish (`es`) and Portuguese (`pt`) are bundled. Regional locales such as `pt-BR` use them through [I18n fallbacks](https://guides.rubyonrails.org/i18n.html#configure-the-i18n-module), if your app has those enabled. See [`en.yml`](lib/duration_in_words/locales/en.yml) for the full set of keys.

To add a locale or change a bundled one, define the same keys in your app's `config/locales`. Your translations take precedence over the gem's. Each format has a key per unit (`years`, `months`, `weeks`, `days`, `hours`, `minutes`, `seconds`) and a `support` key with the connectors passed to `Array#to_sentence`:

```yaml
en:
  duration:
    in_words:
      format:
        compact:
          hours:
            one: '%{count}hr'
            other: '%{count}hrs'
          # ...other units
          support:
            words_connector: ', '
            two_words_connector: ' & '
            last_word_connector: ' & '
```

To add a format, give it a new name next to `compact` and `full`, with the same keys. For example, `narrow` in place of `compact` above lets you call `duration_in_words(duration, format: :narrow)`. A format is available only in the locales that define it.

### Zero durations

A zero duration shows as `"0s"` or `"0 seconds"`. To show something else, add a `zero` key to the format:

```yaml
en:
  duration:
    in_words:
      format:
        full:
          zero: instantly
```

```ruby
duration_in_words(0.seconds, format: :full) # => "instantly"
```

It applies only when the duration itself is zero, not when `:min_unit` hides every unit. `duration_parts` ignores it and still returns zero seconds.

### Plurals

Plural keys follow your I18n pluralization rules, so locales with extra forms (`few`, `many`) work.

## Development

```sh
bin/setup                # install dependencies
bundle exec rake spec    # run the tests
bundle exec rubocop      # lint
bin/console              # interactive prompt
```

To release, bump the version in `lib/duration_in_words/version.rb` and run `bundle exec rake release`. It tags the version, pushes the commits and tag, and publishes the gem to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome at [github.com/aslam/duration_in_words](https://github.com/aslam/duration_in_words).

## License

Available as open source under the [MIT License](https://opensource.org/licenses/MIT).
