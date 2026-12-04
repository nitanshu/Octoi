# frozen_string_literal: true

module Handlers
  class VoteEventHandler
    def initialize(voting_service: nil, event_store: Rails.configuration.event_store)
      @voting_service = voting_service || Services::VoteEvent.new(event_store: event_store)
    end

    def call(command)
      direction =
        case command
        when Commands::UpvoteEvent then :upvote
        when Commands::DownvoteEvent then :downvote
        else
          raise ArgumentError, "Unsupported command: #{command.class}"
        end

      @voting_service.call(
        event_id: command.event_id,
        clerk_user_id: command.clerk_user_id,
        direction: direction
      )
    end
  end
end
