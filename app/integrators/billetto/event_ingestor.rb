# frozen_string_literal: true

module Billetto
  class EventIngestor
    SOURCE = "billetto"

    Result = Data.define(:events, :created_count, :updated_count)

    def initialize(events_service: nil, scope: :organiser, clock: -> { Time.current })
      @events_service = events_service || EventsService.new(scope: scope)
      @clock = clock
    end

    def ingest_events(params = {}, paginate: true)
      fetched_events = @events_service.fetch_events(params, paginate: paginate)
      synced_at = @clock.call
      persisted_events = []
      created_count = 0
      updated_count = 0

      Event.transaction do
        fetched_events.each do |event_data|
          record, created = upsert_event!(event_data, synced_at: synced_at)
          persisted_events << record
          created ? created_count += 1 : updated_count += 1
        end
      end

      Result.new(
        events: persisted_events,
        created_count: created_count,
        updated_count: updated_count
      )
    end

    def ingest_event(event_id)
      event_data = @events_service.fetch_event(event_id)
      synced_at = @clock.call

      Event.transaction do
        record, = upsert_event!(event_data, synced_at: synced_at)
        record
      end
    end

    private

    def upsert_event!(event_data, synced_at:)
      unless event_data.is_a?(EventData)
        raise ValidationError.new(
          "Expected Billetto::EventData instance, got #{event_data.class}",
          errors: [ "event_data must be a Billetto::EventData" ],
          payload: event_data
        )
      end

      retried = false
      begin
        Event.transaction(requires_new: true) do
          record = Event.find_or_initialize_by(source: SOURCE, external_id: event_data.id)
          created = record.new_record?

          record.assign_attributes(event_attributes(event_data, synced_at))
          record.save!

          [ record, created ]
        end
      rescue ActiveRecord::RecordNotUnique
        raise if retried

        retried = true
        retry
      end
    end

    def event_attributes(event_data, synced_at)
      {
        title: event_data.title,
        description: event_data.description,
        state: event_data.state,
        starts_at: event_data.starts_at,
        ends_at: event_data.ends_at,
        url: event_data.url,
        image_url: event_data.image_url,
        currency: event_data.currency,
        venue: event_data.venue || {},
        organiser: event_data.organiser || {},
        last_synced_at: synced_at
      }
    end
  end
end
