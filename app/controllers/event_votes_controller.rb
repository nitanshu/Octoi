# app/controllers/api/event_votes_controller.rb
module Api
    class EventVotesController < ApplicationController
      def upvote
        event = Events::EventUpvoted.build(
          event_id: params[:event_id],
          clerk_user_id: current_clerk_user_id
        )
        EventStreamPublisher.publish(event)
  
        render json: { status: "ok", stream: event.stream_name, res_event_id: event.event_id }, status: :accepted
      end
  
      def downvote
        event = Events::EventDownvoted.build(
          event_id: params[:event_id],
          clerk_user_id: current_clerk_user_id
        )
        EventStreamPublisher.publish(event)
  
        render json: { status: "ok", stream: event.stream_name, res_event_id: event.event_id }, status: :accepted
      end
    end
  end