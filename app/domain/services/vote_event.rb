# frozen_string_literal: true

module Services
  class VoteEvent
    def initialize(event_store: Rails.configuration.event_store)
      @repository = AggregateRoot::Repository.new(event_store)
    end

    def call(event_id:, clerk_user_id:, direction:)
      normalized_event_id = event_id.to_s
      normalized_user_id = clerk_user_id.to_s
      stream_name = "EventVote$#{normalized_event_id}$#{normalized_user_id}"

      aggregate = Aggregates::EventVote.new(
        event_id: normalized_event_id,
        clerk_user_id: normalized_user_id
      )

      @repository.with_aggregate(aggregate, stream_name) do |vote|
        vote.vote(direction)
      end
    end
  end
end
