# frozen_string_literal: true

require "rails_helper"

RSpec.describe EventVotes do
  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_sub_1",
      title: "Subscribed Event",
      starts_at: Time.utc(2026, 12, 22, 19, 0, 0)
    )
  end

  describe ".subscriptions" do
    it "subscribes EventVotesProjector to vote lifecycle events on the given event store" do
      event_store = RailsEventStore::JSONClient.new
      described_class.subscriptions(event_store)

      event_store.publish(
        Events::EventUpvoted.strict(event_id: event.id.to_s, clerk_user_id: "user_sub"),
        stream_name: "EventVote$#{event.id}$user_sub"
      )

      counts = EventVoteCount.find_by!(event_id: event.id)
      expect(counts.upvotes_count).to eq(1)
      expect(counts.total_votes_count).to eq(1)
    end
  end
end
