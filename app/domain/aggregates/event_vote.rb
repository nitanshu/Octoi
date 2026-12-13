# frozen_string_literal: true

module Aggregates
  class EventVote
    include AggregateRoot

    def initialize(event_id:, clerk_user_id:)
      @event_id = event_id.to_s
      @clerk_user_id = clerk_user_id.to_s
      @direction = nil
    end

    def vote(target_direction)
      normalized = target_direction.to_s

      if @direction == normalized
        apply(Events::EventVoteRemoved.strict(event_id: @event_id, clerk_user_id: @clerk_user_id))
      elsif normalized == "upvote"
        apply(Events::EventUpvoted.strict(event_id: @event_id, clerk_user_id: @clerk_user_id))
      elsif normalized == "downvote"
        apply(Events::EventDownvoted.strict(event_id: @event_id, clerk_user_id: @clerk_user_id))
      else
        raise ArgumentError, "Unsupported vote direction: #{target_direction.inspect}"
      end
    end

    on Events::EventUpvoted do |_event|
      @direction = "upvote"
    end

    on Events::EventDownvoted do |_event|
      @direction = "downvote"
    end

    on Events::EventVoteRemoved do |_event|
      @direction = nil
    end
  end
end
