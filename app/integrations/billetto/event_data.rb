# frozen_string_literal: true

require "active_model"
require "time"
require "uri"

module Billetto
  class EventData
    include ActiveModel::Model
    include ActiveModel::Validations

    CURRENCY_FORMAT = /\A[A-Z]{3}\z/

    attr_accessor :id, :title, :description, :state, :starts_at, :ends_at,
                  :url, :image_url, :currency, :venue, :organiser, :raw

    validates :id, presence: true
    validates :title, presence: true
    validates :starts_at, presence: true

    validate :validate_field_types
    validate :validate_timestamps
    validate :validate_ends_at_after_starts_at
    validate :validate_url_format
    validate :validate_image_url_format
    validate :validate_currency_format

    def self.from_api(payload)
      unless payload.is_a?(Hash)
        raise InvalidResponseError.new(
          "Expected Billetto event payload to be a JSON object, got #{payload.class}",
          response_body: payload
        )
      end

      attrs = payload.transform_keys(&:to_s)
      instance = new(
        id: extract_id(attrs["id"]),
        title: attrs["title"],
        description: attrs["description"],
        state: attrs["state"],
        starts_at: nil,
        ends_at: nil,
        url: attrs["url"],
        image_url: extract_image_url(attrs),
        currency: attrs["currency"],
        venue: attrs["venue"],
        organiser: attrs.key?("organiser") ? attrs["organiser"] : attrs["organizer"],
        raw: attrs
      )
      instance.assign_raw_timestamps(starts_at: attrs["starts_at"], ends_at: attrs["ends_at"], attrs: attrs)

      unless instance.valid?
        raise ValidationError.new(
          "Invalid Billetto event data: #{instance.errors.full_messages.join(', ')}",
          errors: instance.errors.full_messages,
          payload: payload
        )
      end

      instance
    end

    def self.extract_id(value)
      case value
      when String
        stripped = value.strip
        stripped.empty? ? nil : stripped
      when Integer
        value.to_s
      else
        value.nil? ? nil : InvalidValue.new(value)
      end
    end
    private_class_method :extract_id

    def self.extract_image_url(attrs)
      return attrs["image_link"] unless attrs["image_link"].nil?
      return attrs["image_url"] unless attrs["image_url"].nil?

      image = attrs["image"]
      return image["url"] || image["original"] || image["large"] if image.is_a?(Hash)

      image
    end
    private_class_method :extract_image_url

    InvalidValue = Data.define(:value)

    def assign_raw_timestamps(starts_at:, ends_at:, attrs:)
      @starts_at_provided = attrs.key?("starts_at")
      @ends_at_provided = attrs.key?("ends_at") && !ends_at.nil?

      @starts_at_raw = starts_at
      @ends_at_raw = ends_at

      self.starts_at = parse_timestamp(starts_at)
      self.ends_at = parse_timestamp(ends_at) if @ends_at_provided
    end

    def to_h
      {
        id: id,
        title: title,
        description: description,
        state: state,
        starts_at: starts_at,
        ends_at: ends_at,
        url: url,
        image_url: image_url,
        currency: currency,
        venue: venue,
        organiser: organiser
      }
    end

    private

    def parse_timestamp(value)
      return nil if value.nil?
      return value.to_time.utc if value.respond_to?(:to_time) && (value.is_a?(Time) || value.is_a?(DateTime))
      return :invalid unless value.is_a?(String)

      stripped = value.strip
      return :invalid if stripped.empty?

      Time.iso8601(stripped).utc
    rescue ArgumentError
      :invalid
    end

    def validate_field_types
      if id.is_a?(InvalidValue)
        errors.add(:id, "must be a string or integer")
      end

      if !title.nil? && !title.is_a?(String)
        errors.add(:title, "must be a string")
      end

      if !description.nil? && !description.is_a?(String)
        errors.add(:description, "must be a string")
      end

      if !state.nil? && (!state.is_a?(String) || state.strip.empty?)
        errors.add(:state, "must be a non-blank string")
      end

      if !venue.nil? && !venue.is_a?(Hash)
        errors.add(:venue, "must be a JSON object")
      end

      if !organiser.nil? && !organiser.is_a?(Hash)
        errors.add(:organiser, "must be a JSON object")
      end
    end

    def validate_timestamps
      if starts_at == :invalid
        errors.add(:starts_at, "must be a valid ISO 8601 timestamp")
        self.starts_at = nil
      end

      if ends_at == :invalid
        errors.add(:ends_at, "must be a valid ISO 8601 timestamp")
        self.ends_at = nil
      end
    end

    def validate_ends_at_after_starts_at
      return unless starts_at.is_a?(Time) && ends_at.is_a?(Time)
      return if ends_at >= starts_at

      errors.add(:ends_at, "must be on or after starts_at")
    end

    def validate_url_format
      validate_http_url(:url, url)
    end

    def validate_image_url_format
      validate_http_url(:image_url, image_url)
    end

    def validate_http_url(attribute, value)
      return if value.nil?

      unless value.is_a?(String) && !value.strip.empty?
        errors.add(attribute, "must be a valid HTTP/HTTPS URL")
        return
      end

      uri = URI.parse(value.strip)
      unless uri.is_a?(URI::HTTP) && uri.host.present?
        errors.add(attribute, "must be a valid HTTP/HTTPS URL")
      end
    rescue URI::InvalidURIError
      errors.add(attribute, "must be a valid HTTP/HTTPS URL")
    end

    def validate_currency_format
      return if currency.nil?

      unless currency.is_a?(String) && currency.match?(CURRENCY_FORMAT)
        errors.add(:currency, "must be a 3-letter uppercase ISO currency code")
      end
    end
  end
end
