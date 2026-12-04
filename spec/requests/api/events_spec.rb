# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Api::Events", type: :request do
  let(:clerk_user_id) { "user_test_123" }
  let(:clerk_double) { instance_double(Clerk::Proxy, user_id: authenticated_user_id) }
  let(:authenticated_user_id) { clerk_user_id }

  before do
    allow_any_instance_of(ApplicationController).to receive(:clerk).and_return(clerk_double)
  end

  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_api_1",
      title: "API Event",
      starts_at: Time.utc(2026, 12, 15, 19, 0, 0)
    )
  end

  describe "GET /api/events" do
    context "when unauthenticated" do
      let(:authenticated_user_id) { nil }

      it "returns 401 unauthorized" do
        get api_events_path

        expect(response).to have_http_status(:unauthorized)
      end
    end

    it "returns events with computed total_votes_count and current_user_vote" do
      EventUserVote.create!(event: event, clerk_user_id: clerk_user_id, direction: "upvote")
      EventUserVote.create!(event: event, clerk_user_id: "other_user", direction: "downvote")
      EventVoteCount.create!(event: event, upvotes_count: 1, downvotes_count: 1)

      get api_events_path

      expect(response).to have_http_status(:ok)
      payload = JSON.parse(response.body)
      item = payload.find { |e| e["id"] == event.id }

      expect(item).to eq(
        "id" => event.id,
        "title" => "API Event",
        "upvotes_count" => 1,
        "downvotes_count" => 1,
        "total_votes_count" => 2,
        "current_user_vote" => "upvote"
      )
    end
  end

  describe "POST /api/events/:id/upvote and /downvote" do
    it "casts, switches, and toggles off votes with computed total_votes_count" do
      post upvote_api_event_path(event)

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to include(
        "id" => event.id,
        "upvotes_count" => 1,
        "downvotes_count" => 0,
        "total_votes_count" => 1,
        "current_user_vote" => "upvote"
      )

      post downvote_api_event_path(event)

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to include(
        "upvotes_count" => 0,
        "downvotes_count" => 1,
        "total_votes_count" => 1,
        "current_user_vote" => "downvote"
      )

      post downvote_api_event_path(event)

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)).to include(
        "upvotes_count" => 0,
        "downvotes_count" => 0,
        "total_votes_count" => 0,
        "current_user_vote" => nil
      )

      stream_events = Rails.configuration.event_store.read.stream("EventVote$#{event.id}$#{clerk_user_id}").to_a
      expect(stream_events.map(&:class)).to eq([
        Events::EventUpvoted,
        Events::EventDownvoted,
        Events::EventVoteRemoved
      ])
    end

    it "returns 404 when the event does not exist" do
      post upvote_api_event_path(id: 999_999_999)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq("error" => "Event not found")
    end

    it "returns 409 conflict instead of 500 if a concurrent conflict escapes retries" do
      allow(Rails.configuration.command_bus).to receive(:call).and_raise(ActiveRecord::RecordNotUnique, "duplicate")

      post upvote_api_event_path(event)

      expect(response).to have_http_status(:conflict)
      expect(JSON.parse(response.body)).to eq("error" => "Concurrent vote conflict, please try again")
    end
  end
end
