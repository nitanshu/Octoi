# frozen_string_literal: true

require "rails_helper"
require "webmock/rspec"

RSpec.describe Billetto::EventsService do
  let(:public_key) { "pub_key" }
  let(:secret_key) { "sec_key" }
  let(:base_url) { "https://billetto.com/api/v3" }
  let(:logger) { instance_double(Logger, error: nil) }
  let(:client) { Billetto::Client.new(public_key: public_key, secret_key: secret_key, base_url: base_url) }

  subject(:service) { described_class.new(client: client, scope: :organiser, logger: logger) }

  let(:event_payload_1) do
    {
      "id" => "evt_1",
      "title" => "Opening Night",
      "state" => "published",
      "starts_at" => "2026-08-01T19:00:00Z",
      "ends_at" => "2026-08-01T22:00:00Z",
      "currency" => "EUR",
      "url" => "https://billetto.com/e/opening-night"
    }
  end

  let(:event_payload_2) do
    {
      "id" => "evt_2",
      "title" => "Closing Gala",
      "state" => "published",
      "starts_at" => "2026-08-02T19:00:00Z"
    }
  end

  describe "#initialize" do
    it "raises ConfigurationError for unsupported scope" do
      expect do
        described_class.new(client: client, scope: :admin)
      end.to raise_error(Billetto::ConfigurationError, /Invalid Billetto scope/)
    end

    it "raises ConfigurationError for invalid max_pages" do
      expect do
        described_class.new(client: client, max_pages: 0)
      end.to raise_error(Billetto::ConfigurationError, /max_pages/)
    end
  end

  describe "#fetch_event" do
    it "fetches and validates a single organiser event" do
      stub_request(:get, "#{base_url}/organiser/events/evt_1")
        .with(headers: { "Api-Keypair" => "#{public_key}:#{secret_key}" })
        .to_return(status: 200, body: event_payload_1.to_json)

      event = service.fetch_event("evt_1")

      expect(event).to be_a(Billetto::EventData)
      expect(event.id).to eq("evt_1")
      expect(event.title).to eq("Opening Night")
      expect(event.starts_at).to eq(Time.utc(2026, 8, 1, 19, 0, 0))
    end

    it "supports public scope and URL-encodes event_id" do
      public_service = described_class.new(client: client, scope: :public, logger: logger)

      stub = stub_request(:get, "#{base_url}/public/events/evt%2F1%20test")
        .to_return(status: 200, body: { data: event_payload_1 }.to_json)

      event = public_service.fetch_event("evt/1 test")

      expect(stub).to have_been_requested
      expect(event.id).to eq("evt_1")
    end

    it "raises ValidationError when event_id is blank or non-scalar" do
      expect { service.fetch_event("  ") }.to raise_error(Billetto::ValidationError, /event_id/)
      expect { service.fetch_event(nil) }.to raise_error(Billetto::ValidationError, /event_id/)
    end

    it "logs and re-raises API errors when request fails" do
      stub_request(:get, "#{base_url}/organiser/events/missing")
        .to_return(status: 404, body: { message: "Not found" }.to_json)

      expect { service.fetch_event("missing") }.to raise_error(Billetto::NotFoundError)
      expect(logger).to have_received(:error).with(/Billetto::NotFoundError.*status=404/)
    end

    it "raises ValidationError when returned event fails validation" do
      stub_request(:get, "#{base_url}/organiser/events/evt_bad")
        .to_return(status: 200, body: { id: "evt_bad", title: "" }.to_json)

      expect { service.fetch_event("evt_bad") }.to raise_error(Billetto::ValidationError)
      expect(logger).to have_received(:error).with(/Billetto::ValidationError/)
    end

    it "raises InvalidResponseError when returned payload is not a JSON object" do
      stub_request(:get, "#{base_url}/organiser/events/evt_bad")
        .to_return(status: 200, body: [].to_json)

      expect { service.fetch_event("evt_bad") }.to raise_error(Billetto::InvalidResponseError)
    end
  end

  describe "#fetch_events_page" do
    it "fetches a page of events with pagination metadata" do
      stub_request(:get, "#{base_url}/organiser/events")
        .with(query: { "limit" => "1", "state" => "published" })
        .to_return(
          status: 200,
          body: {
            data: [ event_payload_1 ],
            has_more: true,
            total: 2
          }.to_json
        )

      page = service.fetch_events_page(limit: 1, state: "published")

      expect(page.events.map(&:id)).to eq([ "evt_1" ])
      expect(page.has_more).to be(true)
      expect(page.total).to eq(2)
      expect(page.next_cursor).to eq("evt_1")
    end

    it "raises InvalidResponseError when list response envelope is malformed" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { events: [] }.to_json)

      expect { service.fetch_events_page }.to raise_error(Billetto::InvalidResponseError, /data/)
    end

    it "raises InvalidResponseError when has_more is not a boolean" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { data: [ event_payload_1 ], has_more: "yes" }.to_json)

      expect { service.fetch_events_page }.to raise_error(Billetto::InvalidResponseError, /has_more/)
    end

    it "raises InvalidResponseError when total is not an integer" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { data: [ event_payload_1 ], total: "2" }.to_json)

      expect { service.fetch_events_page }.to raise_error(Billetto::InvalidResponseError, /total/)
    end

    it "raises ValidationError when any event in the list fails validation" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(
          status: 200,
          body: { data: [ event_payload_1, { id: "evt_2", title: "Missing Start" } ] }.to_json
        )

      expect { service.fetch_events_page }.to raise_error(Billetto::ValidationError, /Starts at can't be blank/)
    end
  end

  describe "#fetch_events" do
    it "fetches a single page by default" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(
          status: 200,
          body: { data: [ event_payload_1 ], has_more: true }.to_json
        )

      events = service.fetch_events

      expect(events.map(&:id)).to eq([ "evt_1" ])
    end

    it "paginates across pages using starting_after when paginate: true" do
      stub_request(:get, "#{base_url}/organiser/events")
        .with(query: { "limit" => "1" })
        .to_return(
          status: 200,
          body: { data: [ event_payload_1 ], has_more: true, total: 2 }.to_json
        )

      stub_request(:get, "#{base_url}/organiser/events")
        .with(query: { "limit" => "1", "starting_after" => "evt_1" })
        .to_return(
          status: 200,
          body: { data: [ event_payload_2 ], has_more: false, total: 2 }.to_json
        )

      events = service.fetch_events({ limit: 1 }, paginate: true)

      expect(events.map(&:id)).to eq(%w[evt_1 evt_2])
    end

    it "raises InvalidResponseError if has_more is true with no events" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { data: [], has_more: true }.to_json)

      expect { service.fetch_events({}, paginate: true) }.to raise_error(
        Billetto::InvalidResponseError,
        /without any events/
      )
    end

    it "raises InvalidResponseError if pagination cursor repeats" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { data: [ event_payload_1 ], has_more: true }.to_json)

      stub_request(:get, "#{base_url}/organiser/events")
        .with(query: { "starting_after" => "evt_1" })
        .to_return(status: 200, body: { data: [ event_payload_1 ], has_more: true }.to_json)

      expect { service.fetch_events({}, paginate: true) }.to raise_error(
        Billetto::InvalidResponseError,
        /cursor repeated/
      )
    end

    it "raises InvalidResponseError if pagination exceeds max_pages" do
      capped_service = described_class.new(client: client, max_pages: 1, logger: logger)

      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: { data: [ event_payload_1 ], has_more: true }.to_json)

      expect { capped_service.fetch_events({}, paginate: true) }.to raise_error(
        Billetto::InvalidResponseError,
        /max_pages/
      )
    end

    it "raises ValidationError when params is not a Hash" do
      expect { service.fetch_events("invalid") }.to raise_error(Billetto::ValidationError, /Hash/)
    end
  end
end
