# frozen_string_literal: true

class EventVoteCount < ApplicationRecord
  self.table_name = "event_vote_counts"

  belongs_to :event

  validates :event_id, presence: true, uniqueness: true
  validates :upvotes_count, :downvotes_count, numericality: { only_integer: true, greater_than_or_equal_to: 0 }

  def total_votes_count
    upvotes_count + downvotes_count
  end
end
