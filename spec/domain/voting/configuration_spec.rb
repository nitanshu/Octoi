# frozen_string_literal: true

require "rails_helper"

RSpec.describe Voting::Configuration do
  it "registers UpvoteEvent and DownvoteEvent commands onto the given command bus" do
    event_store = RailsEventStore::JSONClient.new
    command_bus = AppCommandBus.new

    described_class.new.call(event_store: event_store, command_bus: command_bus)

    command_bus.call(Commands::UpvoteEvent.new(event_id: "99", clerk_user_id: "user_cfg"))
    command_bus.call(Commands::DownvoteEvent.new(event_id: "99", clerk_user_id: "user_cfg"))

    events = event_store.read.stream("EventVote$99$user_cfg").to_a
    expect(events.map(&:class)).to eq([ Events::EventUpvoted, Events::EventDownvoted ])
  end
end
