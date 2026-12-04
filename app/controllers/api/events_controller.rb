# frozen_string_literal: true

module Api
  class EventsController < ApplicationController
    include Api::EventVoting

    before_action :authenticate_clerk_user!

    def index
      events = Event.order(:id)
      event_ids = events.map(&:id)

      counts_by_event_id = EventVoteCount
        .where(event_id: event_ids)
        .index_by(&:event_id)

      user_votes_by_event_id = EventUserVote
        .where(event_id: event_ids, clerk_user_id: current_clerk_user_id.to_s)
        .index_by(&:event_id)

      render json: events.map { |event|
        serialize_event(event, counts_by_event_id[event.id], user_votes_by_event_id[event.id])
      }
    end

    def upvote
      execute_vote(Commands::UpvoteEvent)
    end

    def downvote
      execute_vote(Commands::DownvoteEvent)
    end
  end
end
