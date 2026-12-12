# frozen_string_literal: true

module Handlers
  class VoteEventHandler
    def initialize(voting_service: nil, event_store: Rails.configuration.event_store)
      @voting_service = voting_service || Services::VoteEvent.new(event_store: event_store)
    end

    def call(command)
      direction = handles.fetch(command.class) do
        raise ArgumentError, "Unsupported command: #{command.class}"
      end

      @voting_service.call(
        event_id: command.event_id,
        clerk_user_id: command.clerk_user_id,
        direction: direction
      )
    end

    def handles
      {
        Commands::UpvoteEvent => :upvote,
        Commands::DownvoteEvent => :downvote
      }
    end
  end
end
