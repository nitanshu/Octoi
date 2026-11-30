# app/controllers/api/events_controller.rb
module Api
    class EventsController < ApplicationController
      before_action :authenticate_clerk_user!
  
      def index
        events = Event.order(:id)
        event_ids = events.map { |e| e.id.to_s }
  
        counts_by_event_id = EventVoteCount
          .where(event_id: event_ids)
          .index_by(&:event_id)
  
        user_votes_by_event_id = EventUserVote
          .where(event_id: event_ids, clerk_user_id: current_clerk_user_id.to_s)
          .index_by(&:event_id)
  
        render json: events.map { |event|
          serialize_event(event, counts_by_event_id[event.id.to_s], user_votes_by_event_id[event.id.to_s])
        }
      end
  
      def upvote
        execute_vote(Commands::UpvoteEvent)
      end
  
      def downvote
        execute_vote(Commands::DownvoteEvent)
      end
  
      private
  
      def execute_vote(command_class)
        cmd = command_class.new(
          event_id: params[:id].to_s,
          clerk_user_id: current_clerk_user_id.to_s
        )
        Rails.configuration.command_bus.call(cmd)
  
        event = Event.find(params[:id])
        key = event.id.to_s
        count = EventVoteCount.find_by(event_id: key)
        user_vote = EventUserVote.find_by(event_id: key, clerk_user_id: current_clerk_user_id.to_s)
  
        render json: serialize_event(event, count, user_vote)
      rescue Command::ValidationError => e
        render json: { error: e.errors.full_messages.join(", ") }, status: :unprocessable_entity
      end
  
      def serialize_event(event, count, user_vote)
        {
          id: event.id,
          title: event.title,
          upvotes_count: count&.upvotes_count || 0,
          downvotes_count: count&.downvotes_count || 0,
          total_votes_count: count&.total_votes_count || 0,
          current_user_vote: user_vote&.direction
        }
      end
    end
  end