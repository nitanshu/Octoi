# frozen_string_literal: true

require "rails_helper"
require "rake"

RSpec.describe "event_votes:rebuild" do
  before(:all) do
    Rails.application.load_tasks unless Rake::Task.task_defined?("event_votes:rebuild")
  end

  before do
    Rake::Task["event_votes:rebuild"].reenable
  end

  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_rake_rebuild",
      title: "Rake Rebuild Event",
      starts_at: Time.utc(2026, 12, 24, 19, 0, 0)
    )
  end

  it "invokes EventVotes::Rebuild and outputs summary counts" do
    Rails.configuration.command_bus.call(
      Commands::UpvoteEvent.new(event_id: event.id.to_s, clerk_user_id: "user_rake")
    )
    EventUserVote.delete_all
    EventVoteCount.delete_all

    expect do
      Rake::Task["event_votes:rebuild"].invoke
    end.to output(/Rebuilt event votes \(processed=1, skipped=0, user_votes=1, vote_counts=1\)/).to_stdout

    expect(EventVoteCount.find_by!(event: event).upvotes_count).to eq(1)
  end
end
