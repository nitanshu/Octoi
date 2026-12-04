# frozen_string_literal: true

module EventVotes
  class Configuration
    def call(event_store:, command_bus: nil)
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
end
