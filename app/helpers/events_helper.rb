# frozen_string_literal: true

require "uri"

module EventsHelper
  def event_date_label(event)
    return "" unless event.starts_at

    event.starts_at.strftime("%b %-d, %Y · %H:%M")
  end

  def event_brief_description(event, length: 160)
    text = strip_tags(event.description.to_s).squish
    return "No description provided." if text.empty?

    truncate(text, length: length, separator: " ")
  end

  def safe_http_url(raw_url)
    return nil if raw_url.blank?

    uri = URI.parse(raw_url.to_s.strip)
    uri.is_a?(URI::HTTP) && uri.host.present? ? uri.to_s : nil
  rescue URI::InvalidURIError
    nil
  end
end
