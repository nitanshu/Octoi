# frozen_string_literal: true

require "rails_helper"

RSpec.describe Services::VoteEvent do
  let(:event_store) { RailsEventStore::JSONClient.new }
  subject(:service) { described_class.new(event_store: event_store) }

  let(:stream_name) { "EventVote$42$user_a" }

  it "persists EventUpvoted, EventVoteRemoved, and EventDownvoted accurately and links Event$id stream" do
    service.call(event_id: 42, clerk_user_id: "user_a", direction: :upvote)
    service.call(event_id: 42, clerk_user_id: "user_a", direction: :upvote)
    service.call(event_id: 42, clerk_user_id: "user_a", direction: :downvote)
    service.call(event_id: 42, clerk_user_id: "user_a", direction: :upvote)

    published = event_store.read.stream(stream_name).to_a
    expect(published.map(&:class)).to eq([
      Events::EventUpvoted,
      Events::EventVoteRemoved,
      Events::EventDownvoted,
      Events::EventUpvoted
    ])

    linked = event_store.read.stream("Event$42").to_a
    expect(linked.map(&:event_id)).to eq(published.map(&:event_id))
  end

  it "isolates streams per user so different users do not interfere" do
    service.call(event_id: 42, clerk_user_id: "user_a", direction: :upvote)
    service.call(event_id: 42, clerk_user_id: "user_b", direction: :upvote)

    expect(event_store.read.stream("EventVote$42$user_a").to_a.map(&:class)).to eq([ Events::EventUpvoted ])
    expect(event_store.read.stream("EventVote$42$user_b").to_a.map(&:class)).to eq([ Events::EventUpvoted ])
  end

  it "retries transient WrongExpectedEventVersion conflicts up to MAX_CONFLICT_RETRIES" do
    repo = instance_double(AggregateRoot::Repository)
    allow(AggregateRoot::Repository).to receive(:new).with(event_store).and_return(repo)
    allow(event_store).to receive(:link)

    attempts = 0
    allow(repo).to receive(:with_aggregate) do |aggregate, _stream_name, &block|
      attempts += 1
      raise RubyEventStore::WrongExpectedEventVersion if attempts == 1

      block.call(aggregate)
    end

    expect { service.call(event_id: 42, clerk_user_id: "user_a", direction: :upvote) }.not_to raise_error
    expect(attempts).to eq(2)
  end
end
