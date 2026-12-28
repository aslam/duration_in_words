# frozen_string_literal: true

require "spec_helper"

RSpec.describe DurationInWords do
  if defined?(ActionView)
    include ActionView::Helpers::DurationHelper
  else
    include DurationInWords::Methods
  end

  before do
    I18n.locale = :en
  end

  it "has a version number" do
    expect(DurationInWords::VERSION).not_to be_nil
  end

  it "raises an error when the argument is of not type ActiveSupport::Duration" do
    expect { duration_in_words(Time.now) }.to raise_error(TypeError)
  end

  it "accepts an ISO 8601 duration string" do
    expect(duration_in_words("P1DT2H30M", format: :full)).to eq("1 day, 2 hours, and 30 minutes")
  end

  it "raises an error for a malformed ISO 8601 string" do
    expect { duration_in_words("1 hour") }.to raise_error(ActiveSupport::Duration::ISO8601Parser::ParsingError)
  end

  it "adds Duration#in_words when the core extension is required" do
    require "duration_in_words/core_ext"

    expect(2.hours.in_words(format: :full)).to eq("2 hours")
  end

  it "uses the current I18n locale when one is not provided" do
    I18n.locale = :de

    expect(duration_in_words(1.hour)).to eq("1Std.")
  end

  it "does not wipe out translations the host app already stored in memory" do
    I18n.backend.store_translations(:en, host_app_greeting: "hi")

    described_class.setup_i18n!

    expect(I18n.t(:host_app_greeting, locale: :en)).to eq("hi")
  end

  it "raises an error when :format is not :compact or :full" do
    expect { duration_in_words(1.hour, format: :bogus) }.to raise_error(ArgumentError, /invalid :format/)
  end

  it "accepts :format given as a string" do
    expect(duration_in_words(1.hour, format: "full")).to eq("1 hour")
  end

  context "with a format the locale defines" do
    before do
      I18n.backend.store_translations(
        :en, duration: { in_words: { format: { narrow: { hours: { one: "%<count>sh", other: "%<count>shrs" },
                                                         minutes: { one: "%<count>s'", other: "%<count>s'" },
                                                         support: { two_words_connector: " " } } } } }
      )
    end

    it "uses it" do
      expect(duration_in_words(2.hours + 5.minutes, format: :narrow)).to eq("2hrs 5'")
    end

    it "is not available in other locales" do
      expect { duration_in_words(1.hour, format: :narrow, locale: :de) }
        .to raise_error(ArgumentError, /Valid formats for :de: :compact, :full/)
    end

    it "rejects a unit key passed as a format" do
      expect { duration_in_words(1.hour, format: :"narrow.hours") }.to raise_error(ArgumentError, /invalid :format/)
    end
  end

  context "with a zero duration" do
    it "shows zero seconds when the locale has no zero string" do
      expect([duration_in_words(0.seconds), duration_in_words(0.seconds, format: :full)]).to eq(["0s", "0 seconds"])
    end

    context "when the format defines a zero string" do
      before do
        I18n.backend.store_translations(:en, duration: { in_words: { format: { full: { zero: "instantly" } } } })
      end

      after { I18n.reload! }

      [0.seconds, 0.minutes, 1.hour - 60.minutes, "PT0S"].each do |zero|
        it "uses it for #{zero.inspect}" do
          expect(duration_in_words(zero, format: :full)).to eq("instantly")
        end
      end

      it "does not use it in other formats or locales" do
        expect([duration_in_words(0.seconds), duration_in_words(0.seconds, format: :full, locale: :de)])
          .to eq(["0s", "0 Sekunden"])
      end

      it "does not use it when :min_unit hides every part of a longer duration" do
        expect(duration_in_words(30.minutes, format: :full, min_unit: :hours)).to eq("0 hours")
      end

      it "leaves duration_parts alone" do
        expect(duration_parts(0.seconds, format: :full)).to eq([{ unit: :seconds, value: 0, label: "0 seconds" }])
      end
    end
  end

  context "with :units" do
    let(:duration) { 1.day + 2.hours + 30.minutes }

    it "keeps only the N largest units" do
      expect(duration_in_words(duration, units: 2, format: :full)).to eq("1 day and 2 hours")
    end

    it "drops smaller units without rounding" do
      expect(duration_in_words(2.hours + 59.minutes, units: 1)).to eq("2h")
    end

    it "shows every unit when N exceeds the number of parts" do
      expect(duration_in_words(duration, units: 5)).to eq("1d 2h and 30m")
    end

    [0, -1, 1.5, "2"].each do |bad|
      it "raises an error for units: #{bad.inspect}" do
        expect { duration_in_words(duration, units: bad) }.to raise_error(ArgumentError, /invalid :units/)
      end
    end
  end

  context "with :min_unit" do
    let(:thresholds) { { 1.hour => :minutes, 1.day => :hours } }

    it "leaves durations below every threshold untouched" do
      expect(duration_in_words(59.minutes + 30.seconds, min_unit: thresholds)).to eq("59m and 30s")
    end

    it "drops units smaller than the threshold's unit" do
      expect(duration_in_words(2.hours + 15.minutes + 30.seconds, min_unit: thresholds)).to eq("2h and 15m")
    end

    it "uses the largest threshold the duration reaches" do
      expect(duration_in_words(1.day + 2.hours + 30.minutes, min_unit: thresholds)).to eq("1d and 2h")
    end

    it "shows zero of the unit when every part is smaller than it" do
      expect(duration_in_words(30.minutes, min_unit: { 1.second => :hours })).to eq("0h")
    end

    it "applies :units after the threshold" do
      expect(duration_in_words(1.week + 1.day + 2.hours, min_unit: thresholds, units: 1)).to eq("1wk.")
    end

    it "accepts a unit to apply at every length" do
      expect(duration_in_words(45.minutes + 30.seconds, min_unit: :minutes)).to eq("45m")
    end

    [:minute, "minutes", { 1.hour => :minute }, { "1h" => :minutes }].each do |bad|
      it "raises an error for min_unit: #{bad.inspect}" do
        expect { duration_in_words(1.hour, min_unit: bad) }.to raise_error(ArgumentError, /invalid :min_unit/)
      end
    end
  end

  describe "#duration_parts" do
    it "returns each part's unit, value and label, largest first" do
      expect(duration_parts(2.hours + 1.day, format: :full)).to eq(
        [{ unit: :days, value: 1, label: "1 day" }, { unit: :hours, value: 2, label: "2 hours" }]
      )
    end

    it "applies :units and :min_unit" do
      expect(duration_parts(1.day + 2.hours + 30.minutes, units: 2, min_unit: :hours).map { |p| p[:unit] })
        .to eq(%i[days hours])
    end

    it "returns zero seconds for an empty duration" do
      expect(duration_parts(0.seconds)).to eq([{ unit: :seconds, value: 0, label: "0s" }])
    end
  end

  describe "#duration_in_words" do
    [
      [30.seconds, "30s", "30 seconds"],
      [0.5.minutes, "0.5m", "0.5 minutes"],
      [2.5.minutes, "2.5m", "2.5 minutes"],
      [1.hour, "1h", "1 hour"],
      [2.hours + 15.minutes, "2h and 15m", "2 hours and 15 minutes"],
      [1.day + 2.hours + 30.minutes, "1d 2h and 30m", "1 day, 2 hours, and 30 minutes"],
      [1.year + 3.days + 4.hours + 20.minutes + 30.seconds, "1yr. 3d 4h 20m and 30s",
       "1 year, 3 days, 4 hours, 20 minutes, and 30 seconds"],
      [1.week, "1wk.", "1 week"],
      [3.weeks, "3wks.", "3 weeks"]
    ].each do |duration, compact_result, full_result|
      context "with a duration of #{duration}" do
        it "formats as '#{compact_result}' in compact mode" do
          expect(duration_in_words(duration)).to eq(compact_result)
        end

        it "formats as '#{full_result}' in full mode" do
          expect(duration_in_words(duration, format: :full)).to eq(full_result)
        end
      end
    end
  end

  context "with locale" do
    [
      [30.seconds, "30s", "30 Sekunden"],
      [0.5.minutes, "0.5Min", "0.5 Minuten"],
      [2.5.minutes, "2.5Min", "2.5 Minuten"],
      [1.hour, "1Std.", "1 Stunde"],
      [2.hours + 15.minutes, "2Std. und 15Min", "2 Stunden und 15 Minuten"],
      [1.day + 2.hours + 30.minutes, "1T 2Std. und 30Min", "1 Tag 2 Stunden und 30 Minuten"],
      [1.year + 3.days + 4.hours + 20.minutes + 30.seconds, "1J 3T 4Std. 20Min und 30s",
       "1 Jahr 3 Tage 4 Stunden 20 Minuten und 30 Sekunden"],
      [1.week, "1W", "1 Woche"],
      [3.weeks, "3W", "3 Wochen"]
    ].each do |duration, compact_result, full_result|
      context "with a duration of #{duration}" do
        it "formats as '#{compact_result}' in compact mode" do
          expect(duration_in_words(duration, locale: :de)).to eq(compact_result)
        end

        it "formats as '#{full_result}' in full mode" do
          expect(duration_in_words(duration, locale: :de, format: :full)).to eq(full_result)
        end
      end
    end
  end

  describe "bundled locales" do
    duration = 1.year + 2.months + 1.week + 3.days + 1.hour + 20.minutes + 1.second

    {
      fr: ["1an 2mois 1sem. 3j 1h 20min et 1s",
           "1 an, 2 mois, 1 semaine, 3 jours, 1 heure, 20 minutes et 1 seconde", "0 seconde"],
      es: ["1año 2meses 1sem. 3d 1h 20min y 1s",
           "1 año, 2 meses, 1 semana, 3 días, 1 hora, 20 minutos y 1 segundo", "0 segundos"],
      pt: ["1ano 2meses 1sem. 3d 1h 20min e 1s",
           "1 ano, 2 meses, 1 semana, 3 dias, 1 hora, 20 minutos e 1 segundo", "0 segundos"]
    }.each do |locale, (compact, full, zero)|
      it "formats durations in #{locale}" do
        expect([duration_in_words(duration, locale: locale),
                duration_in_words(duration, locale: locale, format: :full),
                duration_in_words(0.seconds, locale: locale, format: :full)]).to eq([compact, full, zero])
      end
    end

    Dir[File.expand_path("../lib/duration_in_words/locales/*.yml", __dir__)].each do |file|
      it "translates every unit and connector in #{File.basename(file)}" do
        formats = YAML.load_file(file).values.first.dig("duration", "in_words", "format")
        units = ActiveSupport::Duration::PARTS.map(&:to_s)

        expect(formats.transform_values(&:keys)).to eq("compact" => [*units, "support"], "full" => [*units, "support"])
      end
    end
  end

  context "with a locale that uses additional plural forms" do
    before do
      require "i18n/backend/pluralization"

      I18n::Backend::Simple.include(I18n::Backend::Pluralization)
      I18n.backend.store_translations(
        :xx,
        i18n: {
          plural: {
            rule: lambda { |count|
              if count == 1
                :one
              elsif count == 2
                :few
              else
                :other
              end
            }
          }
        },
        duration: {
          in_words: {
            format: {
              compact: {
                hours: {
                  one: "%<count>s one",
                  few: "%<count>s few",
                  other: "%<count>s other"
                },
                support: {
                  words_connector: " ",
                  two_words_connector: " and ",
                  last_word_connector: " and "
                }
              }
            }
          }
        }
      )

      I18n.available_locales = %i[en de xx]
    end

    it "uses the :one plural form" do
      expect(duration_in_words(1.hour, locale: :xx)).to eq("1 one")
    end

    it "uses the custom :few plural form" do
      expect(duration_in_words(2.hours, locale: :xx)).to eq("2 few")
    end

    it "uses the :other plural form" do
      expect(duration_in_words(3.hours, locale: :xx)).to eq("3 other")
    end
  end
end
