# app/domain/event_stream_publisher.rb
class EventStreamPublisher
    def self.publish(event, event_store: Rails.configuration.event_store)
      event_store.publish(event, stream_name: event.stream_name)
    end
  end