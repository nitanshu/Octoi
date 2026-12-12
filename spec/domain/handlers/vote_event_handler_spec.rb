# frozen_string_literal: true

require "rails_helper"

RSpec.describe Handlers::VoteEventHandler do
  let(:voting_service) { instance_double(Services::VoteEvent, call: nil) }
  subject(:handler) { described_class.new(voting_service: voting_service) }

  it "handles upvote and downvote commands" do
    expect(handler.handles).to eq(
      Commands::UpvoteEvent => :upvote,
      Commands::DownvoteEvent => :downvote
    )
  end

  it "rejects commands it does not handle" do
    expect { handler.call(Object.new) }.to raise_error(ArgumentError, /Unsupported command/)
  end

  it "delegates UpvoteEvent to Services::VoteEvent with :upvote" do
    cmd = Commands::UpvoteEvent.new(event_id: "10", clerk_user_id: "user_1")

    handler.call(cmd)

    expect(voting_service).to have_received(:call).with(
      event_id: "10",
      clerk_user_id: "user_1",
      direction: :upvote
    )
  end

  it "delegates DownvoteEvent to Services::VoteEvent with :downvote" do
    cmd = Commands::DownvoteEvent.new(event_id: "10", clerk_user_id: "user_1")

    handler.call(cmd)

    expect(voting_service).to have_received(:call).with(
      event_id: "10",
      clerk_user_id: "user_1",
      direction: :downvote
    )
  end
end
