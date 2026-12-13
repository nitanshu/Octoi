# frozen_string_literal: true

require "set"

module EventVotes
  class Rebuild
    VOTE_EVENT_TYPES = [
      Events::EventUpvoted,
      Events::EventDownvoted,
      Events::EventVoteRemoved
    ].freeze

    DEFAULT_BATCH_SIZE = 500

    Result = Data.define(:processed_count, :skipped_count, :user_votes_count, :vote_counts_count)

    def initialize(
      event_store: Rails.configuration.event_store,
      projector: EventVotesProjector.new,
      batch_size: DEFAULT_BATCH_SIZE
    )
      @event_store = event_store
      @projector = projector
      @batch_size = batch_size
    end

    def call
      processed_count = 0
      skipped_count = 0

      ActiveRecord::Base.transaction do
        existing_event_ids = Event.pluck(:id).to_set

        EventUserVote.delete_all
        EventVoteCount.delete_all

        @event_store.read.of_type(VOTE_EVENT_TYPES).forward.in_batches(@batch_size).each_batch do |batch|
          batch.each do |domain_event|
            numeric_event_id = parse_event_id(domain_event)
            unless numeric_event_id && existing_event_ids.include?(numeric_event_id)
              skipped_count += 1
              next
            end

            @projector.call(domain_event)
            processed_count += 1
          end
        end
      end

      Result.new(
        processed_count: processed_count,
        skipped_count: skipped_count,
        user_votes_count: EventUserVote.count,
        vote_counts_count: EventVoteCount.count
      )
    end

    private

    def parse_event_id(domain_event)
      Integer(domain_event.data["event_id"].to_s, 10)
    rescue ArgumentError, TypeError
      nil
    end
  end
end
