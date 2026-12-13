# frozen_string_literal: true

require "rails_helper"

RSpec.describe Fact do
  describe ".strict and #stream_names" do
    it "validates SCHEMA via .strict and exposes stream_names on EventVoteFact" do
      fact = Events::EventUpvoted.strict(event_id: "10", clerk_user_id: "user_1")

      expect(fact.domain_event_id).to eq("10")
      expect(fact.clerk_user_id).to eq("user_1")
      expect(fact.stream_names).to eq([ "EventVote$10$user_1", "Event$10" ])
    end

    it "raises InvalidSchemaError when required keys, extra keys, or types fail SCHEMA" do
      expect do
        Events::EventUpvoted.strict(event_id: "10")
      end.to raise_error(Fact::InvalidSchemaError, /missing required keys/)

      expect do
        Events::EventUpvoted.strict(event_id: "10", clerk_user_id: "user_1", extra: "bad")
      end.to raise_error(Fact::InvalidSchemaError, /unexpected keys/)

      expect do
        Events::EventUpvoted.strict(event_id: 10, clerk_user_id: "user_1")
      end.to raise_error(Fact::InvalidSchemaError, /expected String, got Integer/)
    end
  end
end
