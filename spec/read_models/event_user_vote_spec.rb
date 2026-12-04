# frozen_string_literal: true

require "rails_helper"

RSpec.describe EventUserVote, type: :model do
  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_user_vote_1",
      title: "User Vote Event",
      starts_at: Time.utc(2026, 12, 11, 18, 0, 0)
    )
  end

  describe "schema and associations" do
    it "uses bigint event_id with a foreign key to events" do
      expect(described_class.columns_hash["event_id"].type).to eq(:integer)

      fk = ActiveRecord::Base.connection.foreign_keys(:event_user_votes).find { |f| f.column == "event_id" }
      expect(fk).to be_present
      expect(fk.to_table).to eq("events")
      expect(fk.on_delete).to eq(:cascade)
    end

    it "enforces foreign key constraint at the database level" do
      orphan = described_class.new(event_id: 999_999_999, clerk_user_id: "user_1", direction: "upvote")

      expect { orphan.save!(validate: false) }.to raise_error(ActiveRecord::InvalidForeignKey)
    end
  end

  describe "validations" do
    it "enforces uniqueness of clerk_user_id scoped to event_id" do
      described_class.create!(event: event, clerk_user_id: "user_1", direction: "upvote")
      duplicate = described_class.new(event: event, clerk_user_id: "user_1", direction: "downvote")

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:clerk_user_id]).to include("has already been taken")
    end

    it "validates direction inclusion" do
      vote = described_class.new(event: event, clerk_user_id: "user_1", direction: "sideways")

      expect(vote).not_to be_valid
      expect(vote.errors[:direction]).to include("is not included in the list")
    end
  end
end
