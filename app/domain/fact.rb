# app/domain/fact.rb
require "securerandom"
require "ruby_event_store"

class Fact < RubyEventStore::Event
  InvalidSchemaError = Class.new(ArgumentError)

  SCHEMA = {}.freeze

  def initialize(data: {}, metadata: nil, event_id: SecureRandom.uuid)
    normalized_data = normalize_and_validate!(data)
    super(data: normalized_data, metadata: metadata, event_id: event_id)
  end

  private

  def normalize_and_validate!(raw_data)
    raise InvalidSchemaError, "data must be a Hash" unless raw_data.is_a?(Hash)

    schema = self.class::SCHEMA
    stringified = raw_data.transform_keys(&:to_s)

    missing_keys = schema.keys - stringified.keys
    extra_keys = stringified.keys - schema.keys

    if missing_keys.any?
      raise InvalidSchemaError, "missing required keys for #{self.class}: #{missing_keys.join(', ')}"
    end

    if extra_keys.any?
      raise InvalidSchemaError, "unexpected keys for #{self.class}: #{extra_keys.join(', ')}"
    end

    stringified.each do |key, value|
      expected_types = Array(schema.fetch(key))
      next if expected_types.any? { |klass| value.is_a?(klass) }

      actual_class = value.class
      expected_names = expected_types.map(&:name).join(" or ")
      raise InvalidSchemaError,
            "invalid type for #{self.class}##{key}: expected #{expected_names}, got #{actual_class}"
    end

    stringified
  end
end