# frozen_string_literal: true

require "rails_helper"

RSpec.describe EventVoteCount, type: :model do
  let!(:event) do
    Event.create!(
      source: "billetto",
      external_id: "evt_vote_count_1",
      title: "Vote Count Event",
      starts_at: Time.utc(2026, 12, 10, 18, 0, 0)
    )
  end

  describe "schema and associations" do
    it "uses bigint event_id with a foreign key to events and omits total_votes_count column" do
      expect(described_class.column_names).not_to include("total_votes_count")
      expect(described_class.columns_hash["event_id"].type).to eq(:integer)

      fk = ActiveRecord::Base.connection.foreign_keys(:event_vote_counts).find { |f| f.column == "event_id" }
      expect(fk).to be_present
      expect(fk.to_table).to eq("events")
      expect(fk.on_delete).to eq(:cascade)
    end

    it "cascades deletion when the parent event is deleted" do
      record = described_class.create!(event: event, upvotes_count: 2, downvotes_count: 1)

      Event.where(id: event.id).delete_all

      expect(described_class.exists?(record.id)).to be(false)
    end
  end

  describe "validations and computed total_votes_count" do
    it "computes total_votes_count from upvotes_count and downvotes_count" do
      record = described_class.create!(event: event, upvotes_count: 7, downvotes_count: 3)

      expect(record.total_votes_count).to eq(10)
    end

    it "enforces uniqueness per event" do
      described_class.create!(event: event, upvotes_count: 1, downvotes_count: 0)
      duplicate = described_class.new(event: event, upvotes_count: 2, downvotes_count: 0)

      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:event_id]).to include("has already been taken")
    end
  end
end
