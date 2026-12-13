# frozen_string_literal: true

require "rails_helper"

RSpec.describe EventVotes::Rebuild do
  let(:event_store) { RailsEventStore::JSONClient.new }

  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_rebuild_1",
      title: "Rebuild Event",
      starts_at: Time.utc(2026, 12, 23, 19, 0, 0)
    )
  end

  it "rebuilds EventUserVote and EventVoteCount from RES history and skips deleted events" do
    event_store.publish(
      Events::EventUpvoted.strict(event_id: event.id.to_s, clerk_user_id: "user_1"),
      stream_name: "EventVote$#{event.id}$user_1"
    )
    event_store.publish(
      Events::EventDownvoted.strict(event_id: event.id.to_s, clerk_user_id: "user_2"),
      stream_name: "EventVote$#{event.id}$user_2"
    )
    event_store.publish(
      Events::EventVoteRemoved.strict(event_id: event.id.to_s, clerk_user_id: "user_1"),
      stream_name: "EventVote$#{event.id}$user_1"
    )
    # Orphaned event referencing a deleted Event record
    event_store.publish(
      Events::EventUpvoted.strict(event_id: "999999999", clerk_user_id: "user_3"),
      stream_name: "EventVote$999999999$user_3"
    )

    # Corrupt / wipe read models
    EventUserVote.delete_all
    EventVoteCount.delete_all
    EventVoteCount.create!(event: event, upvotes_count: 99, downvotes_count: 99)

    result = described_class.new(event_store: event_store, batch_size: 2).call

    expect(result.processed_count).to eq(3)
    expect(result.skipped_count).to eq(1)
    expect(result.user_votes_count).to eq(1)
    expect(result.vote_counts_count).to eq(1)

    vote = EventUserVote.find_by!(event: event, clerk_user_id: "user_2")
    expect(vote.direction).to eq("downvote")

    counts = EventVoteCount.find_by!(event: event)
    expect(counts.upvotes_count).to eq(0)
    expect(counts.downvotes_count).to eq(1)
    expect(counts.total_votes_count).to eq(1)
  end
end
