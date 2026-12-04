# frozen_string_literal: true

module Api
  module EventVoting
    extend ActiveSupport::Concern

    private

    def execute_vote(command_class)
      event = Event.find(params[:id])
      cmd = command_class.new(
        event_id: event.id.to_s,
        clerk_user_id: current_clerk_user_id.to_s
      )
      Rails.configuration.command_bus.call(cmd)

      count = EventVoteCount.find_by(event_id: event.id)
      user_vote = EventUserVote.find_by(event_id: event.id, clerk_user_id: current_clerk_user_id.to_s)

      render json: serialize_event(event, count, user_vote)
    rescue ActiveRecord::RecordNotFound
      render json: { error: "Event not found" }, status: :not_found
    rescue Command::ValidationError => e
      render json: { error: e.errors.full_messages.join(", ") }, status: :unprocessable_entity
    rescue RubyEventStore::WrongExpectedEventVersion, ActiveRecord::RecordNotUnique
      render json: { error: "Concurrent vote conflict, please try again" }, status: :conflict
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
