# frozen_string_literal: true

require "securerandom"
require "ruby_event_store"

class Fact < RubyEventStore::Event
  InvalidSchemaError = Class.new(ArgumentError)

  SCHEMA = {}.freeze

  def self.strict(data: nil, metadata: nil, message_id: SecureRandom.uuid, **attributes)
    raw_data = data.nil? ? attributes : data
    normalized_data = normalize_and_validate!(raw_data)
    new(data: normalized_data, metadata: metadata, event_id: message_id)
  end

  def self.normalize_and_validate!(raw_data)
    raise InvalidSchemaError, "data must be a Hash" unless raw_data.is_a?(Hash)

    schema = self::SCHEMA
    stringified = raw_data.transform_keys(&:to_s)

    missing_keys = schema.keys - stringified.keys
    extra_keys = stringified.keys - schema.keys

    if missing_keys.any?
      raise InvalidSchemaError, "missing required keys for #{name}: #{missing_keys.join(', ')}"
    end

    if extra_keys.any?
      raise InvalidSchemaError, "unexpected keys for #{name}: #{extra_keys.join(', ')}"
    end

    stringified.each do |key, value|
      expected_types = Array(schema.fetch(key))
      next if expected_types.any? { |klass| value.is_a?(klass) }

      expected_names = expected_types.map(&:name).join(" or ")
      raise InvalidSchemaError,
            "invalid type for #{name}##{key}: expected #{expected_names}, got #{value.class}"
    end

    stringified
  end
  private_class_method :normalize_and_validate!

  def stream_names
    []
  end
end
