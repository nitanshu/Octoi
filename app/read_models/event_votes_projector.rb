# app/read_models/event_votes_projector.rb
class EventVotesProjector
    def call(event)
      case event
      when Events::EventUpvoted
        increment!(event.domain_event_id, upvote_delta: 1, downvote_delta: 0)
      when Events::EventDownvoted
        increment!(event.domain_event_id, upvote_delta: 0, downvote_delta: 1)
      end
    end
  
    private
  
    def increment!(event_id, upvote_delta:, downvote_delta:)
      record = EventVoteCount.find_or_create_by!(event_id: event_id.to_s)
      EventVoteCount.where(id: record.id).update_all(
        [
          "upvotes_count = upvotes_count + ?, downvotes_count = downvotes_count + ?, total_votes_count = total_votes_count + ?, updated_at = ?",
          upvote_delta,
          downvote_delta,
          upvote_delta + downvote_delta,
          Time.current
        ]
      )
    end
  end