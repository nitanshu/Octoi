# app/domain/handlers/vote_event_handler.rb
module Handlers
    class VoteEventHandler
      def initialize(event_store: Rails.configuration.event_store)
        @event_store = event_store
      end
  
      def call(command)
        case command
        when Commands::UpvoteEvent
          publish(
            Events::EventUpvoted.build(
              event_id: command.event_id,
              clerk_user_id: command.clerk_user_id
            )
          )
        when Commands::DownvoteEvent
          publish(
            Events::EventDownvoted.build(
              event_id: command.event_id,
              clerk_user_id: command.clerk_user_id
            )
          )
        end
      end
  
      private
  
      def publish(domain_event)
        @event_store.publish(
          domain_event,
          stream_name: domain_event.stream_name
        )
      end
    end
  end