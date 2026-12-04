# frozen_string_literal: true

class EventVotesProjector
  def call(event)
    event_id = Integer(event.data.fetch("event_id").to_s, 10)
    clerk_user_id = event.data.fetch("clerk_user_id").to_s
    new_direction =
      case event
      when Events::EventUpvoted then "upvote"
      when Events::EventDownvoted then "downvote"
      else return
      end

    record = EventUserVote.find_by(event_id: event_id, clerk_user_id: clerk_user_id)

    if record.nil?
      EventUserVote.create!(
        event_id: event_id,
        clerk_user_id: clerk_user_id,
        direction: new_direction
      )
    elsif record.direction == new_direction
      # Clicking the same vote again toggles it off so total remains 1 vote max per user
      record.destroy!
    else
      # Switching from upvote to downvote or downvote to upvote
      record.update!(direction: new_direction)
    end

    recalculate_counts!(event_id)
  end

  private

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
