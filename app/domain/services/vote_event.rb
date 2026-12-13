# frozen_string_literal: true

module Services
  class VoteEvent
    MAX_CONFLICT_RETRIES = 3

    def initialize(event_store: Rails.configuration.event_store)
      @event_store = event_store
      @repository = AggregateRoot::Repository.new(event_store)
    end

    def call(event_id:, clerk_user_id:, direction:)
      normalized_event_id = event_id.to_s
      normalized_user_id = clerk_user_id.to_s
      stream_name = "EventVote$#{normalized_event_id}$#{normalized_user_id}"

      with_conflict_retry do
        ActiveRecord::Base.transaction(requires_new: ActiveRecord::Base.connection.transaction_open?) do
          lock_event!(normalized_event_id)

          aggregate = Aggregates::EventVote.new(
            event_id: normalized_event_id,
            clerk_user_id: normalized_user_id
          )

          published_events = nil
          @repository.with_aggregate(aggregate, stream_name) do |vote|
            vote.vote(direction)
            published_events = aggregate.unpublished_events.to_a
          end

          link_secondary_streams(published_events, primary_stream: stream_name)
        end
      end
    end

    private

    def lock_event!(event_id)
      numeric_id = Integer(event_id, 10)
      Event.lock.find_by(id: numeric_id)
    rescue ArgumentError
      nil
    end

    def link_secondary_streams(published_events, primary_stream:)
      Array(published_events).each do |domain_event|
        domain_event.stream_names.each do |stream|
          next if stream == primary_stream

          @event_store.link(domain_event.event_id, stream_name: stream)
        end
      end
    end

    def with_conflict_retry
      attempts = 0
      begin
        attempts += 1
        yield
      rescue RubyEventStore::WrongExpectedEventVersion, ActiveRecord::RecordNotUnique
        raise if attempts >= MAX_CONFLICT_RETRIES

        retry
      end
    end
  end
end
