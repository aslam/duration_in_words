# frozen_string_literal: true

module DurationInWords
  module Methods
    extend self

    VALID_FORMATS = %i[compact full].freeze

    def duration_in_words(duration, options = {})
      locale, scope = parse_options(options)

      duration_parts(duration, options).map { |part| part[:label] }.to_sentence(sentence_options(scope, locale))
    end

    # The parts duration_in_words would show, largest first, e.g. [{ unit: :hours, value: 2, label: "2h" }].
    def duration_parts(duration, options = {})
      duration = ActiveSupport::Duration.parse(duration) if duration.is_a?(String)
      raise_type_error(duration) unless duration.is_a?(ActiveSupport::Duration)

      locale, scope = parse_options(options)
      parts = duration.parts.empty? ? [[:seconds, duration.value]] : select_parts(duration, options)

      parts.map do |unit, value|
        { unit: unit, value: value, label: I18n.t(unit, count: value, scope: scope, locale: locale) }
      end
    end

    private

    def parse_options(options)
      format = normalize_format(options.fetch(:format, :compact))
      locale = options.fetch(:locale, I18n.locale)

      scope = format == :full ? I18N_SCOPE_FULL : DEFAULT_I18N_SCOPE

      [locale, scope]
    end

    def normalize_format(format)
      symbol = format.respond_to?(:to_sym) ? format.to_sym : format

      return symbol if VALID_FORMATS.include?(symbol)

      raise ArgumentError,
            "invalid :format, #{format.inspect} given. Valid formats: #{VALID_FORMATS.map(&:inspect).join(', ')}"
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
