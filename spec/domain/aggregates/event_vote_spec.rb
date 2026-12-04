# frozen_string_literal: true

require "rails_helper"

RSpec.describe Aggregates::EventVote do
  subject(:aggregate) { described_class.new(event_id: "1", clerk_user_id: "user_a") }

  it "publishes EventUpvoted on initial upvote and EventVoteRemoved on repeat" do
    aggregate.vote(:upvote)
    aggregate.vote(:upvote)

    events = aggregate.unpublished_events.to_a
    expect(events.map(&:class)).to eq([ Events::EventUpvoted, Events::EventVoteRemoved ])
  end

  it "publishes EventDownvoted when switching from upvote to downvote" do
    aggregate.vote(:upvote)
    aggregate.vote(:downvote)
    aggregate.vote(:downvote)

    events = aggregate.unpublished_events.to_a
    expect(events.map(&:class)).to eq([ Events::EventUpvoted, Events::EventDownvoted, Events::EventVoteRemoved ])
  end

  it "raises ArgumentError for an unsupported vote direction" do
    expect { aggregate.vote(:sideways) }.to raise_error(ArgumentError, /Unsupported vote direction/)
  end
end
