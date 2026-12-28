# frozen_string_literal: true

module DurationInWords
  module Methods
    extend self

    def duration_in_words(duration, options = {})
      duration = coerce_duration(duration)
      locale, scope = parse_options(options)

      zero_string(duration, scope, locale) ||
        duration_parts(duration, options).map { |part| part[:label] }.to_sentence(sentence_options(scope, locale))
    end

    # The parts duration_in_words would show, largest first, e.g. [{ unit: :hours, value: 2, label: "2h" }].
    # Ignores the locale's zero string, which has no unit.
    def duration_parts(duration, options = {})
      duration = coerce_duration(duration)
      locale, scope = parse_options(options)
      parts = duration.parts.empty? ? [[:seconds, duration.value]] : select_parts(duration, options)

      parts.map do |unit, value|
        { unit: unit, value: value, label: I18n.t(unit, count: value, scope: scope, locale: locale) }
      end
    end

    private

    def coerce_duration(duration)
      duration = ActiveSupport::Duration.parse(duration) if duration.is_a?(String)
      raise_type_error(duration) unless duration.is_a?(ActiveSupport::Duration)

      duration
    end

    # The format's optional :zero translation, for durations of no length.
    def zero_string(duration, scope, locale)
      I18n.t(:zero, scope: scope, locale: locale, default: "").presence if duration.value.zero?
    end

    def parse_options(options)
      locale = options.fetch(:locale, I18n.locale)
      format = normalize_format(options.fetch(:format, :compact), locale)

      [locale, :"#{FORMATS_SCOPE}.#{format}"]
    end

    # :compact, :full, and any format the locale defines under duration.in_words.format.
    def normalize_format(format, locale)
      symbol = format.respond_to?(:to_sym) ? format.to_sym : format
      formats = %i[compact full] | I18n.t(FORMATS_SCOPE, locale: locale, default: {}).keys

      return symbol if formats.include?(symbol)

      raise ArgumentError,
            "invalid :format, #{format.inspect} given. Valid formats for #{locale.inspect}: " \
            "#{formats.map(&:inspect).join(', ')}"
    end

    # Orders parts largest unit first and applies the part-selection options.
    def select_parts(duration, options)
      parts = duration.parts.sort_by { |unit, _| unit_rank(unit) }
      min_unit = min_unit_for(duration, options[:min_unit])

      if min_unit
        parts = parts.take_while { |unit, _| unit_rank(unit) <= unit_rank(min_unit) }
        parts = [[min_unit, 0]] if parts.empty?
      end

      limit_units(parts, options[:units])
    end

    # The smallest unit to show: a Symbol applies always, a Hash per the largest threshold reached.
    def min_unit_for(duration, thresholds)
      return if thresholds.nil?
      return thresholds if thresholds.is_a?(Symbol) && unit_rank(thresholds)

      validate_thresholds(thresholds)
      thresholds.select { |at, _| duration >= at }.max_by(&:first)&.last
    end

    def validate_thresholds(thresholds)
      return if thresholds.is_a?(Hash) && thresholds.all? { |at, unit| at.is_a?(Numeric) && unit_rank(unit) }

      raise ArgumentError,
            "invalid :min_unit, #{thresholds.inspect} given. Expected a unit or a Hash of duration => unit, " \
            "e.g. :minutes or { 1.hour => :minutes }"
    end

    def limit_units(parts, units)
      return parts if units.nil?
      return parts.first(units) if units.is_a?(Integer) && units.positive?

      raise ArgumentError, "invalid :units, #{units.inspect} given. Expected a positive Integer"
    end

    def unit_rank(unit)
      ActiveSupport::Duration::PARTS.index(unit)
    end

    def sentence_options(scope, locale)
      I18n.t(:support, scope: scope, locale: locale, default: { locale: locale })
    end

    def raise_type_error(type)
      raise TypeError, "no implicit conversion of #{type.class} into ActiveSupport::Duration"
    end
  end
end
