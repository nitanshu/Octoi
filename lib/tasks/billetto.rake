# frozen_string_literal: true

#
# Rake tasks for interacting with the Billetto API.
#
# Available tasks:
#   bin/rails billetto:check           — verify credentials and connectivity
#   bin/rails billetto:sync            — fetch and persist organiser events
#   bin/rails billetto:sync SCOPE=public  — fetch public events instead
#   bin/rails billetto:event EVENT_ID=x   — fetch and persist one event

namespace :billetto do
  desc "Check Billetto API credentials and connectivity. Prints the first event from your account."
  task check: :environment do
    puts "\n== Billetto API connectivity check ==\n\n"

    public_key = ENV["BILLETTO_PUBLIC_KEY"].to_s.strip
    secret_key = ENV["BILLETTO_SECRET_KEY"].to_s.strip

    if public_key.empty? || secret_key.empty?
      abort <<~MSG
        ERROR: Missing API credentials.

        Set them in .env.development (or export them in your shell):
          BILLETTO_PUBLIC_KEY=your_public_key
          BILLETTO_SECRET_KEY=your_secret_key

        You can generate a key pair at:
          https://billetto.com → Integrations → Developers → API - Key pairs
      MSG
    end

    puts "  Public key : #{public_key[0..7]}…"
    puts "  Secret key : #{secret_key[0..3]}… (#{secret_key.length} chars)"
    puts "  API base   : #{ENV.fetch('BILLETTO_API_BASE_URL', 'https://billetto.com/api/v3')}"
    puts

    begin
      service = Billetto::EventsService.new(scope: :organiser)
      page = service.fetch_events_page(limit: 1)

      puts "  ✓ Connection successful!"
      puts "  Total events on account : #{page.total || '(not reported)'}"
      puts "  Has more pages          : #{page.has_more}"
      puts

      if page.events.any?
        e = page.events.first
        puts "  First event:"
        puts "    ID       : #{e.id}"
        puts "    Title    : #{e.title}"
        puts "    State    : #{e.state}"
        puts "    Starts   : #{e.starts_at}"
        puts "    URL      : #{e.url}"
      else
        puts "  No events returned (account may have no events yet)."
      end
    rescue Billetto::AuthenticationError => e
      abort "\n  ✗ Authentication failed (#{e.status}): #{e.message}\n  → Double-check your BILLETTO_PUBLIC_KEY and BILLETTO_SECRET_KEY."
    rescue Billetto::NetworkError => e
      abort "\n  ✗ Network error: #{e.message}\n  → Check your internet connection and that billetto.com is reachable."
    rescue Billetto::Error => e
      abort "\n  ✗ Billetto API error (#{e.class}): #{e.message}"
    end

    puts "\n== Check complete ==\n\n"
  end

  desc <<~DESC
    Fetch events from Billetto and persist them locally.

    Options (set as environment variables):
      SCOPE=organiser|public   Which event scope to fetch (default: organiser)
      LIMIT=N                  Max events per page (default: API default)
      PAGE_LIMIT=N             Max pages to fetch (default: 100)
      PAGINATE=false           Fetch only the first page (default: true)

    Examples:
      bin/rails billetto:sync
      bin/rails billetto:sync SCOPE=public
      bin/rails billetto:sync LIMIT=25 PAGE_LIMIT=5
      bin/rails billetto:sync PAGINATE=false
  DESC
  task sync: :environment do
    scope     = ENV.fetch("SCOPE", "organiser").to_sym
    limit     = ENV["LIMIT"]&.to_i
    page_lim  = ENV.fetch("PAGE_LIMIT", "100").to_i
    paginate  = ENV.fetch("PAGINATE", "true") != "false"
    params    = limit ? { limit: limit } : {}

    puts "\n== Billetto sync (scope=#{scope}, paginate=#{paginate}) ==\n\n"

    begin
      ingestor = Billetto::EventIngestor.new(scope: scope,
                                             events_service: Billetto::EventsService.new(
                                               scope: scope,
                                               max_pages: page_lim
                                             ))
      result = ingestor.ingest_events(params, paginate: paginate)

      puts "  ✓ Sync complete!"
      puts "  Created : #{result.created_count}"
      puts "  Updated : #{result.updated_count}"
      puts "  Total events in DB : #{Event.count}"
    rescue Billetto::AuthenticationError => e
      abort "\n  ✗ Authentication failed: #{e.message}\n  → Check your BILLETTO_PUBLIC_KEY and BILLETTO_SECRET_KEY."
    rescue Billetto::RateLimitError => e
      retry_msg = e.retry_after ? " (retry after #{e.retry_after}s)" : ""
      abort "\n  ✗ Rate limited#{retry_msg}: #{e.message}"
    rescue Billetto::Error => e
      abort "\n  ✗ Billetto error (#{e.class}): #{e.message}"
    end

    puts "\n== Sync complete ==\n\n"
  end

  desc <<~DESC
    Fetch and persist a single Billetto event by its ID.

    Required:
      EVENT_ID=<billetto_event_id>

    Examples:
      bin/rails billetto:event EVENT_ID=12345
      bin/rails billetto:event EVENT_ID=evt_abc SCOPE=public
  DESC
  task event: :environment do
    event_id = ENV["EVENT_ID"].to_s.strip
    scope    = ENV.fetch("SCOPE", "organiser").to_sym

    if event_id.empty?
      abort "  ERROR: EVENT_ID is required.\n  Usage: bin/rails billetto:event EVENT_ID=12345"
    end

    puts "\n== Fetching Billetto event #{event_id} ==\n\n"

    begin
      ingestor = Billetto::EventIngestor.new(scope: scope)
      event = ingestor.ingest_event(event_id)

      puts "  ✓ Event saved!"
      puts "  ID      : #{event.external_id}"
      puts "  Title   : #{event.title}"
      puts "  State   : #{event.state}"
      puts "  Starts  : #{event.starts_at}"
      puts "  Image   : #{event.image_url || '(none)'}"
    rescue Billetto::NotFoundError
      abort "\n  ✗ Event #{event_id.inspect} not found on Billetto."
    rescue Billetto::AuthenticationError => e
      abort "\n  ✗ Authentication failed: #{e.message}"
    rescue Billetto::ValidationError => e
      abort "\n  ✗ Validation failed:\n    #{e.errors.join("\n    ")}"
    rescue Billetto::Error => e
      abort "\n  ✗ Billetto error (#{e.class}): #{e.message}"
    end

    puts "\n== Done ==\n\n"
  end
end
