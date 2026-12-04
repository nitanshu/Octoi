# frozen_string_literal: true

require "rails_event_store"
require "aggregate_root"
require "arkency/command_bus"

Rails.configuration.to_prepare do
  event_store = RailsEventStore::JSONClient.new
  command_bus = AppCommandBus.new

  Rails.configuration.event_store = event_store
  Rails.configuration.command_bus = command_bus

  event_store.subscribe_to_all_events(RailsEventStore::LinkByEventType.new)
  event_store.subscribe_to_all_events(RailsEventStore::LinkByCorrelationId.new)
  event_store.subscribe_to_all_events(RailsEventStore::LinkByCausationId.new)

  [
    Voting::Configuration.new,
    EventVotes::Configuration.new
  ].each { |module_config| module_config.call(event_store: event_store, command_bus: command_bus) }
end
