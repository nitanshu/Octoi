# frozen_string_literal: true

class EventStreamPublisher
  def self.publish(event, expected_version:, event_store: Rails.configuration.event_store)
    primary_stream, *secondary_streams = event.stream_names
    return unless primary_stream

    event_store.publish(event, stream_name: primary_stream, expected_version: expected_version)
    secondary_streams.each do |stream_name|
      event_store.link(event.event_id, stream_name: stream_name)
    end
  end
end
