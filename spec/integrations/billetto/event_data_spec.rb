# frozen_string_literal: true

require "rails_helper"

RSpec.describe Billetto::EventData do
  let(:valid_payload) do
    {
      "id" => "evt_101",
      "title" => "Summer Jazz Night",
      "description" => "Live jazz in Copenhagen",
      "state" => "published",
      "starts_at" => "2026-06-01T18:00:00Z",
      "ends_at" => "2026-06-01T22:00:00Z",
      "url" => "https://billetto.dk/e/summer-jazz-night",
      "image_link" => "https://cdn.billetto.com/images/jazz.jpg",
      "currency" => "DKK",
      "venue" => { "name" => "Jazzhus", "city" => "Copenhagen" },
      "organiser" => { "id" => "org_1", "name" => "Jazz Club" }
    }
  end

  describe ".from_api" do
    it "parses and validates a complete event payload" do
      event = described_class.from_api(valid_payload)

      expect(event.id).to eq("evt_101")
      expect(event.title).to eq("Summer Jazz Night")
      expect(event.description).to eq("Live jazz in Copenhagen")
      expect(event.state).to eq("published")
      expect(event.starts_at).to eq(Time.utc(2026, 6, 1, 18, 0, 0))
      expect(event.ends_at).to eq(Time.utc(2026, 6, 1, 22, 0, 0))
      expect(event.url).to eq("https://billetto.dk/e/summer-jazz-night")
      expect(event.image_url).to eq("https://cdn.billetto.com/images/jazz.jpg")
      expect(event.currency).to eq("DKK")
      expect(event.venue).to eq("name" => "Jazzhus", "city" => "Copenhagen")
      expect(event.organiser).to eq("id" => "org_1", "name" => "Jazz Club")
      expect(event.raw).to eq(valid_payload)
      expect(event.to_h).to include(id: "evt_101", title: "Summer Jazz Night", currency: "DKK")
    end

    it "accepts minimal valid payload with integer id and organizer spelling" do
      event = described_class.from_api(
        id: 42,
        title: "Minimal Event",
        starts_at: "2026-07-10T12:00:00+02:00",
        organizer: { "name" => "Host" }
      )

      expect(event.id).to eq("42")
      expect(event.starts_at).to eq(Time.utc(2026, 7, 10, 10, 0, 0))
      expect(event.ends_at).to be_nil
      expect(event.organiser).to eq("name" => "Host")
    end

    it "raises InvalidResponseError when payload is not a Hash" do
      expect { described_class.from_api([]) }.to raise_error(Billetto::InvalidResponseError)
    end

    it "raises ValidationError when required fields are missing" do
      expect { described_class.from_api({}) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include("Id can't be blank", "Title can't be blank", "Starts at can't be blank")
        expect(error.payload).to eq({})
      end
    end

    it "raises ValidationError when id is non-scalar" do
      payload = valid_payload.merge("id" => { "nested" => 1 })

      expect { described_class.from_api(payload) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include("Id must be a string or integer")
      end
    end

    it "raises ValidationError when starts_at or ends_at are invalid ISO 8601 strings" do
      payload = valid_payload.merge("starts_at" => "not-a-date", "ends_at" => "2026-99-99")

      expect { described_class.from_api(payload) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include(
          "Starts at must be a valid ISO 8601 timestamp",
          "Ends at must be a valid ISO 8601 timestamp"
        )
      end
    end

    it "raises ValidationError when ends_at precedes starts_at" do
      payload = valid_payload.merge(
        "starts_at" => "2026-06-01T20:00:00Z",
        "ends_at" => "2026-06-01T18:00:00Z"
      )

      expect { described_class.from_api(payload) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include("Ends at must be on or after starts_at")
      end
    end

    it "raises ValidationError when url or image_url is invalid or uses unsupported scheme" do
      payload = valid_payload.merge("url" => "javascript:alert(1)", "image_link" => "ftp://bad.example/img.png")

      expect { described_class.from_api(payload) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include(
          "Url must be a valid HTTP/HTTPS URL",
          "Image url must be a valid HTTP/HTTPS URL"
        )
      end
    end

    it "extracts image_url from nested image hash when image_link is absent" do
      payload = valid_payload.except("image_link").merge("image" => { "url" => "https://cdn.billetto.com/cover.png" })

      event = described_class.from_api(payload)

      expect(event.image_url).to eq("https://cdn.billetto.com/cover.png")
    end

    it "raises ValidationError when currency is not a 3-letter uppercase code" do
      payload = valid_payload.merge("currency" => "dkk")

      expect { described_class.from_api(payload) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include("Currency must be a 3-letter uppercase ISO currency code")
      end
    end

    it "raises ValidationError when venue or organiser are not objects" do
      payload = valid_payload.merge("venue" => "Copenhagen", "organiser" => [ "Jazz Club" ])

      expect { described_class.from_api(payload) }.to raise_error(Billetto::ValidationError) do |error|
        expect(error.errors).to include("Venue must be a JSON object", "Organiser must be a JSON object")
      end
    end
  end
end
