# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Events", type: :request do
  describe "GET /events" do
    it "displays an empty state when no events exist" do
      get events_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("No events available yet.")
    end

    it "lists ingested events chronologically with title, date, image, and brief description" do
      Event.create!(
        source: "billetto",
        external_id: "evt_later",
        title: "Winter Symphony",
        description: "Classical concert without an image.",
        starts_at: Time.utc(2026, 12, 20, 19, 30, 0)
      )

      Event.create!(
        source: "billetto",
        external_id: "evt_earlier",
        title: "Autumn Jazz Festival",
        description: "<p>Live <strong>jazz</strong> performances across three stages in downtown Copenhagen with local and international artists performing all evening long for music fans.</p>",
        starts_at: Time.utc(2026, 11, 15, 18, 0, 0),
        url: "https://billetto.com/e/autumn-jazz",
        image_url: "https://cdn.billetto.com/autumn-jazz.jpg",
        venue: { "city" => "Copenhagen" }
      )

      get root_path

      expect(response).to have_http_status(:ok)
      body = response.body

      expect(body).to include("2 events")
      expect(body).to include("Autumn Jazz Festival")
      expect(body).to include("Nov 15, 2026 · 18:00")
      expect(body).to include("https://cdn.billetto.com/autumn-jazz.jpg")
      expect(body).to include("Copenhagen")
      expect(body).to include("Live jazz performances across three stages")
      expect(body).not_to include("<strong>")
      expect(body).to include("Winter Symphony")
      expect(body).to include("Dec 20, 2026 · 19:30")
      expect(body).to include("No image")

      # Chronological ordering: Autumn Jazz (Nov) appears before Winter Symphony (Dec)
      expect(body.index("Autumn Jazz Festival")).to be < body.index("Winter Symphony")
    end
  end
end
