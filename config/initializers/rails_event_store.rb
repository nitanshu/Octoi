# config/initializers/rails_event_store.rb
require "rails_event_store"
require "aggregate_root"
require "arkency/command_bus"

Rails.configuration.to_prepare do
  Rails.configuration.event_store = RailsEventStore::JSONClient.new
  Rails.configuration.command_bus = AppCommandBus.new

  vote_handler = Handlers::VoteEventHandler.new(event_store: Rails.configuration.event_store)
  vote_projector = EventVotesProjector.new

  Rails.configuration.command_bus.tap do |bus|
    bus.register(Commands::UpvoteEvent, vote_handler)
    bus.register(Commands::DownvoteEvent, vote_handler)
  end

  Rails.configuration.event_store.tap do |store|
    store.subscribe(
      vote_projector,
      to: [ Events::EventUpvoted, Events::EventDownvoted, Events::EventVoteRemoved ]
    )

    store.subscribe_to_all_events(RailsEventStore::LinkByEventType.new)
    store.subscribe_to_all_events(RailsEventStore::LinkByCorrelationId.new)
    store.subscribe_to_all_events(RailsEventStore::LinkByCausationId.new)
  end
end
