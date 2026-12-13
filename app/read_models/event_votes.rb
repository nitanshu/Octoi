# frozen_string_literal: true

module EventVotes
  def self.subscriptions(event_store)
    event_store.subscribe(
      EventVotesProjector.new,
      to: [
        Events::EventUpvoted,
        Events::EventDownvoted,
        Events::EventVoteRemoved
      ]
    )
  end
end
