# frozen_string_literal: true

require "uri"

class Event < ApplicationRecord
  CURRENCY_FORMAT = /\A[A-Z]{3}\z/

  has_many :event_user_votes, dependent: :delete_all
  has_one :event_vote_count, dependent: :delete

  normalizes :source, :external_id, :title, :state, :url, :image_url, :currency,
             with: ->(value) { value.is_a?(String) ? value.strip.presence : value }

  validates :source, presence: true
  validates :external_id, presence: true, uniqueness: { scope: :source }
  validates :title, presence: true
  validates :starts_at, presence: true
  validates :currency,
            format: { with: CURRENCY_FORMAT, message: "must be a 3-letter uppercase ISO currency code" },
            allow_nil: true

  validate :ends_at_on_or_after_starts_at
  validate :validate_url_attributes
  validate :validate_json_object_attributes

  scope :chronological, -> { order(starts_at: :asc, id: :asc) }
  scope :upcoming, -> { where("starts_at >= ?", Time.current).chronological }

  def venue_name
    venue.is_a?(Hash) ? venue["name"].presence : nil
  end

  def venue_city
    venue.is_a?(Hash) ? venue["city"].presence : nil
  end

  private

  def ends_at_on_or_after_starts_at
    return unless starts_at.present? && ends_at.present?
    return if ends_at >= starts_at

    errors.add(:ends_at, "must be on or after starts_at")
  end

  def validate_url_attributes
    validate_http_url(:url, url)
    validate_http_url(:image_url, image_url)
  end

  def validate_http_url(attribute, value)
    return if value.nil?

    uri = URI.parse(value)
    unless uri.is_a?(URI::HTTP) && uri.host.present?
      errors.add(attribute, "must be a valid HTTP/HTTPS URL")
    end
  rescue URI::InvalidURIError
    errors.add(attribute, "must be a valid HTTP/HTTPS URL")
  end

  def validate_json_object_attributes
    errors.add(:venue, "must be a JSON object") unless venue.is_a?(Hash)
    errors.add(:organiser, "must be a JSON object") unless organiser.is_a?(Hash)
  end
end
