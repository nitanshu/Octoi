# frozen_string_literal: true

require "rails_helper"

RSpec.describe Event, type: :model do
  let(:valid_attributes) do
    {
      source: "billetto",
      external_id: "evt_100",
      title: "Indie Folk Evening",
      description: "An acoustic evening in Oslo.",
      state: "published",
      starts_at: Time.utc(2026, 9, 10, 18, 0, 0),
      ends_at: Time.utc(2026, 9, 10, 21, 0, 0),
      url: "https://billetto.com/e/indie-folk-evening",
      image_url: "https://cdn.billetto.com/indie.jpg",
      currency: "NOK",
      venue: { "name" => "Parkteatret", "city" => "Oslo" },
      organiser: { "id" => "org_9", "name" => "Nordic Live" }
    }
  end

  describe "validations" do
    it "is valid with valid attributes" do
      expect(described_class.new(valid_attributes)).to be_valid
    end

    it "requires source, external_id, title, and starts_at" do
      event = described_class.new(source: " ")

      expect(event).not_to be_valid
      expect(event.errors[:source]).to include("can't be blank")
      expect(event.errors[:external_id]).to include("can't be blank")
      expect(event.errors[:title]).to include("can't be blank")
      expect(event.errors[:starts_at]).to include("can't be blank")
    end

    it "enforces uniqueness of external_id scoped to source" do
      described_class.create!(valid_attributes)

      duplicate = described_class.new(valid_attributes)
      other_source = described_class.new(valid_attributes.merge(source: "eventbrite"))

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:external_id]).to include("has already been taken")
      expect(other_source).to be_valid
    end

    it "validates ends_at is on or after starts_at" do
      event = described_class.new(
        valid_attributes.merge(ends_at: valid_attributes[:starts_at] - 1.hour)
      )

      expect(event).not_to be_valid
      expect(event.errors[:ends_at]).to include("must be on or after starts_at")
    end

    it "validates url and image_url are HTTP/HTTPS URLs" do
      event = described_class.new(
        valid_attributes.merge(url: "javascript:alert(1)", image_url: "not-a-url")
      )

      expect(event).not_to be_valid
      expect(event.errors[:url]).to include("must be a valid HTTP/HTTPS URL")
      expect(event.errors[:image_url]).to include("must be a valid HTTP/HTTPS URL")
    end

    it "validates 3-letter uppercase currency when present" do
      event = described_class.new(valid_attributes.merge(currency: "nok"))

      expect(event).not_to be_valid
      expect(event.errors[:currency]).to include("must be a 3-letter uppercase ISO currency code")
    end

    it "normalizes blank optional string attributes to nil" do
      event = described_class.create!(
        valid_attributes.merge(url: "  ", image_url: "", currency: " ")
      )

      expect(event.url).to be_nil
      expect(event.image_url).to be_nil
      expect(event.currency).to be_nil
    end
  end

  describe "scopes and helpers" do
    it "orders events chronologically by starts_at" do
      later = described_class.create!(valid_attributes.merge(external_id: "2", starts_at: Time.utc(2026, 10, 5, 19, 0), ends_at: nil))
      earlier = described_class.create!(valid_attributes.merge(external_id: "1", starts_at: Time.utc(2026, 9, 1, 19, 0), ends_at: nil))

      expect(described_class.chronological).to eq([ earlier, later ])
    end

    it "exposes venue_name and venue_city" do
      event = described_class.new(valid_attributes)

      expect(event.venue_name).to eq("Parkteatret")
      expect(event.venue_city).to eq("Oslo")
    end
  end
end
