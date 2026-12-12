# frozen_string_literal: true

module Voting
  class Configuration
    def call(event_store:, command_bus:)
      vote_handler = Handlers::VoteEventHandler.new(event_store: event_store)

      vote_handler.handles.each_key do |command_class|
        command_bus.register(command_class, vote_handler)
      end
    end
  end
end
