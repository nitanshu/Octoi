# frozen_string_literal: true

require "rails_helper"
require "webmock/rspec"

RSpec.describe Billetto::EventIngestor do
  let(:public_key) { "pub_key" }
  let(:secret_key) { "sec_key" }
  let(:base_url) { "https://billetto.com/api/v3" }
  let(:synced_at) { Time.utc(2026, 11, 30, 16, 0, 0) }
  let(:client) { Billetto::Client.new(public_key: public_key, secret_key: secret_key, base_url: base_url) }
  let(:events_service) { Billetto::EventsService.new(client: client, scope: :organiser) }

  subject(:ingestor) { described_class.new(events_service: events_service, clock: -> { synced_at }) }

  let(:api_event_1) do
    {
      "id" => "evt_1",
      "title" => "Tech Meetup",
      "description" => "<p>Monthly engineering talks.</p>",
      "state" => "published",
      "starts_at" => "2026-12-05T18:00:00Z",
      "ends_at" => "2026-12-05T20:00:00Z",
      "url" => "https://billetto.com/e/tech-meetup",
      "image_link" => "https://cdn.billetto.com/tech.jpg",
      "currency" => "EUR",
      "venue" => { "name" => "Hub", "city" => "Berlin" },
      "organiser" => { "id" => "org_1", "name" => "Tech Org" }
    }
  end

  let(:api_event_2) do
    {
      "id" => "evt_2",
      "title" => "Design Workshop",
      "description" => "Hands-on prototyping session.",
      "state" => "published",
      "starts_at" => "2026-12-10T10:00:00Z",
      "image_url" => "https://cdn.billetto.com/design.jpg"
    }
  end

  describe "#ingest_events" do
    it "fetches paginated events from Billetto and persists them idempotently" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(
          status: 200,
          body: { data: [ api_event_1 ], has_more: true }.to_json
        )

      stub_request(:get, "#{base_url}/organiser/events")
        .with(query: { "starting_after" => "evt_1" })
        .to_return(
          status: 200,
          body: { data: [ api_event_2 ], has_more: false }.to_json
        )

      result = ingestor.ingest_events

      expect(result.created_count).to eq(2)
      expect(result.updated_count).to eq(0)
      expect(Event.count).to eq(2)

      event = Event.find_by!(source: "billetto", external_id: "evt_1")
      expect(event.title).to eq("Tech Meetup")
      expect(event.image_url).to eq("https://cdn.billetto.com/tech.jpg")
      expect(event.venue_city).to eq("Berlin")
      expect(event.last_synced_at).to eq(synced_at)

      # Re-syncing updates existing records rather than duplicating
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(
          status: 200,
          body: {
            data: [ api_event_1.merge("title" => "Tech Meetup Vol. 2"), api_event_2 ],
            has_more: false
          }.to_json
        )

      resync = ingestor.ingest_events

      expect(resync.created_count).to eq(0)
      expect(resync.updated_count).to eq(2)
      expect(Event.count).to eq(2)
      expect(event.reload.title).to eq("Tech Meetup Vol. 2")
    end

    it "rolls back / avoids partial writes when validation fails for an event in the batch" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(
          status: 200,
          body: {
            data: [ api_event_1, { "id" => "evt_invalid", "title" => "" } ],
            has_more: false
          }.to_json
        )

      expect { ingestor.ingest_events }.to raise_error(Billetto::ValidationError)
      expect(Event.count).to eq(0)
    end

    it "retries gracefully if a concurrent insert triggers RecordNotUnique" do
      existing = Event.create!(
        source: "billetto",
        external_id: "evt_1",
        title: "Old Title",
        starts_at: Time.utc(2026, 12, 1, 10, 0)
      )

      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { data: [ api_event_1 ], has_more: false }.to_json)

      new_record_stub = Event.new(source: "billetto", external_id: "evt_1")
      allow(new_record_stub).to receive(:save!).and_raise(ActiveRecord::RecordNotUnique, "duplicate key")

      calls = 0
      allow(Event).to receive(:find_or_initialize_by).and_wrap_original do |method, *args|
        calls += 1
        calls == 1 ? new_record_stub : method.call(*args)
      end

      result = ingestor.ingest_events

      expect(result.updated_count).to eq(1)
      expect(existing.reload.title).to eq("Tech Meetup")
    end
  end

  describe "#ingest_event" do
    it "fetches and persists a single event by external_id" do
      stub_request(:get, "#{base_url}/organiser/events/evt_1")
        .to_return(status: 200, body: api_event_1.to_json)

      event = ingestor.ingest_event("evt_1")

      expect(event).to be_persisted
      expect(event.external_id).to eq("evt_1")
      expect(event.title).to eq("Tech Meetup")
    end
  end
end
