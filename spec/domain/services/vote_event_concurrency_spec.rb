# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Concurrent voting" do
  self.use_transactional_tests = false

  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_concurrent_#{SecureRandom.hex(4)}",
      title: "Concurrent Event",
      starts_at: Time.utc(2026, 12, 20, 19, 0, 0)
    )
  end

  after do
    streams = [
      "EventVote$#{event.id}$user_1",
      "EventVote$#{event.id}$user_2",
      "EventVote$#{event.id}$user_same"
    ]
    event_ids = streams.flat_map { |stream| Rails.configuration.event_store.read.stream(stream).to_a.map(&:event_id) }

    Event.where(id: event.id).delete_all
    if event_ids.any?
      ActiveRecord::Base.connection.execute(
        ActiveRecord::Base.sanitize_sql_array([
          "DELETE FROM event_store_events_in_streams WHERE event_id IN (?)", event_ids
        ])
      )
      ActiveRecord::Base.connection.execute(
        ActiveRecord::Base.sanitize_sql_array([
          "DELETE FROM event_store_events WHERE event_id IN (?)", event_ids
        ])
      )
    end
  end

  def run_simultaneously(*procs)
    ready = Queue.new
    start = Queue.new

    threads = procs.map do |work|
      Thread.new do
        Rails.application.executor.wrap do
          ready << true
          start.pop
          work.call
        end
      end
    end

    procs.size.times { ready.pop }
    procs.size.times { start << true }

    threads.each(&:value)
  end

  it "serializes simultaneous first votes from different users without RecordNotUnique or lost counts" do
    run_simultaneously(
      -> { Rails.configuration.command_bus.call(Commands::UpvoteEvent.new(event_id: event.id.to_s, clerk_user_id: "user_1")) },
      -> { Rails.configuration.command_bus.call(Commands::UpvoteEvent.new(event_id: event.id.to_s, clerk_user_id: "user_2")) }
    )

    expect(EventUserVote.where(event_id: event.id).count).to eq(2)
    counts = EventVoteCount.find_by!(event_id: event.id)
    expect(counts.upvotes_count).to eq(2)
    expect(counts.downvotes_count).to eq(0)
    expect(counts.total_votes_count).to eq(2)
  end

  it "serializes simultaneous first votes from the same user cleanly" do
    run_simultaneously(
      -> { Rails.configuration.command_bus.call(Commands::UpvoteEvent.new(event_id: event.id.to_s, clerk_user_id: "user_same")) },
      -> { Rails.configuration.command_bus.call(Commands::UpvoteEvent.new(event_id: event.id.to_s, clerk_user_id: "user_same")) }
    )

    stream_events = Rails.configuration.event_store.read.stream("EventVote$#{event.id}$user_same").to_a
    expect(stream_events.map(&:class)).to eq([ Events::EventUpvoted, Events::EventVoteRemoved ])
    expect(EventUserVote.where(event_id: event.id, clerk_user_id: "user_same").count).to eq(0)

    counts = EventVoteCount.find_by!(event_id: event.id)
    expect(counts.upvotes_count).to eq(0)
    expect(counts.total_votes_count).to eq(0)
  end
end
