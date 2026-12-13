# frozen_string_literal: true

module Events
  class EventVoteFact < ::Fact
    SCHEMA = {
      "event_id" => String,
      "clerk_user_id" => String
    }.freeze

    def domain_event_id
      data.fetch("event_id")
    end

    def clerk_user_id
      data.fetch("clerk_user_id")
    end

    def stream_names
      [
        "EventVote$#{domain_event_id}$#{clerk_user_id}",
        "Event$#{domain_event_id}"
      ]
    end
  end
end
