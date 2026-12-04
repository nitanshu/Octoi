# frozen_string_literal: true

require "rails_helper"

RSpec.describe EventVotesProjector do
  subject(:projector) { described_class.new }

  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_proj_1",
      title: "Projected Event",
      starts_at: Time.utc(2026, 12, 12, 18, 0, 0)
    )
  end

  it "projects upvote, switch, and toggle-off into EventUserVote and EventVoteCount" do
    projector.call(Events::EventUpvoted.build(event_id: event.id.to_s, clerk_user_id: "user_a"))
    projector.call(Events::EventDownvoted.build(event_id: event.id.to_s, clerk_user_id: "user_b"))

    counts = EventVoteCount.find_by!(event_id: event.id)
    expect(counts.upvotes_count).to eq(1)
    expect(counts.downvotes_count).to eq(1)
    expect(counts.total_votes_count).to eq(2)

    # Switch user_a from upvote to downvote
    projector.call(Events::EventDownvoted.build(event_id: event.id.to_s, clerk_user_id: "user_a"))
    counts.reload
    expect(counts.upvotes_count).to eq(0)
    expect(counts.downvotes_count).to eq(2)
    expect(counts.total_votes_count).to eq(2)

    # Toggle off user_a's downvote
    projector.call(Events::EventDownvoted.build(event_id: event.id.to_s, clerk_user_id: "user_a"))
    counts.reload
    expect(counts.upvotes_count).to eq(0)
    expect(counts.downvotes_count).to eq(1)
    expect(counts.total_votes_count).to eq(1)
    expect(EventUserVote.find_by(event_id: event.id, clerk_user_id: "user_a")).to be_nil
  end

  it "raises RecordInvalid when projecting a vote for a nonexistent event" do
    expect do
      projector.call(Events::EventUpvoted.build(event_id: "999999999", clerk_user_id: "user_a"))
    end.to raise_error(ActiveRecord::RecordInvalid, /Event must exist/)
  end
end
