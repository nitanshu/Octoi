# frozen_string_literal: true

namespace :billetto do
  desc "Verify Billetto API credentials and connectivity"
  task check: :environment do
    page = Billetto::EventsService.new(scope: :organiser).fetch_events_page(limit: 1)
    puts "Connected to Billetto (total=#{page.total || 'unknown'}, has_more=#{page.has_more})"

    if (event = page.events.first)
      puts "First event: #{event.id} - #{event.title} (#{event.starts_at})"
    end
  rescue Billetto::Error => e
    abort "Billetto check failed: #{e.message}"
  end

  desc "Fetch events from Billetto and upsert them locally"
  task sync_events: :environment do
    scope = ENV.fetch("SCOPE", "organiser").to_sym
    limit = ENV["LIMIT"].presence&.to_i
    max_pages = ENV.fetch("PAGE_LIMIT", "100").to_i
    paginate = ENV.fetch("PAGINATE", "true") != "false"
    params = limit&.positive? ? { limit: limit } : {}

    service = Billetto::EventsService.new(scope: scope, max_pages: max_pages)
    result = Billetto::EventIngestor.new(scope: scope, events_service: service).ingest_events(params, paginate: paginate)

    puts "Synced Billetto events (created=#{result.created_count}, updated=#{result.updated_count}, total=#{Event.count})"
  rescue Billetto::Error => e
    abort "Billetto sync failed: #{e.message}"
  end

  desc "Alias for billetto:sync_events"
  task sync: :sync_events

  desc "Fetch and upsert a single Billetto event by EVENT_ID"
  task event: :environment do
    event_id = ENV.fetch("EVENT_ID") { abort "EVENT_ID is required" }
    scope = ENV.fetch("SCOPE", "organiser").to_sym

    event = Billetto::EventIngestor.new(scope: scope).ingest_event(event_id)
    puts "Saved event #{event.external_id}: #{event.title} (#{event.starts_at})"
  rescue Billetto::Error => e
    abort "Billetto event fetch failed: #{e.message}"
  end
end
