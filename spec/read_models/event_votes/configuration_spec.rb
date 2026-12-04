# frozen_string_literal: true

require "rails_helper"

RSpec.describe EventVotes::Configuration do
  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_cfg_1",
      title: "Configured Event",
      starts_at: Time.utc(2026, 12, 22, 19, 0, 0)
    )
  end

  it "subscribes EventVotesProjector to vote lifecycle events on the given event store" do
    event_store = RailsEventStore::JSONClient.new
    described_class.new.call(event_store: event_store)

    event_store.publish(
      Events::EventUpvoted.build(event_id: event.id.to_s, clerk_user_id: "user_sub"),
      stream_name: "EventVote$#{event.id}$user_sub"
    )

    counts = EventVoteCount.find_by!(event_id: event.id)
    expect(counts.upvotes_count).to eq(1)
    expect(counts.total_votes_count).to eq(1)
  end
end
