# DurationInWords ![Ruby](https://github.com/aslam/duration_in_words/actions/workflows/main.yml/badge.svg)

`duration_in_words` provides a view helper to convert [ActiveSupport::Duration](https://api.rubyonrails.org/classes/ActiveSupport/Duration.html) objects into concise string like `1h 20m and 30s`, with locale support.

## Why?

Currently, there is no direct way to format `ActiveSupport::Duration` objects in `Rails`. You'd have to resort to using the `#inspect`, which provides limited configuration options. Also, the locale support in the `#inspect` was removed around `Rails 5.1`.

You could do something like the following to format an `ActiveSupport::Duration` object by hand in a view helper:

```ruby
def duration_as_sentence(duration)
  parts = duration.parts
  units = [:days, :hours, :minutes]
  map   = {
    :days     => { :one => :d },
    :hours    => { :one => :h, :other => :hrs },
    :minutes  => { :one => :m, :other => :mins }
  }

  parts.
    sort_by { |unit, _| units.index(unit) }.
    map     { |unit, val| "#{val} #{val == 1 ? map[unit][:one].to_s : map[unit][:other].to_s}" }.
    to_sentence
end
```

This gem does something similar along with providing a flexible way of defining formats in locale files and giving you an option to switch between `:compact`, and `:full` formats.

For how it compares with Rails' built-in options (`#inspect`, `distance_of_time_in_words`, `#iso8601`), see [Format ActiveSupport::Duration as Readable Text in Rails](https://syedaslam.com/posts/formatting-activesupport-duration-objects-in-rails/).

## Installation

Add to your `Gemfile`:

```ruby
gem "duration_in_words"
```

Install the gem by running `bundle install`.

## Usage

```ruby
include ActionView::Helpers::DurationHelper

>> duration = 2.hours
>> duration_in_words(duration)
=> "2h"
>> duration = 1.day + 2.hours + 30.minutes
>> duration_in_words(duration)
=> "1d 2h and 30m"
>> duration = 2.5.minutes
>> duration_in_words(duration)
=> "2.5m"
>> duration = 3.weeks
>> duration_in_words(duration)
=> "3wks."
>> duration_in_words(duration)
=> "2.5m"
```

An ISO 8601 duration string is parsed with `ActiveSupport::Duration.parse`:

```ruby
>> duration_in_words("P1DT2H30M")
=> "1d 2h and 30m"
```

### Core extension

Opt in to calling it directly on a duration:

```ruby
require "duration_in_words/core_ext"

>> (1.day + 2.hours).in_words(format: :full)
=> "1 day and 2 hours"
```

### Using <tt>:format</tt> option:

There are two formats available, `:compact`, and `:full`. `:compact` being the default.

```ruby
>> duration = 1.day + 2.hours + 30.minutes
>> duration_in_words(duration, format: :full)
=> "1 day, 2 hours, and 30 minutes"
```

Passing anything other than `:compact` or `:full` (as a symbol or string) raises `ArgumentError`.

### Using <tt>:units</tt> option:

Show only the N largest units. Smaller units are dropped, not rounded.

```ruby
>> duration = 1.day + 2.hours + 30.minutes
>> duration_in_words(duration, units: 2)
=> "1d and 2h"
```

Passing anything other than a positive integer raises `ArgumentError`.

### Using <tt>:min_unit</tt> option:

Hide small units once a duration gets long. Each key is a threshold, each value the smallest unit to show at or above it; the largest threshold reached wins.

```ruby
>> thresholds = { 1.hour => :minutes, 1.day => :hours }
>> duration_in_words(45.minutes + 30.seconds, min_unit: thresholds)
=> "45m and 30s"
>> duration_in_words(2.hours + 15.minutes + 30.seconds, min_unit: thresholds)
=> "2h and 15m"
>> duration_in_words(1.day + 2.hours + 30.minutes, min_unit: thresholds)
=> "1d and 2h"
```

To hide a unit at every length, pass the unit itself:

```ruby
>> duration_in_words(45.minutes + 30.seconds, min_unit: :minutes)
=> "45m"
```

Dropped units are not rounded. Combined with `:units`, the threshold applies first.

### Using <tt>:locale</tt> option:

If you do not pass `:locale`, the helper uses the current `I18n.locale`.

Given this locale dictionary:

```yaml
de:
  duration:
    in_words:
      format:
        compact:
          years:
            one: '%{count}J'
            other: '%{count}J'
          months:
            one: '%{count}M'
            other: '%{count}M'
          weeks:
            one: '%{count}W'
            other: '%{count}W'
          days:
            one: '%{count}T'
            other: '%{count}T'
          hours:
            one: '%{count}Std.'
            other: '%{count}Std.'
          minutes:
            one: '%{count}Min'
            other: '%{count}Min'
          seconds:
            one: '%{count}s'
            other: '%{count}s'
          support:
            words_connector: ' '
            two_words_connector: ' und '
            last_word_connector: ' und '
        full:
          years:
            one: '%{count} Jahr'
            other: '%{count} Jahre'
          months:
            one: '%{count} Monat'
            other: '%{count} Monate'
          weeks:
            one: '%{count} Woche'
            other: '%{count} Wochen'
          days:
            one: '%{count} Tag'
            other: '%{count} Tage'
          hours:
            one: '%{count} Stunde'
            other: '%{count} Stunden'
          minutes:
            one: '%{count} Minute'
            other: '%{count} Minuten'
          seconds:
            one: '%{count} Sekunde'
            other: '%{count} Sekunden'
          support:
            words_connector: ', '
            two_words_connector: ' und '
            last_word_connector: ', und '
```

```ruby
>> duration = 1.day + 2.hours + 30.minutes
>> duration_in_words(duration, locale: :de)
=> "1T 2Std. und 30Min"
>> duration = 3.weeks
>> duration_in_words(duration, locale: :de)
=> "3W"
>> duration_in_words(duration, format: :full, locale: :de)
>> "1 Tag 2 Stunden und 30 Minuten"
```

## Development

After checking out the repo, run `bin/setup` to install dependencies. Then, run `rake spec` to run the tests. You can also run `bin/console` for an interactive prompt that will allow you to experiment.

To install this gem onto your local machine, run `bundle exec rake install`. To release a new version, update the version number in `version.rb`, and then run `bundle exec rake release`, which will create a git tag for the version, push git commits and the created tag, and push the `.gem` file to [rubygems.org](https://rubygems.org).

## Contributing

Bug reports and pull requests are welcome on GitHub at https://github.com/aslam/duration_in_words.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
