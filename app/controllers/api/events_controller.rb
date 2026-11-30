module Api
    class EventsController < ApplicationController
      before_action :authenticate_clerk_user!
  
      def index
        events = Event.order(:id)
        counts_by_event_id = EventVoteCount
          .where(event_id: events.map { |e| e.id.to_s })
          .index_by(&:event_id)
  
        render json: events.map { |event|
          count = counts_by_event_id[event.id.to_s]
          {
            id: event.id,
            title: event.title,
            upvotes_count: count&.upvotes_count || 0,
            downvotes_count: count&.downvotes_count || 0,
            total_votes_count: count&.total_votes_count || 0
          }
        }
      end
    end
  end