# app/domain/handlers/vote_event_handler.rb
module Handlers
    class VoteEventHandler
      def initialize(event_store: Rails.configuration.event_store)
        @event_store = event_store
      end
  
      def call(command)
        fact = case command
               when Commands::UpvoteEvent
                 Events::EventUpvoted.build(
                   event_id: command.event_id,
                   clerk_user_id: command.clerk_user_id
                 )
               when Commands::DownvoteEvent
                 Events::EventDownvoted.build(
                   event_id: command.event_id,
                   clerk_user_id: command.clerk_user_id
                 )
               else
                 raise ArgumentError, "Unsupported command: #{command.class}"
               end
  
        @event_store.publish(fact, stream_name: fact.stream_name)
      end
    end
  end