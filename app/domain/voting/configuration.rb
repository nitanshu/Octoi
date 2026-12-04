# frozen_string_literal: true

module Voting
  class Configuration
    def call(event_store:, command_bus:)
      vote_handler = Handlers::VoteEventHandler.new(event_store: event_store)

      command_bus.register(Commands::UpvoteEvent, vote_handler)
      command_bus.register(Commands::DownvoteEvent, vote_handler)
    end
  end
end
