# app/domain/events/event_vote_fact.rb
module Events
    class EventVoteFact < ::Fact
      SCHEMA = {
        "event_id" => String,
        "clerk_user_id" => String
      }.freeze

      def self.build(event_id:, clerk_user_id:)
        new(
          data: {
            "event_id" => event_id.to_s,
            "clerk_user_id" => clerk_user_id.to_s
          }
        )
      end

      def domain_event_id
        data.fetch("event_id")
      end

      def clerk_user_id
        data.fetch("clerk_user_id")
      end

      def stream_name
        "EventVote$#{domain_event_id}$#{clerk_user_id}"
      end
    end
end
