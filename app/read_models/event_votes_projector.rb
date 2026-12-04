# frozen_string_literal: true

class EventVotesProjector
  def call(event)
    event_id = Integer(event.data.fetch("event_id").to_s, 10)
    clerk_user_id = event.data.fetch("clerk_user_id").to_s

    ActiveRecord::Base.transaction do
      Event.lock.find_by(id: event_id)

      case event
      when Events::EventUpvoted
        upsert_vote!(event_id, clerk_user_id, "upvote")
      when Events::EventDownvoted
        upsert_vote!(event_id, clerk_user_id, "downvote")
      when Events::EventVoteRemoved
        EventUserVote.where(event_id: event_id, clerk_user_id: clerk_user_id).delete_all
      else
        return
      end

      recalculate_counts!(event_id)
    end
  end

  private

  def upsert_vote!(event_id, clerk_user_id, direction)
    record = EventUserVote.find_or_initialize_by(event_id: event_id, clerk_user_id: clerk_user_id)
    record.update!(direction: direction)
  end

  def recalculate_counts!(event_id)
    upvotes = EventUserVote.where(event_id: event_id, direction: "upvote").count
    downvotes = EventUserVote.where(event_id: event_id, direction: "downvote").count

    vote_count = EventVoteCount.find_or_initialize_by(event_id: event_id)
    vote_count.update!(
      upvotes_count: upvotes,
      downvotes_count: downvotes
    )
  end
end
